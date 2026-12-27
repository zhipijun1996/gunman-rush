extends Node
## Compact room rows select registered behavior and skin separately. Variant
## motors are built by EnemyFactory and bind their attack exactly once.
const Shell = preload("res://game/enemies/species/shell_beetle_definition.gd")
const Patrol = preload("patrol_dive.gd")
const Dive = preload("fixed_dive.gd")
const Sentry = preload("interruptible_sentry.gd")
const Bell = preload("bell.gd")
const Finch = preload("finch.gd")
const VARIANTS := {
	"interruptible":{"base":"sentry", "script":Sentry, "skins":["bell", "native"], "geometry":"patrol"},
	"fixed_dive":{"base":"diver", "script":Dive, "skins":["finch", "native"], "geometry":"target"}
}
var dives: Array[Dive] = []
var sentries: Array[Sentry] = []
var watch_dives := false

static func number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(value)

static func vector(value: Variant, count := 2) -> bool:
	return value is Array and value.size() == count and value.all(number)

static func tuning(row: Dictionary) -> Dictionary:
	var spec: Dictionary = VARIANTS[row.variant]
	var params: Dictionary = spec.script.DEFAULTS.duplicate()
	if row.variant == "fixed_dive" and row.params.target[0] > row.x: params.warning_frames = 39
	params.merge(row.params, true)
	return params

static func error(row: Dictionary, bounds: Rect2) -> String:
	for field in row:
		if field not in ["id","uid","x","y","variant","max_health","skin","params","escape_path"]:
			return "unknown enemy field " + str(field)
	if not number(row.get("x")) or not number(row.get("y")) or not bounds.has_point(Vector2(row.x,row.y)):
		return "invalid enemy position"
	if not number(row.get("max_health",1)) or row.get("max_health",1) <= 0: return "invalid health"
	if not row.get("id") is String: return "missing enemy ID"
	var base: String = row.id.trim_prefix("plains_")
	# The base family supports ordinary single-point placement. Bosses
	# and multi-anchor species need their own installation contracts.
	if EnemyBehaviorRegistry.validation_family(base) != &"base":
		return "unsupported enemy " + row.id
	if base == "shell_beetle":
		if row.has("max_health"): return "noncombatant health override"
		if row.has("escape_path") and not Shell.valid_escape_path(row.escape_path): return "invalid shell escape"
	elif row.has("escape_path"): return "unexpected escape path"
	if not row.has("variant"):
		if row.has("params") or row.get("skin","native") != "native": return "variant required"
		return ""
	if row.variant == "patrol_dive":
		if base != "diver" or row.get("skin","native") != "native": return "patrol requires native diver"
		if not row.get("params") is Dictionary: return "missing patrol parameters"
		var p: Dictionary = row.params
		var mobile := p.has("patrol_center")
		if mobile and (not vector(p.patrol_center) or not bounds.has_point(FixedWorldProvider.point(p.patrol_center))):
			return "invalid patrol center"
		if not number(p.get("direction")) or absf(p.direction) != 1 or p.size() != (5 if mobile else 2): return "invalid patrol parameters"
		for key in (["zone","corridor","proximity"] if mobile else ["zone"]):
			if not vector(p.get(key),4): return "missing sensor " + key
			var box := FixedWorldProvider.rect(p[key])
			if not box.has_area() or (key != "proximity" and not bounds.encloses(box)): return "invalid sensor " + key
		return ""
	if not VARIANTS.has(row.variant): return "unknown attack variant"
	var spec: Dictionary = VARIANTS[row.variant]
	if spec.base != base or row.get("skin","native") not in spec.skins: return "mismatched enemy, attack or skin"
	if not row.get("params") is Dictionary or not vector(row.params.get(spec.geometry)):
		return "missing geometry " + spec.geometry
	for key in row.params:
		if key == spec.geometry: continue
		if not spec.script.DEFAULTS.has(key): return "unknown parameter " + str(key)
		var value: Variant = row.params[key]
		if not number(value) or value <= 0: return "invalid parameter " + str(key)
		if key.ends_with("_frames") and value != floor(value): return "fractional duration"
	var params := tuning(row)
	if row.variant == "interruptible":
		if params.patrol[0] >= params.patrol[1] or params.patrol[0] > row.x or params.patrol[1] < row.x \
			or params.patrol[0] < bounds.position.x or params.patrol[1] > bounds.end.x:
			return "invalid patrol"
		if params.track > params.warning or params.warning < .3 or params.recovery < .3: return "invalid timing"
	else:
		if bounds.size.x < 800 or bounds.size.y < 450: return "invalid framing"
		if not bounds.has_point(FixedWorldProvider.point(params.target)) or absf(params.target[0]-row.x) <= 28:
			return "invalid target"
		if params.warning_frames < 18 or params.rest_frames < 18: return "invalid timing"
	return ""

