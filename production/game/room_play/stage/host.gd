extends WorldGameHost
## One locked catalog and one world ledger for the playable rooms. A named
## slot opts into isolated native/Web persistence. Replays use RoomMemory.
const Geometry = preload("geometry.gd")
const Source = preload("source.gd")
const Visit = preload("session.gd")
const ENTRIES := {"P06":"d005","P07":"d006"}
signal boundary(edge: String)
var start_room := "P01"
var start_edge := ""
var slot := ""
var geometry := false
var plane: Geometry
var scripted := false
var events := []
var tick := -1
var wall_climb := false
var nocache := false

class Profile extends PlayableWorldSave:
	func configure_plains(id: String) -> void:
		configure_world("user://plains_m13_%s.json"%id,OS.has_feature("web"),id)
		key_prefix = "gunman_rush.plains.m13."
		save_kind = "plains_m13"

	func make_envelope(payload: Dictionary, revision: int) -> Dictionary:
		# Physics ages can round to integral values on disk. Sign the same
		# representation that the ordinary native/Web decoder will read.
		return super.make_envelope(JSON.parse_string(JSON.stringify(payload)),revision)

func has_room(id: String) -> bool:
	return (ENTRIES.has(id) or Source.EDGES.has(id)) and super.has_room(id)

func read_destination(id: String) -> Dictionary:
	if not has_room(id): return {"error":"outside_plains:"+id}
	if ENTRIES.has(id): return super.read_destination(id)
	return Source.read(id,catalog)

func _check_saved_rooms(progress: Dictionary) -> String:
	# Reject stale active and cached layouts before any P01 wake, discovery
	# or defeated enemy can write a newer revision over the old profile.
	var visits: Variant = progress.get("visited_states",{})
	if not visits is Dictionary or not has_room(progress.rest.room): return "invalid_world_payload"
	var current := read_destination(progress.room)
	if current.has("error"): return current.error
	if progress.content_version != WorldRoomDocument.save_identity(current,catalog.bundle_sha256):
		return "room_content_save_version_mismatch"
	if not progress.entry.is_empty() and not current.exits.has(progress.entry):
		return "room_entry_unknown"
	for id in visits:
		if not id is String or not visits[id] is Dictionary: return "invalid_world_payload"
		var visit: Dictionary = visits[id]
		if id == progress.room and visit == {"refresh_on_leave":true}: continue
		var doc := current if id == progress.room else read_destination(id)
		if doc.has("error"): return doc.error
		if visit.get("content_version") != WorldRoomDocument.save_identity(doc,catalog.bundle_sha256):
			return "room_content_save_version_mismatch"
		if not FixedWorldState.valid_enemy_snapshots(visit.get("enemies",{})) or not visit.get("mechanisms",{}) is Dictionary:
			return "invalid_world_payload"
	return ""

func startup_destination() -> Dictionary:
	if not slot.is_empty():
		if not slot.is_valid_identifier() or slot.length()>48: return {"ok":false,"error":"invalid_profile_id"}
		var profile := Profile.new()
		profile.configure_plains(slot)
		storage = profile
	if storage != null:
		var saved := storage.load_profile()
		if not saved.accepted: return {"ok":false,"error":saved.reason}
		if not saved.payload.is_empty():
			var error := _check_saved_rooms(saved.payload)
			if error: return {"ok":false,"error":error}
			start_edge = ""
			return {"ok":true,"room":saved.payload.room}
	var doc := read_destination(start_room)
	if doc.has("error"): return {"ok":false,"error":doc.error}
	if doc.has("play"): start_edge = Source.entry(doc,start_edge)
	elif start_edge.is_empty(): start_edge = ENTRIES[start_room]
	return {"ok":true,"room":start_room}

func make_session(doc: Dictionary) -> OrdinaryRoomSession:
	if not doc.has("play"): return super.make_session(doc)
	var visit := Visit.new()
	visit.options = {"world":true,"visible":true,"nocache":nocache,"W":wall_climb,
		"view":"geometry" if geometry else ""}
	return visit

func build_landing_collision(doc: Dictionary, probe: SubViewport) -> String:
	if not doc.has("play"): return super.build_landing_collision(doc,probe)
	probe.add_child(Source.terrain(doc))
	return ""

func enter_room(id: String, edge: String, prepared: Dictionary = {}, received := Vector2.INF, respawning := false) -> void:
	if not active: edge = start_edge
	super.enter_room(id,edge,prepared,received,respawning)
	if last_error: return
	plane = null
	if ENTRIES.has(id):
		plane = Geometry.new()
		plane.attach(active)
	select(geometry)
	if scripted:
		for adapter in ["KeyboardMouseAdapter","GamepadAdapter"]:
			active.player.get_node(adapter).process_mode = Node.PROCESS_MODE_DISABLED
		active.controller.jump_ability.jumped.connect(func(): events.append("jump"))
		active.controller.landed.connect(func(): events.append("land"))
		active.controller.shoot_ability.shot_fired.connect(func(_a,_b): events.append("shot"))
		active.controller.actor_resources.health.changed.connect(func(_a): events.append("hp"))

func select(value: bool) -> void:
	geometry = value
	if plane: plane.select(value)
	else: Visit.Views.select(active.room,value)

func map_crossing(source_gate: Dictionary, receiving: Dictionary, current: Vector2) -> Vector2:
	var mapped := super.map_crossing(source_gate,receiving,current)
	# Fast recoil may already overlap the underside of the receiving grate
	# at the first sampled position. Start the hop on the seam itself. Keep
	# every lateral pixel and the incoming speed for the ordinary solver.
	if active.room.room_id == "P05" and source_gate.direction[1] < 0:
		mapped.y = receiving.point[1]
	return mapped

func steer_descent() -> bool:
	# The grate overhangs the west end of the first one-way shelf. A fall
	# from its far edge would miss the shelf and land in the wind shaft.
	return active.room.room_id == "P05" and active.state.value.entry == "d005"

func transfer(edge: String, destination: String) -> void:
	if crossing or active.acquisition.active: return
	# A refused passage keeps the ordinary rollback and input lock.
	if not has_room(destination):
		# Keep the unfinished niche escapable. Use ordinary rollback onto
		# the surveyed shoulder instead of freezing at the bottom of the well.
		if edge == "d010":
			await super.transfer(edge,destination)
			if last_error == "passage_destination_missing":
				notice.text = "已到试玩边界。沿井内横档可原路返回。"
			return
		var state := active.state.value
		if catalog.passage_access(active.room.room_id,edge,state.flags,state.services.equipped).matches:
			boundary.emit(edge)
			return
	super.transfer(edge,destination)
