extends Node2D
## Greybox study. Silhouettes, including the negative space below the bridge,
## come from the live map. All scenery stays behind the play plane.
var room
var time := 0.0
var halo := GradientTexture2D.new()
var air := Node2D.new()
var locks := Node2D.new()
var distance := Node2D.new()
var sails := Node2D.new()
var turf := Node2D.new()
var beds: Array[Vector2] = []
var climbing_faces: Array[Rect2] = []

func setup(host) -> void:
	room = host
	halo.gradient = Gradient.new()
	halo.gradient.offsets = PackedFloat32Array([0.0,0.25,0.55,1.0])
	halo.gradient.colors = PackedColorArray([Color.WHITE, Color(1,1,1,0.78),Color(1,1,1,0.28),Color(1,1,1,0)])
	halo.width = 384
	halo.height = 384
	halo.fill = GradientTexture2D.FILL_RADIAL
	halo.fill_from = Vector2(0.5,0.5)
	halo.fill_to = Vector2(0.5,1.0)
	for layer in [distance,sails,turf,air,locks]:
		add_child(layer)
	distance.z_index = -4
	sails.z_index = -3
	turf.z_index = -2
	sails.draw.connect(_mills)
	turf.draw.connect(_fields)
	air.z_index = -1
	locks.z_index = 1
	distance.draw.connect(_plain)
	air.draw.connect(_drift)
	locks.draw.connect(_ports)

func advance(delta: float) -> void:
	time += delta
	var offset: Vector2 = (room.camera.position - Vector2(1475,850))*Vector2(0.56,0.87)
	# At bell height, leave more sky between hanging metal and the horizon.
	offset.y += 45.0*(1.0-smoothstep(750,1300,room.camera.position.y))
	distance.position = offset
	turf.position = offset
	sails.position = offset
	sails.queue_redraw()
	air.queue_redraw()
	locks.queue_redraw()

func _glow(canvas: Node2D, at: Vector2, size: Vector2, hue: Color) -> void:
	canvas.draw_texture_rect(halo,Rect2(at-size,size*2.0),false,hue)

