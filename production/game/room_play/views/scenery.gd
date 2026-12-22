extends Node2D
# Three planes track the view in world pixels. Architecture and ground are fixed.
var layers: Array[Node2D] = []
var seeds: Array[Vector4] = []
var meadow: bool
var tall: bool
var span: Vector2
var particle_width: float
var canal: Node2D
var center: Vector2
var motion: Node2D
var sky_fx: Node2D
var earth: Node2D
var t := 0.0
var rng := RandomNumberGenerator.new()
var field: Rect2
var sun := Vector2(1670,539)

func rect(raw:Array) -> Rect2:
	return Rect2(raw[0],raw[1],raw[2],raw[3])

func plane(callback:Callable) -> Node2D:
	var layer := Node2D.new()
	add_child(layer)
	layer.draw.connect(callback.bind(layer))
	return layer

# Cache the static geometry as transparent canvas layers, reusing it for each frame.
# The moving foliage, banners, grass curtain and all actors stay in the live scene.
func cache(layer:Node2D) -> Node2D:
	var sheet:=Sprite2D.new()
	sheet.centered=false
	add_child(sheet)
	sheet.move_to_front()
	move_child(sheet,layer.get_index())
	var buffer:=SubViewport.new()
	buffer.transparent_bg=true
	buffer.disable_3d=true
	buffer.size=Vector2i(span)
	if tall and layer!=canal and layer!=earth: buffer.size.y=1760
	buffer.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(buffer)
	layer.reparent(buffer,false)
	sheet.texture=buffer.get_texture()
	sheet.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	var paint:=CanvasItemMaterial.new()
	paint.blend_mode=CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	sheet.material=paint
	return sheet

func setup(data: Dictionary, options: Dictionary):
	z_index = -100
	process_priority = 300
	meadow = data.view == "meadow"
	tall = data.view == "terraces"
	var bounds := FixedWorldProvider.rect(data.bounds)
	span = bounds.size.ceil()
	center = bounds.get_center()
	if data.view == "canal": center.y=704.88
	if meadow: sun=Vector2(1475,604)
	if tall:
		sun=Vector2(753,491)
		masts=[129,277,585,651,1003,1242]
	particle_width = 1550 if tall else 2800
	layers = [plane(sky),plane(valley),plane(hills)]
	sky_fx = plane(ribbons)
	if data.view in ["canal","terraces"]: canal=plane(channel)
	motion = plane(air)
	earth = preload("soil.gd").new()
	add_child(earth)
	earth.setup(data)
	if not meadow and not options.nocache and not options.has("map"):
		for j in 3: layers[j]=cache(layers[j])
		if canal: cache(canal)
		cache(earth)
		earth.grass.reparent(self,false)
	rng.seed = 4119 if meadow else 8692
	for n in 230:
		seeds.append(Vector4(rng.randf_range(0,particle_width),rng.randf_range(-30,2880 if tall else 1410),rng.randf_range(10,25),rng.randf_range(-4,4)))

func _process(delta: float):
	t += delta
	field = get_canvas_transform().affine_inverse()*get_viewport_rect()
	var shift := field.get_center()-center
	var speeds := [Vector2(.88,.92),Vector2(.73,.85),Vector2(.51,.73)]
	if tall: speeds = [Vector2(.88,.70),Vector2(.73,.62),Vector2(.51,.54)]
	for i in 3:
		layers[i].position = shift*speeds[i]+Vector2(0,690 if tall else 0)
	sky_fx.position = layers[2].position
	sky_fx.queue_redraw()
	motion.queue_redraw()
	earth.wind(t,field)

func wash(layer:Node2D,box:Rect2,up:Color,down:Color):
	var a:=box.position
	var b:=box.end
	layer.draw_polygon(PackedVector2Array([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)]),PackedColorArray([up,up,down,down]))

func poly(layer:Node2D,points:Array,color:String):
	layer.draw_colored_polygon(PackedVector2Array(points),Color(color))

