extends Node2D
## The cloth has no physics or discovery trigger. Open only on a committed
## passage event, including on a return from the south or a restored save.
var room: FixedWorldRoom
var shaft: Rect2
var opened := 0.0

func setup(lab: FixedWorldRoom, _player, _ctrl, data: Dictionary) -> void:
	room = lab
	shaft = FixedWorldProvider.rect(data.discover)
	# Hide the shaft in either view, with the embroidery one layer above us.
	# The courier must remain visible even if discovery cannot be saved.
	z_index = -2
	opened = 1.0 if room.get_meta("discovered", false) else 0.0

func _physics_process(delta: float) -> void:
	if opened >= 1.0 or not room.get_meta("discovered",false): return
	opened = move_toward(opened,1.0,delta*5.0)
	queue_redraw()

func _draw() -> void:
	# Paired scuffs bend inwards just below the last solid footfall.
	for i in 2:
		var a := Vector2(1164,740+i*6)
		draw_polyline(PackedVector2Array([a,a+Vector2(-33,4),a+Vector2(-56,21)]), Color("92a28f"), 2.0, true)
	for side in [-1,1]:
		var x := shaft.get_center().x
		var width := shaft.size.x*.5
		var outset := width*smoothstep(0.0,1.0,opened)
		draw_set_transform(Vector2(x+side*outset,shaft.position.y), 0.0, Vector2(side,1))
		var span := width-outset
		if span < 1: continue
		var hem := PackedVector2Array([Vector2(0,56),Vector2(.51*span,65),Vector2(span,17)])
		var cloth := hem.duplicate()
		cloth.append(Vector2(span,shaft.size.y))
		cloth.append(Vector2(0,shaft.size.y))
		draw_colored_polygon(cloth, Color("41616a"))
		draw_polyline(hem,Color("8d9f8f"),5.0,true)
		draw_line(hem[1],Vector2(.72*span,shaft.size.y),Color("36555f"),5.0,true)
		draw_line(hem[0],Vector2(0,shaft.size.y),Color("284856"),3.0,true)
