extends OrdinaryRoomSession
## One live ordinary visit. Both the landing probe and the visit build the
## authored shell verbatim, without another generated boundary or decoration.
const Source = preload("source.gd")
const Parts = preload("../world_parts.gd")
const Views = preload("../views/setup.gd")
var options: Dictionary
var parts: Parts

func _instantiate_room(document: Dictionary) -> Dictionary:
	return {"room":Source.terrain(document)}

func _fresh_state(document: Dictionary, entry: String) -> Dictionary:
	var fresh := super._fresh_state(document,entry)
	if not entry.is_empty():
		fresh.rest.point = document.exits[entry].spawn.duplicate()
		if room.room_id == "P01":
			fresh.flags = ["p01_awake","gun"]
	if room.room_id == "P12":
		# A standalone visit assumes the conversation that opened d016.
		fresh.flags.append("town_arrival")
		if options.get("D",false): fresh.flags.append("D")
	if options.get("W",false): fresh.flags.append("W")
	return fresh

func _install_mechanisms() -> void:
	var data: Dictionary = active_document.play
	var edge: String = state.value.entry
	var entry: String = Source.EDGES[data.id].get(edge,data.entrance.keys()[0])
	room.set_meta("entry",entry)
	room.set_meta("tick",-1)
	room.set_meta("capture",true)
	Views.install_scenery(room,data,options)
	parts = Parts.new()
	parts.install(self,data,entry)

func _install_environment() -> void:
	# Devices.install owns the live fixtures, including updraft observers.
	pass

func _install_dressing(document: Dictionary, _catalog: WorldContentCatalog) -> void:
	if document.sites.has(Parts.CROWN):
		super(document,_catalog)
		# The crown sits against the roof. Place its ordinary interaction
		# label under the tray, keeping the device-specific binding intact.
		var below := Node2D.new()
		below.position.y = 112
		content_sites.add_child(below)
		content_sites.hint.reparent(below,false)
	parts.bind_rewards()
	Views.install_details(self,document.play,options)
	if document.room_id == "P12": preload("p12_camera.gd").install(self)

func enemy_snapshot() -> Dictionary:
	return Parts.snapshot(self)

func capture_live(candidate: Dictionary) -> void:
	super.capture_live(candidate)
	if pending_defeats.is_empty(): candidate.enemies = enemy_snapshot()