func sky(layer:Node2D):
	if tall: high_clouds(layer)
	rng.seed = 745
	var bands := [[-800,"5a819d"],[355,"84b6c5"],[540,"f4dcc0"],[671,"ffeaba"],[830,"e6c597"],[2600 if tall else 1900,"89ad9c"]]
	for j in bands.size()-1:
		wash(layer,Rect2(-640,bands[j][0],3900,bands[j+1][0]-bands[j][0]),Color(bands[j][1]),Color(bands[j+1][1]))
	for i in 48:
		var a:=Vector2.from_angle(i*TAU/48.0)
		var b:=Vector2.from_angle((i+1)*TAU/48.0)
		var inner:=Color("ffce79bd")
		var outer:=Color("ffce7900")
		layer.draw_polygon(PackedVector2Array([sun,sun+a*245,sun+b*245]),PackedColorArray([inner,outer,outer]))
		inner=Color("ffffcab9")
		outer=Color("ffffca00")
		layer.draw_polygon(PackedVector2Array([sun,sun+a*102,sun+b*102]),PackedColorArray([inner,outer,outer]))
	layer.draw_circle(sun,31,Color("ffffdc"),true,-1,true)
	for i in 54:
		var p := Vector2(rng.randf_range(-80,2610),rng.randf_range(298,672))
		var w := rng.randf_range(125,372)
		var h := rng.randf_range(4,24)
		var edge := [p]
		for j in range(1,15):
			var f:=j/15.0
			edge.append(p+Vector2(w*f,-h*sin(PI*f)*rng.randf_range(.5,1.05)-4*f))
		edge.append(p+Vector2(w,-4))
		edge.append(p+Vector2(w*.32,2))
		poly(layer,edge,"fff3d343" if i%3 else "b6989940")
		layer.draw_line(p+Vector2(27,5),p+Vector2(w*.8,2),Color("fff8d476"),1.2,true)

func contour(x:float,k:int) -> float:
	match k:
		0: return 655-24*sin(x*.014)-20*cos(x*.021)-8*cos(x*.055)
		1: return 704-21*sin(x*.012)-16*cos(x*.018)-3*cos(x*.072)
		2: return 757-25*sin(x*.015)+21*cos(x*.008)
		3: return 826-34*cos((x-1710)*.010)-12*sin(x*.014)
		_: return 927-37*cos(x*.009)+26*sin(x*.013)

func ridge(layer: Node2D,k:int,base:String,mist:String,rough:float):
	var trace := PackedVector2Array()
	var width := 3010 if meadow else 3500
	var x := -200.0 if meadow else -350.0
	while x<(2810 if meadow else 3150):
		trace.append(Vector2(x,contour(x,k)+rng.randf_range(-rough,rough)))
		x+=rng.randf_range(7,20) if k<2 else rng.randf_range(2,6)
	var u := Color(base)
	var v := Color(mist)
	for j in range(1,trace.size()):
		var a:=trace[j-1]
		var b:=trace[j]
		layer.draw_polygon(PackedVector2Array([a,b,Vector2(b.x,1100),Vector2(a.x,1100)]),PackedColorArray([u,u,v,v]))
		if k>=2 and rng.randf()<.18:
			var o:=a+Vector2.DOWN*rng.randf_range(6,50)
			layer.draw_line(o,o+Vector2(rng.randf_range(8,28),-1.5),Color("fff4ba43"),1.4)
	layer.draw_rect(Rect2(-200,1100,width,1400 if tall else 800),v)
	if k==4: return
	var border:= [623,681,708,780][k] as int
	wash(layer,Rect2(-200,border,width,110),Color(v,0),Color(v,.83))
	wash(layer,Rect2(-200,border+110,width,180),Color(v,.83),Color(v,0))

func valley(layer:Node2D):
	rng.seed=761
	ridge(layer,0,"aaaeb6","ffdfb4" if meadow else "ffefc0",4.7)
	ridge(layer,1,"83a5af","fbe3b8",2.4)
	for i in 44:
		var x := rng.randf_range(0,2600)
		for j in rng.randi_range(2,6):
			x+=rng.randf_range(3,14)
			tree(layer,Vector2(x,contour(x,2)+5),rng.randf_range(13,34),"729997")
	ridge(layer,2,"729997","e7ddae",1.7)

func tree(layer:Node2D,p:Vector2,h:float,c:String):
	layer.draw_line(p,p+Vector2(.14,-.8)*h,Color(c),maxf(1.2,h*.07))
	for i in 4:
		var o:=p+Vector2(.075+.035*i,-.48-.132*i)*h
		var w:=(.22-.034*i)*h
		poly(layer,[o+Vector2(-w,.36*w),o+Vector2(-.5*w,-1.4*w),o+Vector2(.6*w,-2*w),o+Vector2(w,-.7*w),o+Vector2(w*.64,.4*w)],c)

