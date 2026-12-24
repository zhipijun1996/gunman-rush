extends RefCounted
## Attempt-local library for the playable room host. Validate all placements
## before building a single actor, collision or damage binding.
const Latch = preload("latch_step.gd")
const Devices = preload("devices.gd")
const Encounters = preload("encounters.gd")
const Pickup = preload("sidearm_pickup.gd")
const ForestGate = preload("forest_shortcut.gd")
const Straw = preload("straw_screen.gd")
var session: OrdinaryRoomSession
var data: Dictionary
var notify: Callable
var west: ForestGate
var opening: Pickup
var shutter: BreakableTerrain
var latch: Latch
var devices := {}
var document := {}

static func validate(source: Dictionary, resolved := {}, region := "windchime_plains") -> String:
	if not source.get("id") is String or source.id.is_empty(): return "missing room ID"
	if not Encounters.vector(source.get("bounds"), 4): return "invalid room bounds"
	var bounds := FixedWorldProvider.rect(source.bounds)
	if not bounds.has_area(): return "invalid room bounds"
	if source.has("shortcut") and source.shortcut != "d223": return "unsupported shortcut"
	if source.has("gun") and (not Encounters.vector(source.gun) or not bounds.has_point(FixedWorldProvider.point(source.gun))):
		return "invalid pickup"
	var ids := {"player":true, "none":true}
	for group in ["enemies","devices"]:
		if not source.get(group,[]) is Array: return "invalid " + group
		for row in source.get(group,[]):
			if not row is Dictionary or not row.get("uid") is String or row.uid.strip_edges().is_empty() or ids.has(row.uid):
				return "invalid or duplicate instance ID"
			ids[row.uid] = true
			var problem := Encounters.error(row, bounds) if group == "enemies" else _device_error(row, bounds, source)
			if problem: return row.uid + ": " + problem
	var doc := Devices.document(source,region)
	if doc.has("error"): return doc.error
	if source.has("latch"):
		var problem := Latch.error(source.latch,doc.get("entities",{}),bounds)
		if problem: return problem
	resolved.merge(doc)
	return ""

static func _device_error(row: Dictionary, bounds: Rect2, source: Dictionary) -> String:
	if not row.get("id") is String: return "missing device ID"
	if row.id != "shot_shutter": return ""
	for key in row:
		if key not in ["uid","id","bounds","skin","closed_on"]: return "unknown property " + str(key)
	if row.get("skin","native") not in ["native","straw"]:
		return "unsupported mechanism or skin"
	if not Encounters.vector(row.get("bounds"), 4): return "invalid shutter"
	var box := FixedWorldProvider.rect(row.bounds)
	if not box.has_area() or not bounds.encloses(box): return "invalid shutter geometry"
	if row.get("skin") == "straw" and (box.size != Vector2(20,160) or not source.has("gun")):
		return "straw lesson needs a pickup and a 20x160 shutter"
	if not row.get("closed_on") is Array: return "missing entry policy"
	for entry in row.closed_on:
		if not source.get("entrance",{}).has(entry): return "unknown entry"
	return ""

func before_terrain(owner_session: OrdinaryRoomSession, source: Dictionary, callback: Callable, progress: String) -> String:
	var problem := validate(source,document,owner_session.room.region_id)
	if problem: return problem
	session = owner_session
	data = source
	notify = callback
	if data.has("shortcut"):
		var entry: String = session.room.get_meta("entry")
		var catalog := WorldContentCatalog.new()
		if entry == "left" or (progress and FileAccess.file_exists(progress)):
			if not catalog.load_locked().ok: return "cannot verify shortcut"
		west = ForestGate.new()
		session.room.add_child(west)
		west.setup(session.room, session, catalog, entry, progress)
		west.notice.connect(notify)
	return ""

func bind_player() -> String:
	if data.has("gun"):
		opening = Pickup.new()
		session.room.add_child(opening)
		opening.setup(session, FixedWorldProvider.point(data.gun), session.room.get_meta("entry") == "wake")
	if west: west.bind_actor()
	return ""

func install(saved := {}, activate := Callable()) -> String:
	var room := session.room
	var encounters := Encounters.new()
	var problem := encounters.install(session, data.get("enemies",[]), FixedWorldProvider.rect(data.bounds),saved)
	if problem:
		encounters.free()
		return problem
	problem = Devices.install(session,document,devices)
	if problem: return problem
	for row: Dictionary in data.get("devices",[]):
		if row.id != "shot_shutter": continue
		var device: BreakableTerrain = devices[row.uid]
		shutter = device
		if room.get_meta("entry") not in row.closed_on: device.element_restore({"hp":[0]})
		if row.get("skin") == "straw":
			device.hide()
			var art := Straw.new()
			room.add_child(art)
			art.setup(room, session.controller, device, FixedWorldProvider.point(data.gun))
	# The latch adds its occupied edge to the attempt's atomic proposal.
	# All other live world devices use the ordinary activation owner.
	var submit := _submit if data.has("latch") or not activate.is_valid() else activate
	room.install_mechanisms(session.controller, session.lifetime, session.state.value.get("mechanisms",{}), submit)
	if data.has("latch"):
		latch = Latch.new()
		room.add_child(latch)
		latch.setup(data.latch,devices)
	return ""

func _submit(uid: String) -> bool:
	if not session.lifetime.active: return false
	var runtime := session.room.element_runtime
	var changes := runtime.proposal(uid)
	if changes.is_empty(): return false
	if latch and not latch.propose(runtime,uid,changes): return false
	for key in changes:
		if runtime.nodes[key].state_scope != "attempt": return false
	runtime.accept(uid, changes)
	return true

func drive(tick: int) -> bool:
	if opening and opening.waking:
		if not opening.finish_wake(tick): return false
		notify.call("awake")
	return true

func take() -> bool:
	return opening != null and opening.take()

func observe() -> Dictionary:
	var readings := Devices.observe(session.room, devices)
	var result := {"devices":readings} if not readings.is_empty() else {}
	if latch:
		readings[latch.lid.element_id].merge({"travel":latch.travel,"step_solid":latch.step.collision_layer == 1})
	if not opening: return result
	var room := session.room
	result.merge({"gun":session.controller.shoot_ability.enabled, "can_take":opening.can_take(),
		"left_open":room.get_meta("left_open", false), "lift":west.lift if west else 0,
		"locked":west != null and west.wall.collision_layer == 1, "screen":shutter != null and shutter.hp[0] == 0,
		"hint":room.get_meta("hint",0), "waking":opening.waking})
	return result
