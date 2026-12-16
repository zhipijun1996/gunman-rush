extends Node2D
## Greybox study. Silhouettes, including the negative space below the bridge,
## come from the live map. All scenery stays behind the play plane.
var room
var time := 0.0
var halo := GradientTexture2D.new()
var air := Node2D.new()
var locks := Node2D.new()
var distance := Node2D.new()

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
	for layer in [distance,air,locks]:
		add_child(layer)
	distance.z_index = -2
	air.z_index = -1
	locks.z_index = 1
	distance.draw.connect(_vault)
	air.draw.connect(_drift)
	locks.draw.connect(_ports)

func advance(delta: float) -> void:
	time += delta
	var offset: Vector2 = (room.camera.position - Vector2(1475,850))*0.028
	distance.position = offset
	air.position = offset*0.4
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

func _rays(x: float,y: float,length: float,bias: float,tint: Color) -> void:
	var a := Vector2(x,y)
	var b := a+Vector2(bias,length)
	for interval in [[-132,-77],[-69,-62],[-41,104],[116,140]]:
		_wash(distance,[a+Vector2(interval[0],0),a+Vector2(interval[1],0),
			b+Vector2(interval[1]*1.55,0),b+Vector2(interval[0]*1.55,0)], tint,Color(tint,0.0))

func _dial(center: Vector2,r: float,rotation_deg: float) -> void:
	var angle := deg_to_rad(rotation_deg)
	var shade := Color("101d383f")
	var light := Color("c2f2f21b")
	for i in 3:
		var start := angle + i*TAU/3
		var end := start+1.97
		distance.draw_arc(center,r,start,end,64,shade,30,true)
		distance.draw_arc(center,r+15,start,end,64,light,2,true)
		distance.draw_arc(center,r-23,start,end,64,shade,3,true)
	for i in 48:
		var u := Vector2.from_angle(angle+(i+0.5)*TAU/48)
		var major := i%4 == 0
		distance.draw_line(center+u*(r-24),center+u*(r-(50 if major else 33)),shade,9 if major else 4,true)

func _vault() -> void:
	var bg := distance
	_wash(bg,[Vector2(-100,-100),Vector2(3050,-100),Vector2(3050,1800),Vector2(-100,1800)],Color("2c485a"),Color("253549"))
	_glow(bg,Vector2(327,795),Vector2(1000,1090),Color("827babbe"))
	_glow(bg,Vector2(2320,772),Vector2(1400,930),Color("77a998c8"))
	_glow(bg,Vector2(932,1140),Vector2(630,960),Color("62a9cdc3"))
	_glow(bg,Vector2(1235,8),Vector2(400,940),Color("b2d7d995"))
	# A single large recess spans both tips. Two smaller rims reappear on turning back.
	_dial(Vector2(934,922),602,13)
	_dial(Vector2(934,922),479,71)
	# Fragments of the elevated bearing seen when climbing / dropping from the shaft.
	_dial(Vector2(1250,250),217,7)
	_dial(Vector2(441,708),224,51)
	_dial(Vector2(2414,625),299,34)
	# Steep, narrow silhouettes recede into haze. No horizontal top lips in the distance.
	for pair in [[110,831,168],[437,1220,83],[668,664,69],[777,1092,87],[1211,973,127],
			[1544,1179,152],[1907,831,94],[2124,639,118],[2250,1157,60],[2672,683,110],[2817,639,44]]:
		var p := Vector2(pair[0],pair[1])
		var w := float(pair[2])
		bg.draw_colored_polygon([p+Vector2(-w,950),p+Vector2(-w*0.45,w*0.67),p,p+Vector2(w*0.31,w*0.44),
			p+Vector2(w*0.7,950)],Color("192e4846"))
		bg.draw_colored_polygon([p+Vector2(-w*0.5,950),p,p+Vector2(w*0.31,w*0.44),p+Vector2(w*0.7,950)],Color("13254027"))
	_rays(474,376,995,-490,Color("c2ceff29"))
	_rays(2711,236,1170,-646,Color("daffc338"))
	_rays(1452,96,1610,-565,Color("cbf6ff29"))
	_glow(bg,Vector2(934,1590),Vector2(438,404),Color("68bed69d"))
	_glow(bg,Vector2(1799,1314),Vector2(425,578),Color("58c9d098"))
	_glow(bg,Vector2(2945,740),Vector2(500,451),Color("ecddb76e"))
	_glow(bg,Vector2(9,677),Vector2(318,324),Color("b0bbfd69"))