var masts := [485,887,943,1674,1766,2130]
func hills(layer:Node2D):
	rng.seed=503
	for i in masts.size():
		var x:float=masts[i]
		var h:=98.0 if i==3 else 56.0+i*3
		var p:=Vector2(x,contour(x,3)+5)
		var a:=p-Vector2(0,h)
		var c:=Color("608583")
		poly(layer,[p-Vector2(6,0),a-Vector2(1.8,0),a+Vector2(1.8,0),p+Vector2(6,0)],"608583")
		layer.draw_line(a+Vector2(-15,8),a+Vector2(17,8),c,3.5)
		layer.draw_line(a+Vector2(-16,7),a+Vector2(16,7),Color("c2bc80"),1.4)
		for k in [-1,1]:
			var b:=a+Vector2(k*12,9)
			layer.draw_line(b,b+Vector2(0,24),c,1)
			b.y+=4
			poly(layer,[b+Vector2(-2,0),b+Vector2(2,0),b+Vector2(5,12),b+Vector2(-5,12)],"608583")
	for i in 39:
		var x := rng.randf_range(0,2600)
		for j in rng.randi_range(2,6):
			x+=rng.randf_range(6,18)
			tree(layer,Vector2(x,contour(x,3)+9),rng.randf_range(17,47),"608583")
	ridge(layer,3,"608583","e5d894" if meadow else "e9db91",2.0)
	ridge(layer,4,"7d9980" if meadow else "91a574","66908b" if meadow else "6f9991",2.3)

func ribbons(layer:Node2D):
	for i in masts.size():
		var x:float=masts[i]
		var h:=98.0 if i==3 else 56.0+i*3
		var p:=Vector2(x,contour(x,3)+5-h)
		var trail:=PackedVector2Array()
		for k in 12:
			trail.append(p+Vector2(k*h*.047,k*.72+sin(k*.7-4*t+i)*k*.28))
		layer.draw_polyline(trail,Color("c18463" if meadow else "b57550"),3,true)

func air(layer:Node2D):
	if tall: posts(layer)
	for i in seeds:
		var p := Vector2(fposmod(i.x+t*i.z,particle_width)-100,i.y+9*sin(i.w+t*1.6))
		if not field.has_point(p): continue
		var lightness := .45+.22*sin(i.x+t*2.5)
		layer.draw_line(p,p+Vector2(1+i.z*.105,cos(i.w+t)*1.5),Color(1,.99,.78,lightness),1.2)
func channel(layer: Node2D):
	if tall:
		terrace_channel(layer)
		return
	# Receding paddies below the path. Avoid solid, high contrast floor lines.
	rng.seed=6381
	wash(layer,Rect2(-60,826,2900,715),Color("92b2ac00"),Color("407e88cb"))
	for i in 280:
		var q:=Vector2(rng.randf_range(-30,2790),rng.randf_range(886,1410))
		var d:=Vector2(rng.randf_range(5,66),rng.randf_range(-2,2))
		var c:=Color("fff0be5f") if i%4==0 else Color("d3eded26")
		layer.draw_line(q,q+d,c,rng.randf_range(1,3),true)
	var well:=Vector2(1600,1409.7655)
	var upper:=well-Vector2(48,230)
	var c:=Color("8ce3e1")
	wash(layer,Rect2(upper,Vector2(96,350)),Color("285c6b00"),Color("234863da"))
	wash(layer,Rect2(well-Vector2(48,146),Vector2(96,146)),Color(c,0),Color(c,0.68))
	for j in 9:
		var a:=well+Vector2(rng.randf_range(-41,41),-rng.randf_range(2,96))
		layer.draw_line(a,a+Vector2(0,22),Color("d1fff657"),2,true)

func terrace_channel(layer: Node2D):
	# Receding paddies below the path. Avoid solid, high contrast floor lines.
	rng.seed=6381
	wash(layer,Rect2(-60,1500,1570,1350),Color("92b2ac00"),Color("356679e8"))
	terraces(layer)
	for i in 340:
		var q:=Vector2(rng.randf_range(-30,1410),rng.randf_range(1660,2860))
		var d:=Vector2(rng.randf_range(5,66),rng.randf_range(-2,2))
		var c:=Color("fff0be5f") if i%4==0 else Color("d3eded26")
		layer.draw_line(q,q+d,c,rng.randf_range(1,3),true)

