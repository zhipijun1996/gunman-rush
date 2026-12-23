extends "geometry.gd"
## P04 greybox. The deck and tooth spans come from the live collision data.
const ROCK := Color("213b49")
const LIP := Color("448477")
const LIGHT := Color("85c3a3")

func observe(_room, _player, _controller, _data) -> void:
	# Narrow beds need a whole tooth even when shorter than an atlas tile.
	# Keep the normal spike layer available in the alternate geometry view.
	for child in room.get_children():
		if child is WorldSpikeArt:
			child.visible = not visible
			visibility_changed.connect(func(): child.visible = not visible)

func _draw() -> void:
	draw_rect(bounds.grow(640), Color("fff3d9"))
	for i in 2:
		var band := PackedVector2Array([Vector2(-640,2000)])
		for x in range(-640,4200,32):
			var y := 580 + 91*i + 106*sin(x*.0022 - .9) + .15*x
			band.append(Vector2(x,y))
		band.append(Vector2(4200,2000))
		draw_colored_polygon(band, Color("e4ead5") if i == 0 else Color("c2dbd1"))
	for shape in contours:
		draw_colored_polygon(shape, ROCK)
		# The free-standing wings are the only contours wholly inside the room.
		var box := Rect2(shape[0],Vector2.ZERO)
		for p in shape: box = box.expand(p)
		if bounds.encloses(box): _wing(shape)
	for i in room.platforms.size():
		var rect := room.platforms[i]
		if i in room.one_way_indices:
			_grate(rect)
		else:
			draw_rect(rect, ROCK)
			if rect.position.y < bounds.end.y:
				_deck(rect.position,rect.size.x)
	# Overdraw the bridge root here. Its entire crossing remains hazardous.
	for spike: Dictionary in room.spike_strips:
		_teeth(FixedWorldProvider.rect(spike.bounds))

func _wing(shape: PackedVector2Array) -> void:
	# A slim dark underside follows the actual facets, including the arch.
	var inner := Transform2D(0,Vector2(0,-14)) * shape
	for face in Geometry2D.intersect_polygons(shape,inner):
		draw_colored_polygon(face,Color("305365"))

func _deck(start: Vector2, width: float) -> void:
	# Each safe tread, including those let into a wing, is a solid rectangle.
	for spike: Dictionary in room.spike_strips:
		var danger := FixedWorldProvider.rect(spike.bounds)
		if danger.end.y == start.y and danger.position.x == start.x and danger.size.x == width:
			return
	draw_rect(Rect2(start,Vector2(width,10)),LIP)
	draw_rect(Rect2(start,Vector2(width,3)),LIGHT)

func _teeth(danger: Rect2) -> void:
	# The whole rectangle hurts, including the spaces between the points.
	draw_rect(danger,Color("e9554131"))
	var root := Vector2(danger.position.x,danger.end.y)
	# Connect adjacent teeth inside the solid along the fall of the stair.
	var depth := 7.0
	var heel := root + Vector2.DOWN * depth
	var toe := danger.end + Vector2.DOWN * depth
	for spike: Dictionary in room.spike_strips:
		var other := FixedWorldProvider.rect(spike.bounds)
		var drop := other.end.y - danger.end.y
		if drop <= 0 or drop > danger.size.y * 1.5: continue
		if other.end.x == root.x: heel.y += drop
		if other.position.x == toe.x: toe.y += drop
	var bed := PackedVector2Array([root,danger.end,toe,heel])
	if toe.y == heel.y:
		draw_colored_polygon(bed,Color("ad4038"))
	else:
		for shape in contours:
			for cut in Geometry2D.intersect_polygons(shape,bed):
				draw_colored_polygon(cut,Color("ad4038"))
	# Short side teeth sweep outwards. Long rows stand upright.
	var lean := 0.78 if danger.size.x < 44 else 0.52
	var count := maxi(1,roundi(danger.size.x / 35.0))
	var step := danger.size.x / count
	for i in count:
		var left := root + Vector2(i*step,0)
		var tip := left + Vector2(step*lean,-danger.size.y)
		var mid := left + Vector2(step*(lean-.21),0)
		draw_colored_polygon(PackedVector2Array([left,tip,left+Vector2(step,0)]),Color("db4d3f"))
		draw_colored_polygon(PackedVector2Array([left,tip,mid]),Color("ff8254"))

func _grate(rect: Rect2) -> void:
	draw_rect(rect, Color("573d33"))
	var slots := roundi(rect.size.x/19.0)
	var step := rect.size.x/slots
	for i in slots:
		var pos := rect.position + Vector2(i*step+1.5,0)
		draw_rect(Rect2(pos,Vector2(step-3,6)), Color("eeac4e"))
		draw_rect(Rect2(pos,Vector2(step-3,2)), Color("ffdf85"))
