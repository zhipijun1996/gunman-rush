extends "geometry.gd"
## P04 greybox. Read the colliders again at draw time. The live spike
## strips and the gear are ordinary room actors in front of this layer.
const ROCK := Color("223c49")
const LIP := Color("47796e")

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
	for shape in contours: draw_colored_polygon(shape, ROCK)
	for i in room.platforms.size():
		var rect := room.platforms[i]
		if i in room.one_way_indices:
			_grate(rect)
			continue
		draw_rect(rect, ROCK)
		var clear := true
		for spike: Dictionary in room.spike_strips:
			var danger := FixedWorldProvider.rect(spike.bounds)
			if is_equal_approx(danger.end.y,rect.position.y) and rect.has_point(Vector2(danger.get_center().x,rect.position.y)):
				clear = false
				# Mark the exact hazardous span, even where the atlas has gaps.
				draw_rect(danger,Color("ee6c4933"))
				draw_rect(Rect2(rect.position,Vector2(rect.size.x,13)),Color("ae463d"))
		# The shield beside the sentry is flush with the underside of the thorn bed.
		for other: Rect2 in room.platforms:
			if other.has_point(Vector2(rect.get_center().x, rect.position.y - 1.0)):
				clear = false
				break
		if clear and rect.position.y < bounds.end.y:
			draw_rect(Rect2(rect.position, Vector2(rect.size.x,9)), LIP)
			draw_rect(Rect2(rect.position, Vector2(rect.size.x,2)), Color("72b29c"))

func _grate(rect: Rect2) -> void:
	draw_rect(rect, Color("573d33"))
	var slots := roundi(rect.size.x/19.0)
	var step := rect.size.x/slots
	for i in slots:
		var pos := rect.position + Vector2(i*step+1.5,0)
		draw_rect(Rect2(pos,Vector2(step-3,6)), Color("eeac4e"))
		draw_rect(Rect2(pos,Vector2(step-3,2)), Color("ffdf85"))