func posts(layer: Node2D):
	for q in [Vector3(0,2278,1),Vector3(0,268,1),Vector3(1400,1468,-1)]:
		var base:=Vector2(q.x,q.y)
		if not field.grow(180).has_point(base): continue
		layer.draw_set_transform(base,0.0,Vector2(q.z,1))
		var umber:=Color("4b4441")
		var gilt:=Color("ffdc8b")
		var lintel:=Vector2(0,-143)
		layer.draw_rect(Rect2(0,-151,9,151),umber)
		layer.draw_rect(Rect2(6,-151,3,151),Color("98724d"))
		layer.draw_line(Vector2(8,-119),Vector2(34,-141),umber,5,true)
		layer.draw_line(Vector2(8,-121),Vector2(34,-143),Color("bc9463"),2,true)
		layer.draw_rect(Rect2(0,-149,65,7),umber)
		layer.draw_rect(Rect2(0,-151,65,3),Color("ba9057"))
		layer.draw_line(Vector2(0,-151),Vector2(64,-151),gilt,1.5)
		for h in [-151,-129,-21,-7]:
			layer.draw_rect(Rect2(0,h,11,5),Color("b48952"))
			layer.draw_rect(Rect2(0,h,11,1.5),gilt)
		for j in 2:
			var p:=lintel+Vector2(42+16*j,0)
			var a:=.16+.11*sin(t*2.7+j+.018*q.y)
			var d:=Vector2(sin(a),cos(a))
			var bell:=p+d*(31-j*14)
			layer.draw_line(p,bell,umber,1.4,true)
			layer.draw_circle(bell+d*11,2.5,umber)
			layer.draw_circle(bell+d*11,1.5,gilt)
			layer.draw_circle(bell,5,umber)
			poly(layer,[bell+Vector2(-4,-1),bell+Vector2(4,-1),bell+Vector2(8,9),bell+Vector2(-6,9)],"634633")
			poly(layer,[bell+Vector2(-3,-1),bell+Vector2(3,-1),bell+Vector2(6,7),bell+Vector2(-4,7)],"d19750")
			layer.draw_line(bell+Vector2(-5,6),bell+Vector2(6,6),gilt,2)
			layer.draw_line(bell+Vector2(-1,-2),bell+Vector2(-2,4),gilt,1.5,true)
			layer.draw_line(bell+d*12,bell+d*17,umber,1,true)
			var tail:=PackedVector2Array()
			for k in 8:
				var side:=k*(.95+.46*sin(t*3.5+.7*k+j))
				tail.append(bell+d*17+Vector2(side,2.3*k))
			layer.draw_polyline(tail,Color("804530"),5,true)
			layer.draw_polyline(tail,Color("eb8450"),3,true)
		layer.draw_set_transform(Vector2.ZERO)

func high_clouds(layer: Node2D):
	var mist:=RandomNumberGenerator.new()
	mist.seed=6357
	for i in 37:
		var p:=Vector2(mist.randf_range(-200,1420),mist.randf_range(-650,344))
		var w:=mist.randf_range(80,353)
		var h:=mist.randf_range(5,27)
		var cloud:=PackedVector2Array([p])
		for j in range(1,16):
			var u:=j/16.0
			cloud.append(p+Vector2(u*w,-sin(u*PI)*h*mist.randf_range(.54,1.4)-9*u))
		cloud.append(p+Vector2(w,-9))
		cloud.append(p+Vector2(w*.3,2))
		layer.draw_colored_polygon(cloud,Color("fff8e32a"))
		layer.draw_line(p+Vector2(w*.1,4),p+Vector2(w*.61,1),Color("f7f4db6a"),1.3,true)

func terraces(layer:Node2D):
	for j in 7:
		var points:=PackedVector2Array()
		var y:=1860+157*j
		var color:=Color("356f78").lerp(Color("305b66"),j/7.0)
		for i in range(86):
			var x:=i*18-60
			var a:=y+39*sin(.007*x+j*3.2)+54*cos(.0032*x+j*.95)
			points.append(Vector2(x,a))
		for i in range(points.size()-1):
			var a:=points[i]
			var b:=points[i+1]
			var c:=Color(color,.25)
			var d:=Color(color,0)
			layer.draw_polygon(PackedVector2Array([a,b,b+Vector2(0,82),a+Vector2(0,82)]),PackedColorArray([c,c,d,d]))
			if i%6==1:
				layer.draw_line(a,b,Color("c8dcab43"),1.3,true)
		layer.draw_polyline(points,Color("89ab824b"),3,true)
