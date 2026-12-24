extends Node2D
## Only the host advances gameplay. These views consume the completed physics tick.
var room
var layers: Array[Node2D] = []

func setup(host: Node2D) -> void:
	room = host
	for item in [["skyline",-8],["masonry",0],["carapace",9],["eddies",18]]:
		var asset: String = "res://crosswind/%s.gd" % item[0]
		var script = load(asset)
		if not script or not script.can_instantiate():
			push_error("Missing art module " + asset)
			get_tree().quit(2)
			return
		var layer: Node2D = script.new()
		layer.z_index = item[1]
		add_child(layer)
		layer.setup(host)
		layers.append(layer)

func advance(delta: float) -> void:
	for layer in layers:
		layer.advance(delta)