func _remember(memory: Dictionary, key: String) -> bool:
	memory[key] = "done"
	return true

func _ordinary(session: OrdinaryRoomSession, row: Dictionary, base: StringName, saved: Dictionary) -> String:
	var placement := {"id":row.uid, "point":[row.x,row.y], "behavior":String(base)}
	if row.has("max_health"): placement.max_health = row.max_health
	if base == &"shell_beetle":
		var defaults: Dictionary = WorldElementCatalog.catalog().definitions["enemy.shell_beetle"].defaults
		placement.escape_path = row.get("escape_path", defaults.escape_path)
	var room := session.room
	var actor := room.spawn_enemy(placement, session.controller, session.policy, session.lifetime, saved, session.player.position)
	if not actor: return "failed to spawn " + row.uid
	if row.get("variant") == "patrol_dive":
		var patrol := Patrol.new()
		room.add_child(patrol)
		patrol.setup(session.player, actor, row.params, Vector2(row.x,row.y), saved)
	if base == &"shell_beetle":
		var memory: Dictionary = session.state.value.story_hosts
		var key := "creature:%s/%s" % [room.room_id,row.uid]
		var dead := "shell:" + key
		actor.attack_behavior.bind_memory(memory.has(key), _remember.bind(memory,key),
			memory.has(dead), _remember.bind(memory,dead))
	return ""

func install(session: OrdinaryRoomSession, rows: Array, bounds: Rect2, snapshots := {}) -> String:
	var room := session.room
	var selection: String = room.get_meta("filter", "")
	var matched := selection in ["", "none"]
	for row: Dictionary in rows:
		if row.get("variant") == "fixed_dive": watch_dives = true
		if selection != "" and row.uid != selection: continue
		matched = true
		var base: StringName = row.id.trim_prefix("plains_")
		var saved: Dictionary = snapshots.get(row.uid,{})
		if row.get("variant","") in ["","patrol_dive"]:
			var issue := _ordinary(session,row,base,saved)
			if issue: return issue
			continue
		var spec: Dictionary = VARIANTS[row.variant]
		var body := EnemyFactory.create_for_behavior(base)
		if not body: return "missing enemy resource"
		var actor := body.get_node("Actor") as EnemyActor
		body.position = Vector2(row.x, row.y)
		body.ground_recovery_enabled = not actor.definition.aerial
		var hp := actor.definition.health_definition
		hp.max_health = row.get("max_health",2)
		hp.initial_current = hp.max_health
		var attack = spec.script.new()
		attack.prepare(actor, tuning(row), bounds)
		if not actor.definition.is_valid():
			attack.free()
			body.free()
			return "invalid definition " + row.uid
		var skin: String = row.get("skin", "native")
		actor.set_meta("skin", skin)
		if skin != "native": body.hide()
		room.add_child(body)
		if not session.policy.bind_damageable(row.uid, actor.damageable, actor.health):
			attack.free()
			return "duplicate damage target " + row.uid
		actor.bind_encounter(session.controller, session.policy, session.lifetime, row.uid, [session.player.position], attack)
		attack.bind_hits()
		if not saved.is_empty():
			body.position = FixedWorldProvider.point(saved.position)
			if not actor.restore_instance_health(saved.health): return "invalid health " + row.uid
			if not actor.health.terminal:
				if not attack.restore_region_state(saved): return "invalid phase " + row.uid
			EnemyPresentationBinding.synchronize(actor)
		attack.bind_body()
		room.enemies[row.uid] = actor
		if attack is Dive:
			actor.set_meta("fixed_dive", true)
			dives.append(attack)
			actor.damageable.damaged.connect(_report_hits)
			if skin == "finch" and room.get_meta("capture", false):
				var art := Finch.new()
				room.add_child(art)
				art.setup(attack)
		else:
			sentries.append(attack)
			if skin == "bell" and room.get_meta("capture", false):
				var art := Bell.new()
				room.add_child(art)
				art.setup(attack, room)
		if skin != "native":
			var remains := EnemyPresentationBinding.remains(body.get_node("Presentation"))
			if remains: remains.visibility_layer = 0
	if not matched: return "unknown enemy filter"
	room.add_child(self)
	return ""

func _report_hits(_context: Dictionary) -> void:
	_report_dives()

func _report_dives() -> void:
	var rows := []
	for attack in dives: rows.append(attack.report())
	get_parent().set_meta("extra_trace", rows)

func _physics_process(_delta: float) -> void:
	if watch_dives: _report_dives()
	if sentries.size() == 1 and not watch_dives:
		get_parent().set_meta("extra_trace", sentries[0].report())
