extends "world_view.gd"
## Both drawings observe one wheel and one delivery. The study keeps the
## visit's sound and impact timestamps even while the mill is in Dawn.
const Spindle := preload("spindle_dawn/room.gd")
var spindle: Spindle

func attach(s: OrdinaryRoomSession, original: Node2D, options: Dictionary) -> void:
	super.attach(s,original,options)
	spindle = Spindle.new()
	spindle.name = "SpindleDawn"
	s.room.add_child(spindle)
	spindle.bind_approach(s,study)

func select(geometry: bool) -> void:
	super.select(geometry)
	spindle.visible = not geometry
	# F6 also works on a frozen frame, before another process callback.
	if geometry:
		study.queue_redraw()
	else:
		finished._update_layers(finished.get_global_transform_with_canvas().affine_inverse()*finished.get_viewport_rect())