func _shape(data: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for pt in data:
		p.append(Vector2(pt[0],pt[1]))
	return p

func _wash(canvas: Node2D, corners: PackedVector2Array, start: Color, end: Color) -> void:
	canvas.draw_polygon(corners,PackedColorArray([start,start,end,end]))

func _join(p: PackedVector2Array, i: int) -> Vector2:
	var u := (p[i]-p[i-1]).normalized()
	var v := (p[(i+1)%p.size()]-p[i]).normalized()
	return Vector2(-u.y-v.y,u.x+v.x) / maxf(0.5,1.0+u.dot(v))

func _band(a: Vector2,b: Vector2,na: Vector2,nb: Vector2,depth: float,tint: Color) -> void:
	var d := minf(a.distance_to(b)*0.39,depth)
	draw_colored_polygon([a,b,b+nb*d,a+na*d],tint)

func _shelf(r: Rect2) -> void:
	var a := r.position
	var b := Vector2(r.end.x,a.y)
	draw_colored_polygon([a,b,r.end-Vector2(11,0),Vector2(a.x+11,r.end.y)],Color("173846"))
	draw_line(a+Vector2.DOWN*5,b+Vector2.DOWN*5,Color("359398"),6)
	draw_line(a+Vector2.DOWN*2,b+Vector2.DOWN*2,Color("81e3d6"),4)
	for i in range(7,int(r.size.x)-4,19):
		draw_line(a+Vector2(i,4),a+Vector2(i+5,9),Color("173846"),3,true)
	for x in [r.position.x+2,r.end.x-2]:
		draw_rect(Rect2(x-2,a.y,4,7),Color("b1fff1"))

func _ports() -> void:
	var enabled: bool = room.actor.traversal.hook_enabled
	var can_climb: bool = room.actor.traversal.wall_enabled
	var water := Color("7de9ff")
	var intensity := 0.5+0.12*sin(time*2.9)
	var light := Color("d4ffff")
	# Climbing flutes on the solid side of the long wall.
	for i in range(14):
		var y := 177.0+i*61
		var at := Vector2(1425,y)
		if not climbing_faces.any(func(face: Rect2) -> bool:
			return face.has_point(at-Vector2(0,10)) and face.has_point(at+Vector2(0,31))):
			continue
		locks.draw_line(at+Vector2(7,-10),at+Vector2(7,31),Color("102234"),6)
		for dy in [0,10]:
			locks.draw_line(at+Vector2(5,dy+4),at+Vector2(16,dy-4),water if can_climb else Color("6288a0"),3,true)
	# Echo the wall's paired cuts beneath the left end of the approach shelf.
	if can_climb:
		for box in room.layout.oneway:
			if box[0] < 1425 and box[0]+box[2] > 1425 and box[1] > 1060:
				for k in 2:
					var point := Vector2(box[0]+16+10*k,box[1]+10)
					locks.draw_line(point,point+Vector2(0,4),water,3,true)
	var barrier: Rect2 = room.latch
	var closed: bool = not room.latch_open
	var x := barrier.get_center().x
	for y in [barrier.position.y,barrier.end.y]:
		locks.draw_rect(Rect2(x-14,y-4,28,8),Color("123245"))
		locks.draw_rect(Rect2(x-9,y-1,18,2),water)
	if closed:
		locks.draw_rect(barrier,Color("132336"))
		for y in range(int(barrier.position.y)+4,int(barrier.end.y)-10,16):
			locks.draw_rect(Rect2(x-3,y,6,11),water if enabled else Color("87a9bf"))
	for hook in room.hooks:
		var c: Vector2 = hook.position
		var tint := water if enabled else Color("9cbacf")
		_glow(locks,c,Vector2(51,51),Color(tint,intensity*0.63))
		locks.draw_circle(c,18,Color("122436"),true,-1,true)
		locks.draw_arc(c,14,0,TAU,32,tint,3,true)
		locks.draw_circle(c,5,light,true,-1,true)
		for sign_x in [-1,1]:
			var edge := c+Vector2(sign_x*(22+3*intensity),0)
			locks.draw_polyline([edge+Vector2(sign_x*6,-7),edge,edge+Vector2(sign_x*6,7)],tint,3,true)

# Horizon follows most of the vertical camera travel. The two shores and
# crossing still have very different views through the same stand of mills.
const MILLS := [[298,830,65],[841,870,42],[928,855,65],[1201,872,111],
	[1514,868,38],[1605,854,58],[1865,901,95],[2110,853,57],[2635,836,73]]

func _plain() -> void:
	var bg := distance
	bg.draw_rect(Rect2(-100,-100,3150,327),Color("49a5ce"))
	_wash(bg,_shape([[-100,226],[3050,226],[3050,925],[-100,925]]),Color("49a5ce"),Color("c4efea"))
	_wash(bg,_shape([[-100,450],[3050,450],[3050,932],[-100,932]]),Color("47bcdc00"),Color("fff9cd"))
	bg.draw_rect(Rect2(-100,925,3150,950),Color("fff5cf"))
	var sun := Vector2(1336,766)
	_glow(bg,sun,Vector2(342,338),Color("fff1ad99"))
	bg.draw_circle(sun,40,Color("fffde7"),true,-1,true)
	for i in 29:
		var p := Vector2(i*721%3217-120,748-i*83%635)
		var h := 25.0+fmod(83.0*i,47.0)
		var cloud := _shape([[-2,0],[-0.6,-0.14],[-0.3,-0.35],[0.16,-0.4],[0.74,-0.95],
			[1.42,-1.07],[1.77,-0.85],[2.26,-0.87],[2.7,-0.55],[4.9,-0.4],[3.3,-0.24],[5.65,-0.15],[3.8,0.03]])
		bg.draw_colored_polygon(Transform2D(0,p).scaled_local(Vector2.ONE*h)*cloud, Color("ffffff76"))
		bg.draw_line(p+Vector2(-73,9),p+Vector2(h*3.0,9),Color("ffffff5b"),4)
	# Island silhouettes at the far edge of the fields.
	for i in 25:
		var x := i*143-100
		var y := 810+sin(i*28.8)*39.0+sin(i*4)*12.0
		bg.draw_colored_polygon(_shape([[x-157,930],[x-53,y+27],[x,y+21],[x+27,y],[x+85,y+5],[x+210,947]]),Color("b7dcd1"))
	_bank(bg,0,Color("9ecbb5"))
	for spec in MILLS:
		var c := Vector2(spec[0],spec[1])
		var r := float(spec[2])
		var tint := Color("82afaa")
		bg.draw_colored_polygon(Transform2D(0,c).scaled_local(Vector2.ONE*r)*_shape([
			[-0.35,5.6],[-0.16,-0.01],[0,-0.24],[0.16,-0.01],[0.35,5.6]]),tint)
		bg.draw_colored_polygon(Transform2D(0,c).scaled_local(Vector2.ONE*r)*_shape([
			[-0.35,5.6],[-0.16,-0.01],[0,-0.24],[0,5.6]]),Color("acd1b8"))
		bg.draw_line(c+Vector2(-0.23,0.03)*r,c+Vector2(0.23,0.03)*r,tint,r*0.05)

func _mills() -> void:
	for i in 7:
		var x := fposmod(time*18+497*i,3070.0)
		var mark := Vector2(x,590+sin(i*34)*85)
		for j in 3:
			var at := mark+Vector2(j*23,10*cos(j*4))
			var lift := 2+4*sin(time*2.2+j*0.55+i)
			sails.draw_polyline([at+Vector2(-7,-lift),at,at+Vector2(7,-lift)],Color("518998a3"),1.6,true)
	for spec in MILLS:
		var c := Vector2(spec[0],spec[1])
		var r := float(spec[2])
		if not room.atlas and (room.camera.position - c - sails.position).length_squared() > 590.0*590.0: continue
		for i in 4:
			sails.draw_set_transform(c,time*0.27+0.1*r+i*PI*0.5,Vector2.ONE*r)
			sails.draw_colored_polygon(_shape([[0.22,0],[1.0,0],[1.0,0.19],[0.32,0.13]]), Color("8bb6ab"))
			sails.draw_line(Vector2.ZERO,Vector2(1.03,0),Color("759fa2"),0.039)
			for mark in [0.84,0.93]:
				sails.draw_line(Vector2(mark,0.03),Vector2(mark,0.19),Color("c8ddba"),0.04)
		sails.draw_set_transform(Vector2.ZERO)
		sails.draw_circle(c,0.082*r,Color("719da0"))
		sails.draw_circle(c,0.04*r,Color("c9dec0"))

func _ridge(x: float,n: int) -> float:
	return 873.0+n*64.0+sin(x*0.009+n*2.4)*24 + sin(x*0.017+n)*8

func _bank(canvas: Node2D,n: int,tint: Color) -> void:
	var points := PackedVector2Array()
	for x in range(-100,3100,21):
		points.append(Vector2(x,_ridge(x,n)))
	points.append(Vector2(3100,1810))
	points.append(Vector2(-100,1810))
	canvas.draw_colored_polygon(points,tint)

func _fields() -> void:
	for i in 33:
		var x := 97*i+36
		var p := Vector2(x,_ridge(x,2))
		var h := 27.0+absf(sin(i*34))*42
		for j in 3:
			var v := p+Vector2(18*j,16)
			var scale_leaf := Vector2.ONE*h*(1.0-j*0.22)
			turf.draw_colored_polygon(Transform2D(0,v).scaled_local(scale_leaf)*_shape([
				[-0.11,0],[-0.15,-0.46],[0.04,-1],[0.12,-0.62],[0.13,0]]),Color("85b5a2"))
	for i in 9:
		var n := i+2
		var tone: Color = [Color("c3d580"), Color("9fc689"), Color("78b48f"),Color("68a998"),
			Color("66a394"),Color("529795"),Color("56908b"),Color("488687"),Color("438183")][i]
		_bank(turf,n,tone)
		if n == 2:
			for x in [364,767,1404,1712,2250,2861]:
				_chimes(Vector2(x,_ridge(x,3)-139))
		for j in 28:
			var x := (j*133+i*79)%3150-100
			var y := _ridge(x,n)
			var start := Vector2(x,y+9)
			var end := Vector2(x+64,_ridge(x+64,n)+8)
			turf.draw_colored_polygon([start,end,start+Vector2(9,5)],Color("fff3b138"))
			for k in 4:
				var base := Vector2(x+k*8,_ridge(x+k*8,n)+2)
				turf.draw_colored_polygon([base,base+Vector2(7+3*k,-6-3*k),base+Vector2(6,1)],tone)

# These thin silhouettes are part of the landscape, never targets.
func _chimes(base: Vector2) -> void:
	var dark := Color("729d89")
	for x in [-68,68]:
		var post := base+Vector2(x,-11)
		turf.draw_line(post,post+Vector2(0,210),dark,6,true)
		turf.draw_line(post-Vector2(5,-8),post+Vector2(5,8),dark,4,true)
		var tip := post+Vector2(53,7)
		turf.draw_colored_polygon([post,post+Vector2(28,5),tip,tip-Vector2(31,-5),post+Vector2(0,8)],Color("83ac93"))
	var path := PackedVector2Array()
	for i in 13:
		var at := base+Vector2((i-6)*68.0/6.0,19.0*sin(PI*i/12))
		path.append(at)
		if i != 2 and i != 6 and i != 10: continue
		var knot := at+Vector2(3,17 if i == 6 else 12)
		turf.draw_line(at,knot,dark,1.8,true)
		var bell := _shape([[-5,-2],[-2,-5],[3,-5],[6,-2],[7,6],[11,10],[-9,11],[-6,5]])
		turf.draw_colored_polygon(Transform2D(-0.18,knot)*bell,dark)
		turf.draw_line(knot,knot+Vector2(5,15),dark,4,true)
		var tail := knot+Vector2(5,15)
		turf.draw_colored_polygon([tail,tail+Vector2(18,11),tail+Vector2(21,18),tail+Vector2(5,10)],dark)
	turf.draw_polyline(path,dark,2,true)

func _draw() -> void:
	beds.clear()
	climbing_faces.clear()
	_upper_frame()
	_hill_base()
	# From left to right: hoist, two bridge spans, then the bell loft.
	_pier(1100,1328,1656,17,32)
	_pier(1368,1328,1656,23,91)
	_pier(1647,1328,1520,28,11)
	_pier(2035,1030,1380,16,58)
	_pier(2172,743,1530,19,18)
	_pier(2410,743,1250,20,39)
	draw_polyline(_shape([[2172,921],[2264,747],[2332,747],[2410,921]]),Color("65634e94"),14,true)
	draw_line(Vector2(2112,1032),Vector2(2170,1098),Color("686e58ad"),13,true)
	draw_line(Vector2(1032,1473),Vector2(1100,1379),Color("666851a5"),12,true)
	for box in room.layout.oneway:
		var a := Vector2(box[0],box[1])
		var b := a+Vector2(box[2],0)
		if a.x == 407:
			draw_line(Vector2(506,1368),Vector2(551,1312),Color("36555b83"),7,true)
		elif a.x == 680:
			draw_line(Vector2(708,946),Vector2(659,1080),Color("39576388"),8,true)
			draw_line(Vector2(783,946),Vector2(659,1080),Color("39576388"),5,true)
		elif a.x == 1380:
			draw_line(Vector2(1460,1174),Vector2(1535,1313),Color("39576377"),6,true)
		elif a.x == 181 or a.x == 2480:
			# Short cantilevers return into the nearest solid wall.
			var pin := Vector2(148,825)
			var foot := a+Vector2(25,7)
			if a.x == 2480:
				pin = Vector2(2736,957)
				foot = b-Vector2(25,-7)
			draw_line(pin,foot,Color("3a5c6082"),4,true)
		if a.x >= 1728 and a.x < 1944 and a.y < 1004:
			# The upper bypass braces against its two banks in the open air.
			for support in [[Vector2(1705,1010),a+Vector2(15,5)],[Vector2(1995,1010),b-Vector2(15,-5)]]:
				draw_line(support[0],support[1],Color("36555b83"),6,true)
				draw_line(support[0],support[1],Color("d9ecb288"),1,true)
		elif a.x == 1728 or b.x == 1944:
			var d := -1 if a.x == 1728 else 1
			var end := a if d < 0 else b
			draw_line(end+Vector2(d*55,1260-end.y if d < 0 else 1020-end.y),end+Vector2(-d*13,7),Color("284e5ca3"),5,true)
	for data in room.layout.poly:
		draw_colored_polygon(Transform2D(0,Vector2(8,13))*_shape(data),Color("304d6026"))
	# Both pieces overlap underneath the true western exit. Only expose
	# the exterior contour, so no grass line suggests a walkable seam.
	var walls: Array = room.layout.poly
	for contour in Geometry2D.merge_polygons(_shape(walls[2]),_shape(walls[3])):
		_stone(contour)
	for i in walls.size():
		if i == 2 or i == 3: continue
		var shape := _shape(walls[i])
		if shape[0] == Vector2(1048,1308) and shape.size() == 8:
			var pier := Rect2(shape[2],shape[6]-shape[2])
			_timber(pier)
			_girder(Rect2(shape[2],shape[4]-shape[2]))
			_girder(Rect2(shape[0],shape[6]-shape[0]))
		elif shape.size() == 4 and shape[0].y >= 600 and shape[0].x >= 1944:
			_girder(Rect2(shape[0],shape[2]-shape[0]))
		elif shape[0].y >= 600:
			_stone(shape)
		elif shape.size() == 4:
			var post := Rect2(shape[0],shape[2]-shape[0])
			var mount := 5.0
			if post.position.x == 1425:
				for face in climbing_faces:
					mount = maxf(mount,face.end.y)
				climbing_faces.append(post)
			if post.position.y > mount:
				for x in [post.position.x+6,post.end.x-6]:
					draw_line(Vector2(x,mount),Vector2(x,post.position.y),Color("57666c77"),2)
			_timber(post)
			if mount > 5:
				# Reveal the narrow passage at the back of the tower.
				for y in [post.position.y+5,mount-6]:
					draw_rect(Rect2(post.position.x,y-4,post.size.x,8),Color("dd9446"))
					draw_rect(Rect2(post.position.x,y-4,post.size.x,2),Color("fff6b7"))
		else:
			# The two L-shaped lintels mirror one another.
			var left := shape[0].x == 0
			var height := shape[2].y if left else shape[4].y
			var lip := shape[5].y if left else shape[2].y
			_timber(Rect2(shape[0].x,0,shape[1].x-shape[0].x,height))
			_timber(Rect2(shape[0].x if left else shape[4].x,height,
				shape[3].x if left else shape[1].x-shape[4].x,lip-height))
	for box in room.layout.solid:
		var r := Rect2(box[0],box[1],box[2],box[3])
		if r.position.y < 600:
			_timber(r)
		else:
			_stone([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])
	# The two genuine exits share a brass threshold. The lower cliff
	# below the latch has continuous soil all the way to the edge.
	for threshold in [[0,768,1],[2950,852,-1]]:
		var at := Vector2(threshold[0],threshold[1]+6)
		var tip := at+Vector2(46*threshold[2],0)
		draw_line(at,tip,Color("b97d4e"),11)
		draw_line(at-Vector2(0,4),tip-Vector2(0,4),Color("ffefb2"),4)
	for box in room.layout.oneway:
		_shelf(Rect2(box[0],box[1],box[2],box[3]))

func _carve(body: PackedVector2Array, mask: PackedVector2Array, hue: Color) -> void:
	for piece in Geometry2D.intersect_polygons(body,mask):
		if Geometry2D.triangulate_polygon(piece).size() > 0:
			draw_colored_polygon(piece,hue)

func _stone(p: PackedVector2Array) -> void:
	if Geometry2D.is_polygon_clockwise(p):
		p.reverse()
	draw_colored_polygon(p,Color("325159"))
	var bounds := Rect2(p[0],Vector2.ZERO)
	for v in p: bounds = bounds.expand(v)
	for core in Geometry2D.offset_polygon(p,-8,Geometry2D.JOIN_MITER):
		draw_colored_polygon(core,Color("203849"))
		var down := 1 if bounds.position.y > 0 else -1
		var edge := bounds.position.y if down > 0 else bounds.end.y
		for j in 3:
			var scallop := PackedVector2Array()
			for x in range(int(bounds.position.x)-50,int(bounds.end.x)+92,46):
				scallop.append(Vector2(x,edge+down*(58+j*105+sin(x*0.012+j*4)*48)))
			scallop.append(Vector2(bounds.end.x+100,edge-down*260))
			scallop.append(Vector2(bounds.position.x-100,edge-down*260))
			_carve(core,scallop,Color("48877433"))
		for x in range(int(bounds.position.x)-210,int(bounds.end.x)+280,149):
			var mid := Vector2(x,bounds.get_center().y+sin(x)*76)
			var fall := Vector2(-125,740)
			var shoulder := mid+Vector2(90+sin(x)*45,-77)
			_carve(core,[mid-fall,shoulder-fall,shoulder,mid+fall],Color("86b3c014"))
			_carve(core,[mid+fall,shoulder,shoulder-fall,mid+fall+Vector2(96,0)],Color("000b2020"))
	for i in p.size():
		var a := p[i-1]
		var b := p[i]
		if a.x == b.x and (a.x == 0 or a.x == 2950): continue
		if a.y == b.y and (a.y == 0 or a.y == 1700): continue
		var na := _join(p,i-1)
		var nb := _join(p,i)
		if a.y == b.y and b.x > a.x:
			# Keep soil below each horizontal edge, even at inside corners.
			na.x = maxf(0.0,na.x)
			nb.x = minf(0.0,nb.x)
			_band(a,b,na,nb,21,Color("3e795a"))
			_band(a,b,na,nb,11,Color("87ba4c"))
			_band(a,b,na,nb,4,Color("e9f58b"))
			draw_line(a,b,Color("fff9ce"),1.2,true)
			for x in range(int(a.x)+6,int(b.x)-5,11):
				var at := Vector2(x,a.y)
				beds.append(at)
				draw_colored_polygon([at+Vector2(-3,10),at+Vector2(5,11),at+Vector2(-4,18+5*sin(x))],Color("87ba4c"))
		elif a.x == b.x:
			_band(a,b,na,nb,3.2,Color("74988a"))
		else:
			draw_line(a,b,Color("456b69"),2,true)
			if b.x < a.x:
				_foliage(a,b)

func _foliage(a: Vector2,b: Vector2) -> void:
	# Flat clusters wrap the underside. Break up long ceiling faces and
	# leave the moving boards and wall entrances unobstructed.
	if a.x < 183 or a.x-b.x < 43: return
	var count := int((a.x-b.x)/23.0)
	for j in count:
		var at := a.lerp(b,(j+0.5)/count)
		if (at.x > 725 and at.x < 1200 and at.y > 1200) or (at.x > 1940 and at.y > 1000): continue
		var height := 0.5+0.5*sin(0.023*at.x+0.012*at.y)
		if height < 0.18: continue
		for k in 3:
			var p := at+Vector2((k-1)*9,-11)
			var h := 9.0+height*(16+9*sin(at.x+k))
			var tip := p+Vector2(8+8*k,h)
			var mid := p.lerp(tip,0.6)
			var leaf: Color = [Color("305849"),Color("3a7861"),Color("27524c")][k]
			draw_colored_polygon([p-Vector2(7,0),mid-Vector2(9,2),tip,mid+Vector2(3,-7),p+Vector2(5,0)],leaf)
		if height > 0.74 and j%3 == 0:
			var tail := at+Vector2(9,23+13*cos(at.x))
			draw_line(at,tail,Color("397056"),2,true)
			for side in [-1,1]:
				var stem := tail.lerp(at,0.17 if side < 0 else 0.41)
				draw_colored_polygon([stem,stem+Vector2(side*8,1),stem+Vector2(side*12,13),stem+Vector2(0,5)],Color("579360"))

func _drift() -> void:
	var view := Rect2(room.camera.position-Vector2(490,320),Vector2(980,640))
	var bells: Array = room.mechanism.bells.values()
	for at in beds:
		if not room.atlas and not view.has_point(at): continue
		var wind := 0.0
		for s in bells:
			if s.state == 1:
				wind += s.dir*(1.0-smoothstep(50.0,237.0,at.distance_to(s.wave)))
		var h := 7.0+pow(0.5+0.5*sin(at.x*0.037),3)*27
		# Separate the pale tips from the two bell clappers and the beetle.
		if absf(at.x-382) < 42 or absf(at.x-2388) < 42 or absf(at.x-2100) < 45:
			h = minf(h,10.0)
		var sway := 0.5+0.2*sin(time*2.8-at.x*0.06)+wind*1.75
		for i in 4:
			var foot := at+Vector2(i*3-5,1)
			var v := Vector2(sway+0.22*(i-1),-1+0.66*absf(wind))*h*(0.7+0.32*sin(at.x+i*15))
			var tint := Color("629046") if i%2 else Color("aac549")
			air.draw_colored_polygon([foot,foot+v*0.6-Vector2(3,0),foot+v,foot+v*0.43+Vector2(1,0),foot+Vector2(4,0)],tint)
			if i == 2 and h > 17:
				var stalk := foot+v*1.26
				# The seed stays a convex diamond even when flattened by the gust.
				var axis := v.normalized()
				var wing := axis.orthogonal()*2.6
				var tip := stalk+axis*7.0
				air.draw_line(foot,stalk,Color("809e48"),1.4,true)
				air.draw_colored_polygon([stalk-axis*6.0,stalk-wing,tip,stalk+wing],Color("f9dd77"))
	for i in 19:
		var at := Vector2(fposmod(i*537.0+time*46,3260)-120,i*431%1616)
		if not room.atlas and not view.has_point(at): continue
		var span := 96.0+67.0*sin(time*1.2+i)
		var lift := 5.0*sin(time+i)
		air.draw_colored_polygon([at,at+Vector2(span*0.5,lift-1), at+Vector2(span,lift*2),
			at+Vector2(span*0.5,lift+2)],Color("fffff75d"))
	for i in 114:
		var y := i*643%1720+sin(time*1.7+i)*7
		var x := fposmod(i*857.0+time*(32+i%31),2960)
		var at := Vector2(x,y)
		if not room.atlas and not view.has_point(at): continue
		air.draw_line(at,at+Vector2(6,cos(time+i)*2),Color("ffffe79d"),1.5,true)

# Only the inboard edge of the outer frame is visible. The overhead cables
# stop on the two masts, leaving the vertical port entirely open.
func _upper_frame() -> void:
	for segment in [[0,1075],[1425,2950]]:
		var a := Vector2(segment[0],0)
		var b := Vector2(segment[1],0)
		draw_line(a,b,Color("294758"),14)
		draw_line(a+Vector2(0,6),b+Vector2(0,6),Color("b78458"),2)
		for x in range(segment[0]+30,segment[1]-40,172):
			draw_rect(Rect2(x,0,11,10),Color("c18c58"))
			draw_rect(Rect2(x+2,0,3,9),Color("f5d899"))

func _timber(r: Rect2) -> void:
	var vertical := r.size.y > r.size.x
	var a := r.position
	var b := r.end
	draw_rect(r,Color("283e4c"))
	draw_rect(r.grow(-3),Color("6f5144"))
	draw_rect(r.grow(-9),Color("38444a"))
	var across := Vector2.RIGHT if vertical else Vector2.DOWN
	var along := Vector2.DOWN if vertical else Vector2.RIGHT
	var width := r.size.dot(across)
	var length := r.size.dot(along)
	var n := maxi(1,roundi(length/87.0))
	for i in n:
		var low := a + along*(length*i/n)
		var high := a + along*(length*(i+1)/n)
		for side in [0,1]:
			var p := low+across*lerpf(7,width-7,side)+along*4
			var q := high+across*lerpf(width-7,7,side)-along*4
			draw_line(p,q,Color("614d43"),5,true)
			draw_line(p+across,q+across,Color("947154"),2,true)
	draw_line(a+across*3,b-across*(width-3),Color("d5b580"),2)
	draw_line(a+across*(width-3),b-across*3,Color("cb9963"),2)
	for i in range(n+1):
		var p := a+along*clampf(length*i/n,6,length-6)
		draw_line(p,p+across*width,Color("25404e"),12)
		draw_line(p-along*3,p-along*3+across*width,Color("bb9161"),2)
		for dx in [6,width-6]:
			draw_circle(p+across*dx+along,1.7,Color("edd59b"))
	if a.y > 0:
		draw_line(a+Vector2(0,1),Vector2(b.x,a.y+1),Color("fff2b6"),2)

# Rear structures are deliberately lighter than anything with collision.
# These broad, flared supports carry the span without drawing a false lip.
func _pier(x: float, top: float, bottom: float, radius: float, arm: float) -> void:
	var head := Vector2(x,top)
	var foot := Vector2(x,bottom)
	var h := minf(arm*1.14,(bottom-top)*0.41)
	var shade := Color("55736fba")
	var timber := Color("7e8066ca")
	for d in [-1,1]:
		var p := head+Vector2(d*(arm+radius),0)
		draw_line(p,head+Vector2(0,h),shade,14,true)
		draw_line(p,head+Vector2(0,h),Color("c7b48385"),6,true)
	draw_colored_polygon([head+Vector2(-radius-15,0),head+Vector2(15+radius,0),
		head+Vector2(radius,32),foot+Vector2(radius*1.3,0),
		foot-Vector2(radius*1.3,0),head+Vector2(-radius,32)],shade)
	draw_line(head,foot,timber,radius*0.9)
	for y in [top+22,top+h,bottom-30]:
		draw_rect(Rect2(x-radius*1.55,y-5,3.1*radius,10),Color("4b6662c9"))
		draw_rect(Rect2(x-radius*1.55,y-5,3.1*radius,2),Color("c4b69382"))
	draw_colored_polygon([foot+Vector2(-radius*1.3,-29),foot+Vector2(radius*1.3,-29),
		foot+Vector2(radius*1.85,0),foot-Vector2(radius*1.85,0)],Color("5b7e70"))

func _hill_base() -> void:
	# Recessed arch keystone above the low route. Horizontal sightlines
	# remain continuous from the ground-level entrance to the first step.
	var arch := _shape([[484,1545],[502,1468],[520,1435],[564,1325],[698,1325],
		[708,1417],[690,1545],[650,1545],[645,1442],[627,1416],[592,1408],
		[564,1430],[553,1477],[550,1545]])
	draw_colored_polygon(arch, Color("518477d6"))
	draw_polyline(arch.slice(7), Color("749d7e"),12,true)
	draw_polyline(_shape([[498,1545],[530,1454],[540,1370],[679,1370],[684,1434],[675,1545]]),
		Color("355e6084"),20,true)
	for i in 7:
		var p := Vector2(601,1451)+Vector2.from_angle(-PI+PI*i/6)*60
		draw_line(p,p+(p-Vector2(601,1451))*0.33,Color("42676892"),3,true)

func _girder(r: Rect2) -> void:
	var a := r.position
	var w := r.size.x
	var h := r.size.y
	var count := maxi(2,roundi(w/72))
	# A flat sill and dark timber web distinguish solid beams from the
	# much thinner mint boards which allow the player to drop through.
	draw_rect(r,Color("263d4a"))
	draw_rect(r.grow(-5),Color("354e53"))
	for i in count:
		var p := a+Vector2(i*w/count,0)
		var q := p+Vector2(w/count,0)
		var tip := p.lerp(q,0.5)+Vector2(0,h-5)
		draw_polyline([p+Vector2(0,7),tip,q+Vector2(0,7)],Color("785944"),9,true)
		draw_polyline([p+Vector2(0,8),tip,q+Vector2(0,8)],Color("aa865e"),3,true)
	for y in [a.y+5,r.end.y-6]:
		draw_rect(Rect2(a.x+2,y-4,w-4,8),Color("845c43"))
		draw_rect(Rect2(a.x+2,y-4,w-4,2),Color("bb9260"))
	for i in range(count+1):
		var x := clampf(a.x+i*w/count,a.x+6,r.end.x-6)
		draw_rect(Rect2(x-5,a.y,10,h),Color("2b414d"))
		draw_circle(Vector2(x,a.y+8),2.0,Color("d2a366"))
	draw_rect(Rect2(a,Vector2(w,3)),Color("fff0b4"))
