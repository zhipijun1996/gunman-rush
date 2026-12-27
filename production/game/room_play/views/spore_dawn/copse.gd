extends "pigment.gd"
## A canopy viewed from below. The recurved lips, lit right through by
## the dawn under the hill, never share the straight silhouette of a sill.
const MOTHER := Vector2(843,599)
var deep := true
var planes: Array[RID] = []

func _exit_tree() -> void:
	for item in planes: RenderingServer.free_rid(item)
	planes.clear()

func _draw() -> void:
	if planes.is_empty():
		rng.seed = 660 if deep else 1022
		if deep: _hollow()
		else: _choir()
	if deep:
		light(Vector2(932,572),Vector2(722,490),Color("a9cfd489"))
		light(Vector2(798,986),Vector2(296,279),Color("80ecea77"))
		light(Vector2(1655,337),Vector2(214,315),Color("ffddb780"))
		light(Vector2(270,570),Vector2(241,193),Color("bc96c442"))
	else:
		light(Vector2(1629,373),Vector2(246,338),Color("fee3bc70"))
		light(Vector2(780,994),Vector2(225,302),Color("9bf4e788"))

func _hollow() -> void:
	# Forest swaying away, behind the mist. Some crowns are visible only
	# from below through the gap on the left of the large playable cap.
	for spec: Array in [
		[88,614,107,-.26,.42],[493,490,161,-.12,.27],
		[485,602,68,.28,.29],[1062,420,217,-.26,.18],[1111,488,87,.03,.21],
		[1321,361,159,-.16,.17],[1924,368,129,-.28,.33],[1263,239,91,.34,.14],
		[735,755,41,.06,.35],[844,808,73,.13,.24],[975,756,56,-.29,.22],
		[1036,776,99,-.27,.39],[737,917,52,.13,.36],[809,954,27,-.24,.44]]:
		_tree(Vector2(spec[0],spec[1]),spec[2],spec[3],spec[4],false)

func _choir() -> void:
	_tree(Vector2(400,545),117,.32,.66,true)
	_tree(Vector2(471,582),44,.18,.54,false)
	_tree(Vector2(1126,641),92,-.38,.42,true)
	_tree(Vector2(756,729),64,-.16,.32,false)
	_tree(Vector2(1738,250),215,.23,.56,true)
	_tree(MOTHER,178,-.17,.91,true)
	_tree(Vector2(680,920),69,-.23,.63,true)
	_tree(Vector2(1016,850),69,.18,.43,true)

# Keep the two glows and the stem separately cullable in their original
# draw order, behind the mist. All three inherit this layer's parallax.
func _layer() -> RID:
	var item := RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(item,get_canvas_item())
	RenderingServer.canvas_item_set_draw_index(item,planes.size())
	RenderingServer.canvas_item_set_draw_behind_parent(item,true)
	RenderingServer.canvas_item_set_default_texture_filter(item,RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS)
	planes.append(item)
	return item

func _glow(at: Vector2, radius: Vector2, tint: Color) -> void:
	halo.draw_rect(_layer(),Rect2(at-radius,radius*2),false,tint)

