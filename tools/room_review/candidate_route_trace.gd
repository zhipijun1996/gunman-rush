extends Node
## Attach at the receiving spawn, before the first player physics tick.
## Only the source room supplies samples. The host confirms the receiving door.
const SAMPLE_INTERVAL := 6

var status := ""
var host: WorldGameHost
var source: OrdinaryRoomSession
var output_path := ""
var document_path := ""
var start_frame := 0
var last_positions: Array[Vector2] = []
var pending_exit := ""
var pending_destination := ""
var trace := {}
var approach := {}
var crossed_entrance := false

func begin(world: WorldGameHost, room: String, entry: String, document: String, output: String, expected_exit := "") -> Error:
	if not status.is_empty():
		return ERR_ALREADY_IN_USE
	return _start_capture(world, room, entry, document, output, expected_exit, "", [])

## Call in the adjoining room before normal movement crosses the entrance.
## The host records its receiving motion; no caller-supplied position is used.
func arm(world: WorldGameHost, room: String, entry: String, document: String, output: String, expected_exit := "") -> Error:
	if not status.is_empty() or world.crossing or not is_instance_valid(world.active):
		return ERR_ALREADY_IN_USE
	var from := world.active.room.room_id
	var route := world.catalog.physical_passage(from, entry)
	if not route.ok or route.destination != room or not world.active_doc.exits.has(entry):
		return ERR_INVALID_DATA
	if not FileAccess.file_exists(document) or WorldRoomDocument.read(document) != world.read_destination(room):
		return ERR_INVALID_DATA
	if not output.is_absolute_path() or output.get_extension() != "json" or FileAccess.file_exists(output):
		return ERR_INVALID_PARAMETER
	host = world
	source = host.active
	approach = {"from":from, "room":room, "entry":entry, "document":document,
		"output":output, "expected_exit":expected_exit}
	status = "armed"
	process_mode = Node.PROCESS_MODE_ALWAYS
	last_positions.assign([source.player.position])
	host.crossing_started.connect(_entering)
	host.crossing_finished.connect(_received)
	return OK

func _entering(from: String, entry: String, room: String) -> void:
	if status != "armed":
		return
	if host.active != source or from != approach.from or entry != approach.entry or room != approach.room:
		status = "interrupted"
		return
	crossed_entrance = departed_at_gate(host.active_doc.exits[entry])
	if not crossed_entrance:
		status = "interrupted"

func _received(room: String, entry: String, ok: bool) -> void:
	if status != "armed":
		return
	if not crossed_entrance or not ok or not host.last_error.is_empty() or room != approach.room or entry != approach.entry:
		status = "interrupted"
		return
	if host.active == source or host.entry_trace.is_empty() or not host.active.player.position.is_equal_approx(host.entry_trace.back()):
		status = "interrupted"
		return
	var landing := []
	for position: Vector2 in host.entry_trace:
		landing.append([snappedf(position.x, 0.01), snappedf(position.y, 0.01)])
	host.crossing_started.disconnect(_entering)
	host.crossing_finished.disconnect(_received)
	var error := _start_capture(host, room, entry, approach.document, approach.output, approach.expected_exit, approach.from, landing)
	if error != OK:
		status = "error"
		push_error("无法开始接应路线 " + error_string(error))

func _start_capture(world: WorldGameHost, room: String, entry: String, document: String, output: String, expected_exit: String, from: String, landing: Array) -> Error:
	if not output.is_absolute_path() or output.get_extension() != "json" or output == document:
		return ERR_INVALID_PARAMETER
	if FileAccess.file_exists(output):
		return ERR_ALREADY_EXISTS
	host = world
	source = host.active
	var exits: Dictionary = host.canonical_doc.get("exits", {})
	if source == null or source.room.room_id != room or source.state.value.entry != entry or not exits.has(entry):
		return ERR_INVALID_DATA
	if not expected_exit.is_empty() and not exits.has(expected_exit):
		return ERR_INVALID_PARAMETER
	# The landing controller settles on the collision surface with a subpixel margin.
	if landing.is_empty() and source.player.position.distance_to(FixedWorldProvider.point(exits[entry].spawn)) > 1.0:
		return ERR_INVALID_DATA
	if not FileAccess.file_exists(document) or WorldRoomDocument.read(document) != host.canonical_doc:
		return ERR_INVALID_DATA
	output_path = output
	document_path = document
	process_mode = Node.PROCESS_MODE_ALWAYS
	start_frame = Engine.get_physics_frames()
	status = "recording"
	trace = {"schema":1, "status":status, "room":room, "entry":entry, "expected_exit":expected_exit,
		"exit":"", "destination":"", "reason":"", "room_document_sha256":FileAccess.get_sha256(document),
		"physics_ticks_per_second":Engine.physics_ticks_per_second, "samples":[]}
	trace.start_mode = "spawn" if landing.is_empty() else "physical_arrival"
	if not landing.is_empty():
		trace.entry_from = from
		trace.entry_landing = landing
	var controller := source.controller
	trace.start_state = {"flags":source.state.value.flags.duplicate(),
		"hp":controller.actor_resources.health.current, "gun":controller.shoot_ability.enabled,
		"equipped":source.state.value.services.equipped.duplicate()}
	for ability: StringName in [&"wall_climb", &"double_jump", &"grapple"]:
		trace.start_state[ability] = controller.traversal.has_capability(ability)
	var bound := host.catalog.room_document(room)
	if bound.ok:
		trace.bound_room_document_sha256 = FileAccess.get_sha256(bound.path)
		trace.source = "bound" if ProjectSettings.globalize_path(bound.path).simplify_path() == ProjectSettings.globalize_path(document).simplify_path() else "candidate"
	else:
		trace.source = "candidate"
	last_positions.assign([source.player.position])
	sample()
	var error := save_trace()
	if error != OK:
		status = "error"
		return error
	host.crossing_started.connect(on_departure)
	host.crossing_finished.connect(on_arrival)
	source.controller.died.connect(interrupt.bind("death"))
	source.terrain_return_requested.connect(interrupt.bind("terrain_return"))
	source.respawn_requested.connect(interrupt.bind("respawn"))
	return OK

