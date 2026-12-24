extends "res://rooms/plains/p06/visual/paint.gd"
## Reuse the Dawn atlas, colour washes and radial falloff shared by the plains.
static var morning: Texture2D

func _init() -> void:
	if not morning:
		var light := preload("res://rooms/plains/p06/visual/light.gd").new()
		morning = light._map(1)
		light.free()
	halo = morning

func wash(x: float, y: float, w: float, h: float, top, bottom):
	draw_polygon([Vector2(x, y), Vector2(x+w, y), Vector2(x+w, y+h), Vector2(x, y+h)],
		[co(top), co(top), co(bottom), co(bottom)])

func path(coords: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(0, coords.size(), 2): points.append(Vector2(coords[i], coords[i+1]))
	return points

func curve(coords: Array, color, width := 1.0) -> void:
	line(path(coords), color, width)

func pane(coords: Array, color) -> void:
	p(path(coords), color)

func random(a: float, b: float) -> float:
	return rng.randf_range(a, b)
