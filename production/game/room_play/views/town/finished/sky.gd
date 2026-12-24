extends "paint.gd"
## The sun comes into view between the two crowns as the basket rises.
const MEADOWS = preload("res://rooms/plains/dawn/meadows.png")
const MILL = preload("res://rooms/plains/dawn/props/mill.png")
var age := 0.0
var view := Rect2(0, 0, 2850, 1750)

func _ready() -> void:
	process_priority = 300

func _process(delta: float) -> void:
	age += delta
	if is_visible_in_tree(): queue_redraw()

func _draw() -> void:
	view = get_canvas_transform().affine_inverse()*get_viewport_rect()
	var movement := view.get_center()-Vector2(1000, 230) if view.size.x < 2400 else Vector2.ZERO
	var sun := Vector2(1196, 206) + movement*Vector2(.62, .36)
	draw_set_transform(sun)
	var sx := [0, 870, 1260, 1672]
	var dx := [-1480, -362, 358, 1800]
	for i in 3:
		draw_texture_rect_region(MEADOWS, Rect2(dx[i], -476, dx[i+1]-dx[i], 958), Rect2(sx[i], 0, sx[i+1]-sx[i], 522))
	box(-1480, 482, 3280, 1640, "9e8894")
	ring(Vector2.ZERO, 98, "fff5ce5a", .85)
	glow(Vector2.ZERO, 219, "fff19e", .32)
	reset()
	for mill in [[32, 648, .16], [523, 655, .105], [1566, 656, .23], [1782, 630, .114], [2460, 673, .141]]:
		var origin := Vector2(mill[0], mill[1])+movement*Vector2(.24, .11)
		if not view.grow(180).has_point(origin): continue
		var size: float = mill[2]
		var shade := Color("fff3e066")
		origin.y -= 585*size
		draw_set_transform(origin, 0, Vector2.ONE*size)
		draw_texture_rect_region(MILL, Rect2(-207,-250,352,939), Rect2(96,26,352,939), shade)
		draw_set_transform(origin, mill[0]-age*.22, Vector2.ONE*size*.89)
		draw_texture_rect_region(MILL, Rect2(-488,-488,976,976), Rect2(504,10,976,976), shade)
		reset()
	wash(-300, 544, 3650, 245, "ffe3bb00", "f7ceaf")