func _physics_process(_delta: float) -> void:
	if status == "armed" and crossed_entrance:
		return
	if status not in ["armed", "recording"] or not pending_exit.is_empty():
		return
	if host.active != source:
		if status == "armed":
			status = "interrupted"
		else:
			interrupt("room_replaced")
		return
	last_positions.append(source.player.position)
	if last_positions.size() > 2:
		last_positions.pop_front()
	if status == "recording" and (Engine.get_physics_frames() - start_frame) % SAMPLE_INTERVAL == 0:
		sample()

func sample() -> void:
	var pos := source.player.position
	var frame := Engine.get_physics_frames() - start_frame
	var samples: Array = trace.samples
	# begin() may run inside physics_frame before the controller moves on that tick.
	# Frame zero is the verified arrival. Keep it even when another sample is requested.
	if frame == 0 and not samples.is_empty():
		return
	var value := {"frame":frame, "x":snappedf(pos.x, 0.01), "y":snappedf(pos.y, 0.01),
		"health":source.controller.actor_resources.health.current}
	if not samples.is_empty() and samples.back().frame == frame:
		samples[-1] = value
	else:
		samples.append(value)

func on_departure(room: String, edge: String, destination: String) -> void:
	if status != "recording":
		return
	if host.active != source or not is_instance_valid(source):
		interrupt("room_replaced")
		return
	sample()
	var route := host.catalog.physical_passage(room, edge)
	if room != trace.room or not route.ok or route.destination != destination:
		interrupt("unrelated_transfer")
		return
	if trace.expected_exit != edge and (edge == trace.entry or not trace.expected_exit.is_empty()):
		interrupt("unexpected_exit")
		return
	var gate: Dictionary = host.active_doc.exits[edge]
	if not departed_at_gate(gate):
		interrupt("outside_exit")
		return
	pending_exit = edge
	pending_destination = destination

func departed_at_gate(gate: Dictionary) -> bool:
	var at := source.player.position
	if gate.has("interaction"):
		return at.distance_to(FixedWorldProvider.point(gate.interaction.at)) <= 44.0
	for previous in last_positions:
		if WorldPassage.crossed(gate, previous, at):
			return true
	return false

func on_arrival(room: String, edge: String, ok: bool) -> void:
	if status != "recording":
		return
	if not ok or not host.last_error.is_empty() or edge != pending_exit or room != pending_destination:
		interrupt("crossing_failed")
		return
	if host.active == source or host.active.room.room_id != room or host.active.state.value.entry != edge:
		interrupt("arrival_mismatch")
		return
	if FileAccess.get_sha256(document_path) != trace.room_document_sha256:
		interrupt("document_changed")
		return
	trace.exit = edge
	trace.destination = room
	finish("complete", "")

func interrupt(reason: String) -> void:
	if status == "recording":
		if pending_exit.is_empty() and is_instance_valid(source) and is_instance_valid(source.player):
			sample()
		finish("interrupted", reason)

func finish(result: String, reason: String) -> void:
	status = result
	trace.status = status
	trace.reason = reason
	if save_trace() != OK:
		status = "error"
		push_error("无法写入路线记录 " + output_path)

func save_trace() -> Error:
	var temp := output_path + "." + str(OS.get_process_id()) + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(trace) + "\n")
	file.flush()
	var error := file.get_error()
	file.close()
	if error == OK:
		error = DirAccess.rename_absolute(temp, output_path)
	if error != OK:
		DirAccess.remove_absolute(temp)
	return error

func _exit_tree() -> void:
	interrupt("session_closed")
