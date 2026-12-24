extends "geometry.gd"
## P04 greybox. Read the colliders again at draw time. The live spike
## strips and the gear are ordinary room actors in front of this layer.
const ROCK := Color("223c49")
const LIP := Color("47796e")
const STONE := Color("93b3a7")
const SHADE := Color("7c9e93")
const LIGHT := Color("b4cbbb")

var axles := PackedVector2Array()

func setup(data: Dictionary, options: Dictionary) -> void:
	super.setup(data, options)
	for device: Dictionary in data.devices:
		if device.id == "hazard.gear":
			axles.append(Vector2(device.x,device.y))

func _draw() -> void:
	draw_rect(bounds.grow(640), Color("faf1d7"))
	# Low contrast through the bridge keeps both landings visible at its mouth.
	for i in 2:
		var band := PackedVector2Array([Vector2(-640,2000)])
		for x in range(-640,4200,32):
			var y := 580 + 91*i + 106*sin(x*.0022 - .9) + .15*x
			band.append(Vector2(x,y))
		band.append(Vector2(4200,2000))
		draw_colored_polygon(band, Color("e3e9d5") if i == 0 else Color("c4dbd1"))
	_arches()
	for shape in contours:
		draw_colored_polygon(shape, ROCK)
		# Only horizontal, upward-facing edges of the bridge are footing.
		for i in shape.size():
			var a := shape[i-1]
			var b := shape[i]
			if a.y != b.y or b.x <= a.x: continue
			var mid := (a+b)/2
			if not Geometry2D.is_point_in_polygon(mid+Vector2.DOWN, shape): continue
			# The slopes inside the well start directly under solid banks.
			if room.platforms.any(func(rect: Rect2): return rect.has_point(mid+Vector2.UP)): continue
			_surface(a, b.x-a.x, true)
	for i in room.platforms.size():
		var rect := room.platforms[i]
		if i in room.one_way_indices:
			_grate(rect)
		else:
			draw_rect(rect, ROCK)
			_surface(rect.position, rect.size.x)

	# Red inserts show through the rotating spokes of the stock hazard.
	for axle in axles:
		draw_circle(axle, 28, Color("241a25"))
		draw_circle(axle, 21, Color("c73c25"), false, 4)
		draw_circle(axle, 13, Color("c73c25"), false, 4)

func _surface(at: Vector2, width: float, bridge := false) -> void:
	for spike: Dictionary in room.spike_strips:
		var danger := FixedWorldProvider.rect(spike.bounds)
		if danger.end.y == at.y and danger.position.x == at.x and danger.size.x == width:
			draw_rect(danger, Color("ee6c4933"))
			draw_rect(Rect2(at, Vector2(width,39-danger.size.y if bridge else 13)), Color("ae463d"))
			return
	draw_rect(Rect2(at, Vector2(width,9)), LIP)
	draw_rect(Rect2(at, Vector2(width,2)), Color("72b29c"))

# The recessed masonry is scenery only. Its curved top dips away from the
# wheel and never adds a dark sill between the two open grates.
func _arches() -> void:
	var crown := PackedVector2Array([Vector2(590,326), Vector2(728,326)])
	_bend(crown, Vector2(810,391), Vector2(907,302))
	crown.append_array([Vector2(1068,302), Vector2(1190,350), Vector2(1630,350), Vector2(1796,330)])
	var wall := crown.duplicate()
	_bend(wall, Vector2(1650,395), Vector2(1616,500))
	wall.append(Vector2(1545,500))
	_curve(wall, Vector2(1503,375), Vector2(1252,375), Vector2(1207,500))
	wall.append(Vector2(1131,500))
	_curve(wall, Vector2(1087,334), Vector2(758,334), Vector2(678,500))
	wall.append_array([Vector2(605,500), Vector2(605,358)])
	draw_colored_polygon(wall, STONE)
	var west := PackedVector2Array([Vector2(657,503)])
	_curve(west, Vector2(733,312), Vector2(1097,312), Vector2(1151,503))
	var east := PackedVector2Array([Vector2(1190,505)])
	_curve(east, Vector2(1224,363), Vector2(1532,363), Vector2(1563,505))
	for arch in [west,east]:
		draw_polyline(arch, LIGHT, 21, true)
		draw_polyline(arch, SHADE, 6, true)
	crown.append_array([Vector2(1666,389), Vector2(1140,389)])
	_bend(crown, Vector2(1040,334), Vector2(894,336))
	_bend(crown, Vector2(797,386), Vector2(728,348))
	crown.append(Vector2(602,348))
	draw_colored_polygon(crown, SHADE)
	var end := PackedVector2Array([Vector2(1600,501)])
	_bend(end, Vector2(1640,400), Vector2(1741,355))
	draw_polyline(end, LIGHT, 10, true)
	draw_colored_polygon([Vector2(919,333),Vector2(930,386),Vector2(956,386),Vector2(970,330)], SHADE)
	_pier(640,675,66)
	_pier(1170,725,83)
	_pier(1580,785,70)

func _curve(line: PackedVector2Array, a: Vector2, b: Vector2, end: Vector2) -> void:
	var start := line[-1]
	for i in range(1,33):
		line.append(start.bezier_interpolate(a,b,end,i/32.0))

func _bend(line: PackedVector2Array, control: Vector2, end: Vector2) -> void:
	_curve(line, line[-1].lerp(control,2.0/3), end.lerp(control,2.0/3), end)

func _pier(x: float, foot: float, width: float) -> void:
	draw_set_transform(Vector2(x,0), 0, Vector2(width,1))
	draw_colored_polygon([Vector2(-.56,500),Vector2(.56,500),Vector2(.45,foot-36),Vector2(-.45,foot-36)], STONE)
	draw_colored_polygon([Vector2(-.37,500),Vector2(.17,500),Vector2(.12,foot-36),Vector2(-.29,foot-36)], LIGHT)
	draw_rect(Rect2(-.60,foot-42,1.2,28), SHADE)
	draw_rect(Rect2(-.68,foot-20,1.36,20), STONE)
	draw_rect(Rect2(-.57,foot-42,1.14,6), LIGHT)
	draw_rect(Rect2(-.66,470,1.32,44), SHADE)
	draw_rect(Rect2(-.72,480,1.44,24), STONE)
	draw_rect(Rect2(-.65,478,1.30,20), SHADE)
	draw_rect(Rect2(-.71,478,1.42,11), LIGHT)
	draw_set_transform(Vector2(x,424))
	draw_circle(Vector2.ZERO, 31, SHADE)
	draw_circle(Vector2.ZERO, 25, LIGHT)
	draw_circle(Vector2.ZERO, 21, STONE)
	draw_colored_polygon([Vector2(0,-19), Vector2(6,-6), Vector2(19,0), Vector2(6,6),
		Vector2(0,19), Vector2(-6,6), Vector2(-19,0), Vector2(-6,-6)], LIGHT)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _grate(rect: Rect2) -> void:
	draw_rect(rect, Color("573d33"))
	var slots := roundi(rect.size.x/19.0)
	var step := rect.size.x/slots
	for i in slots:
		var pos := rect.position + Vector2(i*step+1.5,0)
		draw_rect(Rect2(pos,Vector2(step-3,6)), Color("eeac4e"))
		draw_rect(Rect2(pos,Vector2(step-3,2)), Color("ffdf85"))
