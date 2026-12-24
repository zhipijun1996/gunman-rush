extends Node
## The ordinary session owns each component and handles teardown on handoff.
## The carriers must be installed before either the formation or its scenery.

func attach(s: OrdinaryRoomSession) -> void:
	s.touch_controls.hide_heal_at_full = true
	_mount(s, &"Carrier7", preload("carrier.gd").new())
	_mount(s, &"Flock7", preload("flock.gd").new())
	_mount(s, &"Framing7", preload("framing.gd").new())
	_mount(s, &"Slate7", preload("ensemble.gd").new())

func _mount(s: OrdinaryRoomSession, label: StringName, component: Node) -> void:
	component.name = label
	s.add_child(component)
	component.attach(s)
