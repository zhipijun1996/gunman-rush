extends "res://rooms/plains/p06/visual/paint.gd"
## The carved reed is part of the rim. Its light follows the real waymarker.
var source: RoomWaymarker
var lit := false

func sample() -> void:
	if not is_instance_valid(source): return
	position = source.position
	if lit == source.selected: return
	lit = source.selected
	queue_redraw()

func _draw() -> void:
	var body := PackedVector2Array([
		Vector2(-17,0),Vector2(-13,-6),Vector2(-8,-7),Vector2(-5,-17),
		Vector2(5,-16),Vector2(9,-11),Vector2(10,-5),Vector2(15,-4),Vector2(18,0)])
	p(body,"203345")
	line(body,"1a2b39",1.4)
	p([body[1],body[2],body[3],body[4],Vector2(-4,-13),Vector2(-7,-1),body[0]],"58706b")
	p([Vector2(-4,-13),body[4],Vector2(7,-6),Vector2(6,0),Vector2(-7,0)],"355661")
	beam(body[3],body[4],1.08,"d3b57d")
	beam(body[2],body[3],1.38,"9a997a")
	beam(body[6],body[7],1.56,"687675")
	beam(body[2],body[0],1.03,"cfb782")
	box(-13,-2,26,2,"1c3447")
	var lamp := Color("ffe1a1") if lit else Color("739286")
	if lit: glow(Vector2(0,-8),27,"ffaf6e",.43)
	for tip in [Vector2(-3.4,-10),Vector2(.5,-13),Vector2(4.3,-11)]:
		var root := Vector2(0,-4)
		slash(root,tip,1.64,"1f3442",.65)
		slash(root,tip,1.08,lamp,.64)
	if lit:
		l(Vector2(-10,-2),Vector2(10,-2),lamp,1.4)
