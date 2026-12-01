extends Node2D
## A sealed attempt borrows two assembled room gates. Its approach, warning
## and release are local; only the encounter's confirmed victory is persistent.

var trigger: Rect2
var entry_gate: WorldElementGate
var exit_gate: WorldElementGate
var started := false
var cleared := false
var landing := Vector2.INF
var warning_seconds: float
var remaining := 0.0
var warning_points := PackedVector2Array()

static func check(site: Dictionary, entities: Dictionary, used: Dictionary) -> String:
	var spec: Variant = site.get("arena")
	if not spec is Dictionary or not WorldRoomValidation.rectangle(spec.get("trigger")):
		return "encounter_arena_trigger_required"
	var seconds: Variant = spec.get("warning_seconds", 1.0)
	if not WorldRoomValidation.number(seconds) or seconds <= 0: return "encounter_arena_warning_invalid"
	for field: String in ["entry_gate", "exit_gate"]:
		var id: Variant = spec.get(field)
		if not id is String or used.has(id): return "encounter_arena_gate_invalid:" + str(id)
		var entity: Dictionary = entities.get(id, {})
		var props: Dictionary = entity.get("properties", {})
		if entity.get("definition_id") != "gate.masonry" or props.get("state_scope") != "attempt" or props.get("gate_mode", "signal") != "signal":
			return "encounter_arena_gate_invalid:" + id
		for other: Dictionary in entities.values():
			var properties: Dictionary = other.get("properties",{})
			if properties.get("result_target_id") == id: return "encounter_arena_gate_has_driver:" + id
			for link: Variant in properties.get("links",[]):
				if link is Dictionary and link.get("target") == id: return "encounter_arena_gate_has_driver:" + id
		used[id] = true
	return ""

func bind(spec: Dictionary, runtime: WorldElementRuntime, won: bool) -> void:
	trigger = FixedWorldProvider.rect(spec.trigger)
	warning_seconds = spec.get("warning_seconds", 1.0)
	entry_gate = runtime.nodes[spec.entry_gate]
	exit_gate = runtime.nodes[spec.exit_gate]
	# The encounter owns the two gates for this visit, including across
	# section retries. A generic attempt reset must not close a won arena.
	runtime.initial.erase(spec.entry_gate)
	runtime.initial.erase(spec.exit_gate)
	cleared = won
	update_gates()
	z_index = 8

func update_gates() -> void:
	var entry_open := not started or cleared
	if entry_gate.active != entry_open: entry_gate.set_open(entry_open)
	if exit_gate.active != cleared: exit_gate.set_open(cleared)

func entered(session: OrdinaryRoomSession) -> bool:
	if started: return true
	var shape := session.player.get_node("CollisionShape2D") as CollisionShape2D
	var footprint := (session.room.global_transform.affine_inverse() * shape.global_transform) * shape.shape.get_rect()
	if not session.player.is_on_floor() or not trigger.encloses(footprint): return false
	if not entry_gate.element_can_receive("set_active", false): return false
	if not session.recovery.safe(session.room,session.player,session.player.position): return false
	landing = session.player.position
	started = true
	update_gates()
	return true

func wave_ready(delta: float, wave: Array, placements: Dictionary) -> bool:
	if warning_points.is_empty():
		for id: String in wave:
			warning_points.append(FixedWorldProvider.point(placements[id].point))
		remaining = warning_seconds
		GameAudio.cue(self, &"bell")
	remaining = maxf(0, remaining - delta)
	queue_redraw()
	if remaining > 0: return false
	warning_points.clear()
	return true

func release() -> void:
	if cleared: return
	cleared = true
	update_gates()
	GameAudio.cue(self, &"door")

func _draw() -> void:
	# Inward-moving bell ripples call out the actual arrival position during
	# the warning. Two-tone marks remain legible over sky and dark ground.
	var radius := 15.0 + 15.0 * remaining / warning_seconds
	for at: Vector2 in warning_points:
		for side: float in [-1.0, 1.0]:
			var center := at + Vector2(side * radius, 0)
			var angle := PI if side < 0 else 0.0
			for distance: float in [6.0, 12.0]:
				draw_arc(center, distance, angle - .85, angle + .85, 7, Color("#563e36"), 4)
				draw_arc(center, distance, angle - .85, angle + .85, 7, Color("#ffdb83"), 2)
