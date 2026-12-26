extends Node2D
## P10's brasswork. The stage owns the visit, the cue clocks and visibility.
const Escapement = preload("escapement.gd")
const Balance = preload("balance.gd")
const Fittings = preload("fittings.gd")

func attach(view: Node2D) -> void:
	z_index = -6
	var actors: Dictionary = view.session.room.element_runtime.nodes
	# Keep the paint order. Each canvas now has its own native bounds, so
	# even a paused lift can scroll on screen without a script-driven redraw.
	for id: String in ["upper_hammer","lower_hammer"]:
		for part: int in Escapement.Part.values():
			if part == Escapement.Part.DIAL_PLATE and id == "upper_hammer": continue
			var swing := Escapement.new()
			swing.gear = actors[id].hazard
			swing.repeater = id == "lower_hammer"
			swing.part = part as Escapement.Part
			add_child(swing)
	for part: int in Balance.Part.values():
		var layer := Balance.new()
		layer.mill = view
		layer.part = part as Balance.Part
		add_child(layer)
	var trim := Fittings.new()
	trim.name = "Fittings"
	trim.z_index = -1
	trim.mill = view
	for node in actors.values():
		if node is GrappleAnchor: trim.add_grip(node)
	add_child(trim)
