extends Node2D
## P10's brasswork. The stage owns the visit, the cue clocks and visibility.
const Escapement = preload("escapement.gd")
const Balance = preload("balance.gd")
const Fittings = preload("fittings.gd")

func attach(view: Node2D) -> void:
	z_index = -6
	for id: String in ["upper_hammer","lower_hammer"]:
		var swing := Escapement.new()
		swing.mill = view
		swing.gear = view.session.room.element_runtime.nodes[id].hazard
		swing.repeater = id == "lower_hammer"
		add_child(swing)
	var pair := Balance.new()
	pair.mill = view
	add_child(pair)
	var trim := Fittings.new()
	trim.name = "Fittings"
	trim.z_index = -1
	trim.mill = view
	for node in view.session.room.element_runtime.nodes.values():
		if node is GrappleAnchor: trim.anchors.append(node)
	add_child(trim)