func _drift() -> void:
	for i in 145:
		var y := fposmod(i*643.0-time*(6+(i%11)),1720.0)
		var x := i*857%2950 + sin(time*0.53+i)*12.0
		var intensity := 0.18+0.15*sin(i*0.75+time*1.3)
		air.draw_line(Vector2(x,y),Vector2(x+0.7,y-2-i%3),Color(0.83,0.97,1,intensity),1.25,true)

func _draw() -> void:
	# Behind the broken span, twin stripes can be read independently from either floor.
	if room.layout.has("bridge"):
		var p: Vector2 = _shape(room.layout.bridge)[0].lerp(_shape(room.layout.bridge)[1],0.5)
		for stripe in [[-58,-50],[-45,10],[16,32]]:
			var a := p+Vector2(stripe[0],-490)
			var b := p+Vector2(stripe[1],-490)
			_wash(self,[a,b,b+Vector2(0,1040),a+Vector2(0,1040)],Color("97e8dc31"),Color("97e8dc08"))
	# Hangers behind the lip, with the other end disappearing into solid rock.
	for box in room.layout.oneway:
		var start := Vector2(box[0],box[1])
		var end := start + Vector2(box[2],0)
		if start.x == 1728 or end.x == 1944:
			var left := start.x == 1728
			var pin := start+Vector2(-25,-56) if left else end+Vector2(26,-54)
			var brace := start+Vector2(13,7) if left else end-Vector2(13,-7)
			draw_line(pin,brace,Color("1934499c"),5,true)
			draw_line(pin,brace,Color("69baba67"),1.8,true)
		if start.x >= 1728 and start.x < 1944 and start.y < 1004:
			for at in [start+Vector2(11,0),end-Vector2(11,0)]:
				draw_line(at-Vector2(0,418),at,Color("12273753"),3)
				draw_rect(Rect2(at-Vector2(2.5,6),Vector2(5,6)),Color("254457"))
	# Behind the shaft.
	for y in [206.0,346.0]:
		draw_line(Vector2(1060,y),Vector2(1440,y-60),Color("2838511d"),14,true)
		draw_line(Vector2(1060,y-16),Vector2(1440,y-76),Color("28385122"),3,true)
	for data in room.layout.poly:
		var points := _shape(data)
		var shadow := Transform2D(0.0,Vector2(10,26))*points
		draw_colored_polygon(shadow,Color("101d312f"))
	for data in room.layout.poly:
		_stone(_shape(data))
	for box in room.layout.solid:
		var r := Rect2(box[0],box[1],box[2],box[3])
		_stone([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])
	# Outside wall between the lower lip of port 4 and the return.
	draw_line(Vector2(0,925),Vector2(0,1100),Color("202e44"),12)
	draw_line(Vector2(5,925),Vector2(5,1100),Color("7792a8"),3)
	for box in room.layout.oneway:
		_shelf(Rect2(box[0],box[1],box[2],box[3]))

func _carve(body: PackedVector2Array, mask: PackedVector2Array, hue: Color) -> void:
	for piece in Geometry2D.intersect_polygons(body,mask):
		if Geometry2D.triangulate_polygon(piece).size() > 0:
			draw_colored_polygon(piece,hue)

