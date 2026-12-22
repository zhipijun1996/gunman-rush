extends Node2D
## Simple alternate backdrop for inspecting the actual collision surfaces.
## Actor, pickup and attack cues remain in their live presentation slots.
var room: FixedWorldRoom
var contours: Array[PackedVector2Array]
var bounds: Rect2

func setup(data: Dictionary, _options: Dictionary) -> void:
	z_index = -100
	room = get_parent()
	bounds = FixedWorldProvider.rect(data.bounds)
	contours = preload("../terrain.gd").contours(data)

func _draw() -> void:
	draw_rect(bounds.grow(640),Color("91b9bd"))
	for shape in contours: draw_colored_polygon(shape,Color("203540"))
	for i in room.platforms.size():
		var rect := room.platforms[i]
		if i in room.one_way_indices:
			draw_rect(rect,Color("92482e"))
			draw_line(rect.position,rect.position+Vector2(rect.size.x,0),Color("ffe395"),2)
		else:
			draw_rect(rect,Color("203540"))
			draw_rect(rect,Color("548588"),false,1)
