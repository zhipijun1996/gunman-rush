extends Node2D
## A sealed attempt borrows two assembled room gates. Its approach, warning
## and release are local; only the encounter's confirmed victory is persistent.

var drop_warning := 0.0
var sealed := false
var failed := false
var screen_seal: StaticBody2D
var screen_area := Rect2()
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
	var drop_modes: Array[bool] = []
	var bounds: Array[Rect2] = []
	for field: String in ["entry_gate", "exit_gate"]:
		var id: Variant = spec.get(field)
		if not id is String or used.has(id): return "encounter_arena_gate_invalid:" + str(id)
		var entity: Dictionary = entities.get(id, {})
		var props: Dictionary = entity.get("properties", {})
		if entity.get("definition_id") != "gate.masonry" or props.get("state_scope") != "attempt" or props.get("gate_mode", "signal") not in ["signal","portcullis"]:
			return "encounter_arena_gate_invalid:" + id
		var drop: bool = props.get("gate_mode")=="portcullis"
		drop_modes.append(drop)
		if drop:
			if not WorldRoomValidation.rectangle(props.get("bounds")): return "encounter_arena_gate_bounds:"+id
			var box:=FixedWorldProvider.rect(props.bounds)
			if box.size.x<12 or box.size.x>64 or box.size.y<56: return "encounter_arena_gate_bounds:"+id
			bounds.append(box)
		for other: Dictionary in entities.values():
			var properties: Dictionary = other.get("properties",{})
			if properties.get("result_target_id") == id: return "encounter_arena_gate_has_driver:" + id
			for link: Variant in properties.get("links",[]):
				if link is Dictionary and link.get("target") == id: return "encounter_arena_gate_has_driver:" + id
		used[id] = true
	if drop_modes[0]!=drop_modes[1]: return "encounter_arena_gate_pair_mismatch"
	if drop_modes[0]:
		var zone:=FixedWorldProvider.rect(spec.trigger)
		bounds.sort_custom(func(a:Rect2,b:Rect2)->bool:return a.position.x<b.position.x)
		if zone.position.x<bounds[0].end.x+24 or zone.end.x>bounds[1].position.x-24:
			return "encounter_arena_trigger_at_gate"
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

# Four outside faces close on the camera perimeter. An open lower entrance
# (P22's d595) remains usable until both warning shutters have seated.
func bind_screen(area: Rect2) -> void:
	screen_area = area
	screen_seal = StaticBody2D.new()
	screen_seal.name = "BattlePerimeter"
	screen_seal.collision_layer = 0
	screen_seal.collision_mask = 0
	add_child(screen_seal)
	var depth := 32.0
	var faces: Array[Rect2] = [
		Rect2(area.position - Vector2(depth,0),Vector2(depth,area.size.y)),
		Rect2(Vector2(area.end.x,area.position.y),Vector2(depth,area.size.y)),
		Rect2(area.position - Vector2(0,depth),Vector2(area.size.x,depth)),
		Rect2(Vector2(area.position.x,area.end.y),Vector2(area.size.x,depth))]
	for face: Rect2 in faces:
		var collision := CollisionShape2D.new()
		var slab := RectangleShape2D.new()
		slab.size = face.size
		collision.shape = slab
		collision.position = face.get_center()
		screen_seal.add_child(collision)

func update_screen() -> void:
	if screen_seal == null: return
	screen_seal.collision_layer = 1 if sealed and not cleared else 0
	# Ground guides, lift wheels and sill trims project past the leaf. During
	# the battle the working gates sit just beyond the presented edges.
	entry_gate.visible = not started or cleared
	exit_gate.visible = not started or cleared

func update_gates() -> void:
	update_screen()
	var entry_open := not started or cleared
	if entry_gate.active != entry_open: entry_gate.set_open(entry_open)
	var exit_open:=entry_open if exit_gate.portcullis else cleared
	if exit_gate.active != exit_open: exit_gate.set_open(exit_open)

func entered(session: OrdinaryRoomSession) -> bool:
	if failed: return false
	if cleared: return true
	if started:
		if not entry_gate.portcullis or sealed: return true
		var motor:=session.player
		var shape:=motor.get_node("CollisionShape2D") as CollisionShape2D
		var player_box: Rect2=(session.room.global_transform.affine_inverse()*shape.global_transform)*shape.shape.get_rect()
		var west:=entry_gate.bounds if entry_gate.bounds.position.x<exit_gate.bounds.position.x else exit_gate.bounds
		var east:=exit_gate.bounds if entry_gate.bounds.position.x<exit_gate.bounds.position.x else entry_gate.bounds
		# A player who changes their mind during warning can still leave. Never
		# drop through a body or spawn the boss with the player outside.
		if player_box.position.x<west.end.x+2 or player_box.end.x>east.position.x-2 or (screen_area.has_area() and not screen_area.grow(1).encloses(player_box)):
			reset_drop()
			return false
		if drop_warning>0:
			drop_warning=maxf(0,drop_warning-get_physics_process_delta_time())
			if drop_warning==0: update_gates()
		if not entry_gate.portcullis.seated() or not exit_gate.portcullis.seated(): return false
		sealed=true
		update_screen()
		GameAudio.cue(self,&"boss_gate")
		session.camera.shake(2.5,.14)
		return true
	var shape := session.player.get_node("CollisionShape2D") as CollisionShape2D
	var footprint := (session.room.global_transform.affine_inverse() * shape.global_transform) * shape.shape.get_rect()
	if not session.player.is_on_floor() or not trigger.encloses(footprint): return false
	if not entry_gate.element_can_receive("set_active", false): return false
	if not session.recovery.safe(session.room,session.player,session.player.position): return false
	landing = session.player.position
	started = true
	update_screen()
	if entry_gate.portcullis:
		drop_warning = warning_seconds
		entry_gate.portcullis.arm()
		exit_gate.portcullis.arm()
		if not session.controller.died.is_connected(abandon): session.controller.died.connect(abandon)
		GameAudio.cue(self,&"bell")
		return false
	sealed = true
	if not session.controller.died.is_connected(abandon): session.controller.died.connect(abandon)
	update_gates()
	return true

func reset_drop() -> void:
	started=false
	sealed=false
	drop_warning=0.0
	update_screen()
	landing=Vector2.INF
	entry_gate.set_open(true)
	exit_gate.set_open(true)

func abandon() -> void:
	if cleared: return
	failed=true
	reset_drop()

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
