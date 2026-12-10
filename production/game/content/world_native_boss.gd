class_name WorldNativeBoss
extends Node2D
## Mounts the authored boss inside a single ordinary-room encounter attempt.
## The locked encounter owns its payout; this node only owns combat.
const SCENES := {
	"bellstrider": "res://scenes/bosses/bellstrider.tscn",
	"windkeeper": "res://scenes/bosses/windkeeper_pressure.tscn"
}
var encounter: BossEncounter
var session: OrdinaryRoomSession
var bounds: Rect2
var contact: DemoContactEmitter
var engaged := false

static func check_site(site: Dictionary, row: Dictionary, doc: Dictionary) -> String:
	var spec: Variant = site.boss
	if not spec is Dictionary or not SCENES.has(spec.get("id","")) or not WorldRoomValidation.rectangle(spec.get("bounds")) or not WorldRoomValidation.vector(spec.get("at")):
		return "invalid_native_boss"
	var factory: String = row.get("appearance_contract",{}).get("main_game_binding",{}).get("factory_key","")
	if factory != ("windkeeper_storm" if spec.id=="windkeeper" else str(spec.id)):
		return "native_boss_contract_mismatch"
	var area := FixedWorldProvider.rect(spec.bounds)
	if not FixedWorldProvider.rect(doc.bounds).encloses(area) or not area.has_point(FixedWorldProvider.point(spec.at)):
		return "native_boss_outside_room"
	if not site.has("arena") or site.has("waves") or site.has("victory_only"): return "native_boss_requires_exclusive_arena"
	var camera: Dictionary = doc.get("camera",{})
	var zoom_value := float(camera.get("zoom",0.0))
	var viewport_size := Vector2(ProjectSettings.get_setting("display/window/size/viewport_width"),ProjectSettings.get_setting("display/window/size/viewport_height"))
	if zoom_value <= 0 or not area.size.is_equal_approx(viewport_size/zoom_value):
		return "native_boss_one_screen_required"
	if site.arena.get("whole_room") != true or not FixedWorldProvider.rect(doc.bounds).is_equal_approx(area):
		return "native_boss_whole_room_mismatch"
	var frames := 0
	for zone: Dictionary in camera.get("zones",[]):
		if not FixedWorldProvider.rect(zone.display).is_equal_approx(area) or not is_equal_approx(float(zone.get("zoom",zoom_value)),zoom_value):
			return "native_boss_frame_mismatch"
		if zone.get("encounter") == row.id: frames += 1
	if frames != 1: return "native_boss_frame_required"
	var gates: Array[Rect2] = []
	for side: String in ["entry_gate","exit_gate"]:
		var gate: Dictionary = doc.entities[site.arena[side]].properties
		gates.append(FixedWorldProvider.rect(gate.bounds))
	gates.sort_custom(func(a: Rect2,b: Rect2)->bool: return a.position.x < b.position.x)
	if not is_equal_approx(gates[0].end.x,area.position.x) or not is_equal_approx(gates[1].position.x,area.end.x) or not is_equal_approx(gates[0].end.y,area.end.y) or not is_equal_approx(gates[1].end.y,area.end.y):
		return "native_boss_gates_off_rim"
	return ""

func stage(owner_session: OrdinaryRoomSession, spec: Dictionary, id: String) -> void:
	session = owner_session
	bounds = FixedWorldProvider.rect(spec.bounds)
	var body: BossMotor = (load(SCENES[spec.id]) as PackedScene).instantiate()
	body.position = FixedWorldProvider.point(spec.at)
	add_child(body)
	encounter = body.get_node("Encounter")
	session.policy.bind_damageable(StringName(id),encounter.damageable,encounter.health)
	var submit := encounter.damageable.damage_sink
	encounter.damageable.damage_sink = func(context: Dictionary) -> bool:
		return engaged and session.lifetime.active and bounds.has_point(session.player.position) and bounds.has_point(context.get("fired_from",session.player.position)) and submit.call(context)
	encounter.configure_arena(bounds.position.x,bounds.end.x,session.player)
	if spec.id == "bellstrider":
		# The revealed bell and the wheel reach beyond the motor's rectangle
		# when the chassis pitches forward to brake at either limit.
		var rig_half_width := encounter.definition.collision_size.x*.5 + 16.0
		encounter.arena.configure(bounds.position.x,bounds.end.x,rig_half_width)
	if encounter.has_method("bind_world_stage"): encounter.call("bind_world_stage",session,bounds)
	encounter.projectile_created.connect(_bind_projectile)
	contact = DemoContactEmitter.attach(body,session.policy,session.controller,StringName(id+"_body"),DamageRequest.Kind.MONSTER,encounter.definition.contact_size*.5)
	contact.contact_rect_provider = Callable(encounter,"body_contact_rect")
	if encounter.has_method("body_contact_sweep"): contact.contact_test_provider = Callable(encounter,"body_contact_sweep")
	contact.enabled = false

func engage() -> void:
	if not engaged: engaged = encounter.activate()

func _bind_projectile(projectile: BossProjectile) -> void:
	var ticket := session.lifetime.token()
	projectile.hit.connect(func(target: Node,event: StringName,amount: float) -> void:
		if target != session.player or not session.lifetime.accepts(ticket): return
		var request := DamageRequest.new()
		request.token = ticket
		request.actor_epoch = ticket.actor_epoch
		request.health_epoch = session.controller.actor_resources.health.epoch
		request.target_id = &"player"
		request.source_id = encounter.definition.stable_id
		request.event_id = event
		request.amount = amount
		request.kind = DamageRequest.Kind.MONSTER
		session.policy.submit(request))

func _physics_process(_delta: float) -> void:
	if not session.lifetime.active or session.controller.actor_resources.health.terminal:
		if engaged: encounter.cancel()
		contact.enabled = false
		set_physics_process(false)
		return
	contact.enabled = encounter.body_contact_enabled()

func defeated() -> bool:
	return encounter.health.terminal and (not encounter.has_method("reward_impact_ready") or bool(encounter.call("reward_impact_ready")))