func _tree(center: Vector2, radius: float, angle: float, opacity: float, rich: bool) -> void:
	var warm := center.x>1200
	var heather := Color("86577f") if warm else Color("6863a1")
	var moss := Color("396783") if warm else Color("31587a")
	var honey := Color("ffe9ae") if warm else Color("e6a7dc")
	var sea := Color("baffdf") if warm else Color("8dfbe0")
	var glisten := honey if warm else sea
	var rose := honey.lerp(heather,.3)
	var height := rng.randf_range(.39,.82)
	if center==MOTHER: height = .65
	var asym := rng.randf_range(-.21,.28)
	_glow(center,Vector2(1.81,1.36)*radius,Color(glisten,opacity*.58))
	var item := _layer()
	var pose := Transform2D(angle,Vector2.ONE*radius,0,center)
	RenderingServer.canvas_item_add_set_transform(item,pose)
	var fan := Vector2(asym*.5,.11)
	_stem(fan,moss,sea,opacity,angle,rich)
	var count := 81 if rich else 37
	var rim := PackedVector2Array()
	var cap := PackedVector2Array()
	var back := PackedVector2Array()
	var foot := Vector2(-1,0)
	var ridge := foot
	var top := foot
	var base := foot
	for i in range(1,count+1):
		var u := -1+2.*i/count
		var fall := sqrt(maxf(0,1.-u*u))
		var lift := height*pow(fall,1.39)*(1.+u*asym)
		var ripple := (.034*cos(u*13.+asym*22)+.014*sin(29*u+asym*47))*(1.-u*u)
		var a := Vector2(u,-lift+ripple*.38)
		var b := Vector2(u,(-.152+asym*u*.3)*fall+ripple)
		var c := Vector2(u,.275*fall+ripple*.53)
		var d := b.lerp(a,.15+.14*absf(u))
		var blush := .69+.23*sin(u*4.5+2.3)
		two(ridge,b,c,foot,Color(moss,opacity),Color(heather,opacity*.7))
		two(top,a,d,base,Color(heather.lerp(moss,.14),opacity),Color(moss,opacity))
		two(base,d,b,ridge,Color(moss,opacity),Color(rose,opacity*blush))
		stroke(top,a,.009,Color(honey,opacity*.51))
		cap.append(a)
		rim.append(b)
		back.append(c)
		foot = c
		ridge = b
		top = a
		base = d
	foot = Vector2(-1,0)
	for i in range(1,count+1):
		var a := cap[i-1]
		var b := rim[i-1]
		var c := back[i-1]
		var u := a.x
		var d := b.lerp(a,.15+.14*absf(u))
		if rich:
			# Furrows curve toward an off-centre apex. Tiny translucent scales
			# catch the last reflection of the grass side of the well.
			var tip := Vector2(asym*.22,-height*.97).lerp(a,.37+.2*sin(i))
			var s := tip.lerp(b,r(.3,.82))
			streak(tip,b,r(.018,.044),Color(honey,r(.04,.14)*opacity),-.013*u)
			if i%2==1 and absf(u)<.94:
				var size := rng.randf_range(.007,.024)
				fleck(s,size,size*.61,Color(honey,r(.24,.61)*opacity),u*.28)
				fleck(s-Vector2(size*1.9,size*.57),size*.31,size*.28,Color(honey,opacity*.29))
			if i%5==1:
				streak(d,b,.025,Color(honey,opacity*.24))
		var throat := fan+Vector2(u*.067,absf(u)*.041)
		if i<count:
			var shade := Color(sea,opacity*(.13+.26*(1.-absf(u))))
			two(throat,throat+Vector2(.005,-.002),c,foot,shade,Color(sea,.04))
			mark(c,throat,r(.004,.012),Color(sea,opacity*.44))
		stroke(foot,c,.009,Color(sea,opacity*.35))
		foot = c
	# Front gills spring from the stalk and curl out under the edge.
	var previous := Vector2(-1,0)
	for i in range(1,count+1):
		var u := -1+2.*i/count
		var fall := sqrt(maxf(0,1.-u*u))
		var to := rim[i-1]
		var from := fan+Vector2(u*.075,absf(u)*.031)
		var brightness := opacity*(.16+.31*fall)
		var tint := sea.lerp(honey,.24+.23*cos(i*2.13))
		if rich:
			var a := from.lerp(to,.24)-Vector2(-.023*u,.08)
			var b := from.lerp(to,.87)-Vector2(.008*u,.038)
			curl(from,a,b,to,Vector2(.005,r(.009,.028)),Color(tint,brightness*.63),Color(tint,brightness*1.49),5)
		else:
			mark(to,from,r(.023,.056),Color(tint,brightness))
		stroke(previous,to,.013,Color(honey,opacity*.83))
		if rich and i%5==2 and absf(u)>.46:
			var end: Vector2 = to+Vector2(sin(angle),cos(angle))*r(.17,.47)
			mark(to,end,.005,Color(sea,opacity*.44))
			fleck(end,.007,.013,Color(sea,opacity*.78),-angle)
		previous = to
	# Measure the tilted stalk once. Rotating its local bounding box instead
	# would include large empty corners well beyond the edge of the crown.
	var crop := Rect2(center,Vector2.ZERO)
	for point in pose*batch.vertices:
		crop = crop.expand(point)
	RenderingServer.canvas_item_set_custom_rect(item,true,crop.grow(2))
	RenderingServer.canvas_item_add_triangle_array(item,batch.indices,batch.vertices,batch.colors)
	batch = Strokes.new()
	_glow(center+Vector2(0,radius*.13),Vector2(1.04,.62)*radius,Color(sea,opacity*.33))

func _stem(at: Vector2, moss: Color, glow_ink: Color, opacity: float, angle: float, rich: bool) -> void:
	var foot := at+Vector2(sin(angle)*4.,cos(angle)*4.)
	var a := at+Vector2(-.23*sin(9.*angle),.55)
	var b := foot+Vector2(sin(angle*9.)*.71,-2.5)
	curl(at,a,b,foot,Vector2(.17,.51),Color(moss,opacity),Color(moss,opacity*.13),16)
	if rich:
		for i in 11:
			var u := (i-5)*.2
			var offset := Vector2(u*.073,0)
			var tint := glow_ink if i<4 else Color("b49cce")
			curl(at+offset,a+offset,b+offset*2,foot+offset*3,Vector2(r(.006,.02),.014),
				Color(tint,r(.14,.37)*opacity),Color(tint,0),11)
		for f: float in [0.12,0.15,0.18,0.216,0.31,0.37,0.425,0.52]:
			var point := at.bezier_interpolate(a,b,foot,f)
			var tangent := at.bezier_derivative(a,b,foot,f).normalized()
			var wide := tangent.orthogonal()*(.08+.16*f)
			streak(point-wide,point+wide,.017,Color(glow_ink,.18*opacity),.044)
		for i in 27:
			var end := at+Vector2(r(-.14,.14),r(.12,.26))
			streak(at,end,.022,Color(glow_ink,r(.12,.21)*opacity))
