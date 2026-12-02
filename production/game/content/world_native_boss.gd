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
	return ""

func stage(owner_session: OrdinaryRoomSession, spec: Dictionary, id: String, gates: Array) -> void:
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
	var left := bounds.position.x
	var right := bounds.end.x
	if spec.id == "bellstrider":
		# The design rectangle ends on each gate axis. The closed panel's
		# inner face is the wheel's physical stopping surface.
		for gate: WorldElementGate in gates:
			var panel: Rect2 = gate.bounds
			if panel.position.x <= left and left < panel.end.x: left = panel.end.x
			if panel.position.x < right and right <= panel.end.x: right = panel.position.x
		encounter.arena.configure(left,right,encounter.definition.collision_size.x*.5)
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