func _stone(p: PackedVector2Array) -> void:
	if Geometry2D.is_polygon_clockwise(p):
		p.reverse()
	draw_colored_polygon(p,Color("263950"))
	var bounds := Rect2(p[0],Vector2.ZERO)
	for v in p:
		bounds = bounds.expand(v)
	var center := bounds.get_center()
	var shade := Color("162437")
	if center.x < 825: shade = Color("1e253e")
	if center.x > 1920: shade = Color("112637")
	for core in Geometry2D.offset_polygon(p,-10,Geometry2D.JOIN_MITER):
		draw_colored_polygon(core,shade)
		# Cut facets across the face, never beyond the collision hull.
		for x in range(int(bounds.position.x)-400,int(bounds.end.x)+500,365):
			var mid := Vector2(x,center.y)
			var fall := Vector2(-248,990)
			var shoulder := mid+Vector2(143+sin(x)*52,-108)
			_carve(core,[mid-fall,shoulder-fall,shoulder,mid+fall],Color("86b3c011"))
			_carve(core,[mid+fall,shoulder,shoulder-fall,mid+fall+Vector2(96,0)],Color("000b201e"))
		var dial := Vector2(941,720)
		if center.y < 420:
			dial = Vector2(443,695) if center.x < 940 else Vector2(2330,823)
		var radius := roundf(center.distance_to(dial)/90.0)*90.0
		for cut in [[-45,-38],[-27,3],[9,11]]:
			var arc := PackedVector2Array()
			for i in range(101):
				arc.append(dial+Vector2.from_angle((i+0.05)*0.0625)*(radius+cut[1]))
			for i in range(100,-1,-1):
				arc.append(dial+Vector2.from_angle((i+0.05)*0.0625)*(radius+cut[0]))
			_carve(core,arc,Color("729aac19"))
		if bounds.position.y == 0 or bounds.end.y == 1700:
			_masonry(core, center)
	for i in p.size():
		var a := p[i-1]
		var b := p[i]
		if a.x == b.x and (a.x == 0 or a.x == 2950): continue
		if a.y == b.y and (a.y == 0 or a.y == 1700): continue
		var u := (b-a).normalized()
		var na := _join(p,i-1)
		var nb := _join(p,i)
		# Only a horizontal, upward-facing edge gets a white landing line.
		if a.y == b.y and b.x > a.x:
			_band(a,b,na,nb,10,Color("55778d"))
			_band(a,b,na,nb,3.5,Color("c6d8e1"))
			draw_line(a,b,Color("e3f3fc"),0.96,true)
			if b.x-a.x > 300:
				_lintel(a,b)
		elif absf(u.x) < 0.12:
			_band(a,b,na,nb,3.2,Color("638099"))
		else:
			draw_line(a,b,Color("415975"),1.4,true)

func _lintel(a: Vector2,b: Vector2) -> void:
	# An uninterrupted lip spans the darker recessed panels below it.
	var inset := minf((b.x-a.x)*0.18,76.0)
	var l := a + Vector2(inset,16)
	var r := b + Vector2(-inset,16)
	for end in [l,r]:
		var side := 1.0 if end.x < (a.x+b.x)/2 else -1.0
		draw_line(end,end+Vector2(side*55,0),Color("122136"),9)
		for j in range(3):
			var p: Vector2 = end+Vector2(side*(j*11+5),-1)
			draw_line(p,p+Vector2(0,4),Color("43607a"),4)

func _join(p: PackedVector2Array, i: int) -> Vector2:
	var u := (p[i]-p[i-1]).normalized()
	var v := (p[(i+1)%p.size()]-p[i]).normalized()
	return Vector2(-u.y-v.y,u.x+v.x) / maxf(0.5,1.0+u.dot(v))

func _band(a: Vector2,b: Vector2,na: Vector2,nb: Vector2,depth: float,tint: Color) -> void:
	var d := minf(a.distance_to(b)*0.39,depth)
	draw_colored_polygon([a,b,b+nb*d,a+na*d],tint)

func _masonry(core: PackedVector2Array,center: Vector2) -> void:
	# Deep blocks are cut back into broad concentric terraces. Their seams
	# curve away from the playable surface, even at the outer edges of a shot.
	var origin := Vector2(245,1715) if center.x < 1200 else Vector2(2818,1630)
	if center.y < 650:
		origin = Vector2(160,46) if center.x < 1100 else Vector2(2825,5)
	for r in [134,220,445,666,1132]:
		var sector := PackedVector2Array()
		for j in 24:
			var angle := -PI*0.3+float(j)*TAU/24.0
			sector.append(origin+Vector2.from_angle(angle)*r)
		_carve(core,sector,Color("030f231a"))
		var wave := PackedVector2Array()
		var axis := (center-origin).angle()
		for j in range(-7,8):
			wave.append(origin+Vector2.from_angle(axis+j*PI/18)*(r+11))
		for j in range(7,-8,-1):
			wave.append(origin+Vector2.from_angle(axis+j*PI/18)*(r+6))
		_carve(core,wave,Color("85bbd01f"))
	for j in [-0.33,-0.11,0.02,0.36]:
		var d := (center-origin).normalized().rotated(j)
		var q := Vector2(-d.y,d.x)
		_carve(core,[origin+d*55,origin+d*1370,origin+d*1370+q*9,origin+d*69+q*5],Color("07162770"))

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
