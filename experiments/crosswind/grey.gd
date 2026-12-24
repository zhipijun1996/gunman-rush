extends Node2D
## Static geometry. The mechanics node owns all state-dependent drawings.
var room

func setup(host: Node2D) -> void:
	room = host
	queue_redraw()

func advance(_delta: float) -> void:
	pass

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,room.size_world),Color("1a2531"))
	for border in room.borders:
		draw_rect(border.grow(2),Color("98abb5"))
	for door in room.layout.exits:
		var x: float = 0.0 if door[0] == "left" else room.size_world.x - 6.0
		draw_rect(Rect2(x,door[1],6,door[2]-door[1]),Color("518f9b"))
	for box in room.layout.solid:
		var slab := Rect2(box[0],box[1],box[2],box[3])
		draw_rect(slab,Color("82959f"))
		draw_rect(Rect2(slab.position,Vector2(slab.size.x, minf(4,slab.size.y))),Color("bccdd1"))
	for box in room.layout.oneway:
		draw_rect(Rect2(box[0],box[1],box[2],box[3]),Color("305862"))
		draw_dashed_line(Vector2(box[0],box[1]+2),Vector2(box[0]+box[2],box[1]+2),Color("63d6d3"),4,12)
