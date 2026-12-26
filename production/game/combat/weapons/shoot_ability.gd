class_name ShootAbility
extends Node

signal shot_fired(direction: Vector2, shot_id: int)
signal projectile_impacted(point: Vector2, direction: Vector2)
signal shot_rejected(reason: StringName)
signal deactivated
@export var enabled := true:
	set(value):
		enabled = value
		if not value:
			reset()
			deactivated.emit()
var controller: PlayerController
var resources: ActionResources
var recoil: RecoilAbility
var tuning: PlayerTuning
var cooldown_remaining := 0.0
var _shot_serial := 0
var _projectiles: Array[PlayerProjectile] = []
var weapon: WeaponDefinition = preload("res://resources/weapons/pulse_gun.tres")
var weapon_epoch := 0
var packet_id := 0
var packet_base_damage := 0.0
var last_muzzle := Vector2.ZERO
var rounds_remaining := 0
var packet_direction := Vector2.RIGHT
var _round_timer := 0.0
var _packet_session := 0
var _packet_grounded := false
var runtime: WeaponActionRuntime

func behavior() -> WeaponActionRuntime:
	if runtime == null:
		runtime=WeaponActionRuntime.new();runtime.ability=self;add_child(runtime)
	return runtime

signal packet_changed(state: StringName, packet: int)

func equip(definition: WeaponDefinition) -> bool:
	if definition == null or not definition.is_valid(): return false
	controller.router.clear("weapon_changed")
	cancel_packet(&"equipment")
	weapon_epoch+=1
	weapon = definition
	var visual := controller.motor.get_node_or_null("CourierVisual") as CourierVisual
	if visual:
		visual.weapon_tier = definition.tier
		visual.weapon_mode = definition.mode
	return true

func cancel_packet(reason: StringName) -> void:
	if runtime != null: runtime.cancel(reason)
	if rounds_remaining > 0: packet_changed.emit(reason,packet_id)
	rounds_remaining = 0
	_round_timer = 0

func advance(delta: float) -> void:
	behavior().advance(delta)
	if delta <= 0.0: return
	if rounds_remaining > 0:
		if not controller.active or controller.session_id != _packet_session or not controller.router.has_application_focus:
			cancel_packet(&"cancelled")
		else:
			_round_timer -= delta
			if _round_timer <= 1.0e-9:
				var aim := controller.router.aim_direction
				if not aim.is_zero_approx(): packet_direction = aim
				_emit_round(packet_direction,controller.motor.is_on_floor())
				rounds_remaining -= 1
				_round_timer += weapon.interval
				if rounds_remaining == 0: packet_changed.emit(&"complete",packet_id)
	cooldown_remaining = 0.0 if cooldown_remaining <= delta + 1.0e-9 else cooldown_remaining - delta

func try_fire(direction: Vector2, grounded: bool) -> bool:
	if weapon.mode >= WeaponDefinition.Mode.LASER: return behavior().begin(direction,grounded)
	if behavior().occupied():shot_rejected.emit(&"weapon_busy");return false
	if not enabled or not controller.active or not direction.is_finite() or direction.is_zero_approx():
		return false
	if cooldown_remaining > 0.0 or rounds_remaining > 0:
		shot_rejected.emit(&"cooldown")
		return false
	if controller.shot_energy!=null and not controller.shot_energy.can_fire():
		shot_rejected.emit(&"energy")
		return false
	if not resources.try_consume_shot(grounded):
		shot_rejected.emit(&"empty")
		return false
	packet_direction = controller.item_runtime.scene.direction(direction.normalized(),tuning.projectile_range * item_range_multiplier()) if controller.item_runtime != null else direction.normalized()
	packet_base_damage = tuning.projectile_damage
	packet_id = _shot_serial + 1
	_packet_session = controller.session_id
	_packet_grounded=grounded
	if controller.shot_energy != null:
		if not controller.shot_energy.consume(packet_id): return false
	cooldown_remaining = maxf(tuning.shot_cooldown * item_cooldown_multiplier(),weapon.interval * (weapon.rounds-1)+weapon.burst_duration)
	if item_runtime() != null: item_runtime().call("primary_packet_started", packet_id, packet_direction)
	rounds_remaining = weapon.rounds-1
	_round_timer = weapon.interval
	packet_changed.emit(&"started",packet_id)
	_emit_round(packet_direction,grounded)
	return true

func _emit_round(aim: Vector2, grounded: bool) -> void:
	var muzzle := controller.motor.global_position
	var visual := controller.motor.get_node_or_null("CourierVisual") as CourierVisual
	if visual: muzzle = visual.muzzle_position(aim)
	last_muzzle = muzzle
	_shot_serial += 1
	if weapon.rounds == 1:
		recoil.execute(aim,grounded)
	elif recoil.enabled:
		var motion := controller.motor.weapon_motion
		var distance := motion.base_distance(tuning,_packet_grounded)*motion.lv2_total_ratio/weapon.rounds
		if grounded and controller.item_runtime != null: distance *= controller.item_runtime.p("B07","ground_scale",1)
		controller.motor.start_weapon_burst(-aim,distance/weapon.burst_duration,weapon.burst_duration,grounded)
	var projectile := PlayerProjectile.new()
	projectile.impacted.connect(func(point: Vector2, hit_direction: Vector2) -> void: projectile_impacted.emit(point,hit_direction))
	if controller.item_runtime != null and recoil.enabled and (controller.motor.recoil_burst_remaining > 0 or tuning.recoil_mode != "shot_burst"):
		controller.item_runtime.recoil_started(packet_id)
	projectile.shot_id = _shot_serial
	projectile.energy_receipt_id = packet_id
	projectile.owner_id = controller.motor.get_instance_id()
	projectile.session_id = controller.session_id
	projectile.fired_airborne = not grounded
	projectile.weapon_epoch=weapon_epoch
	projectile.owner_controller = controller
	projectile.owner_body = controller.motor
	projectile.direction = aim
	projectile.speed = tuning.projectile_speed
	projectile.radius = tuning.projectile_radius
	projectile.damage = packet_base_damage * (0.5 if weapon.rounds == 3 else 1.0)
	projectile.base_lifetime = tuning.projectile_lifetime
	projectile.lifetime = tuning.projectile_lifetime * item_range_multiplier()
	projectile.max_distance=tuning.projectile_range*item_range_multiplier()
	projectile.base_distance=tuning.projectile_range
	projectile.direction = ShotAimAssist.resolve(controller,muzzle,aim,projectile.max_distance)
	if controller.item_runtime != null:
		projectile.rebounds = int(controller.item_runtime.p("83","bounces"))
		projectile.rebound_ratio = controller.item_runtime.p("83","retained",1)
	projectile.weapon_id = weapon.id
	projectile.weapon_tier = weapon.tier
	projectile.weapon_mode = weapon.mode
	projectile.shot_index = _shot_serial - packet_id + 1
	if item_runtime() != null:
		var pierce: Dictionary = item_runtime().call("extra_pierce")
		projectile.extra_enemy_pierces = int(pierce.get("count", 0))
		projectile.pierced_damage_ratio = float(pierce.get("damage_ratio", 1.0))
	controller.motor.get_parent().add_child(projectile)
	projectile.global_position = controller.motor.global_position
	get_projectiles()
	_projectiles.append(projectile)
	shot_fired.emit(aim,_shot_serial)
	if visual: projectile.launch_motion = muzzle-projectile.global_position
	ProjectileFlight.register_at(projectile,controller,"player")

func get_projectiles() -> Array[PlayerProjectile]:
	var current: Array[PlayerProjectile] = []
	for projectile: PlayerProjectile in _projectiles:
		if is_instance_valid(projectile) and not projectile.spent:
			current.append(projectile)
	_projectiles = current
	return current

func reset() -> void:
	cancel_packet(&"reset")
	cooldown_remaining = 0.0
	clear_projectiles()

func clear_projectiles() -> void:
	for projectile: PlayerProjectile in get_projectiles():
		projectile.dispose()
	_projectiles.clear()

func reserve_packet(direction: Vector2, grounded: bool, skill: bool = false) -> bool:
	if not enabled or not controller.active or cooldown_remaining>0 or rounds_remaining>0:return false
	if controller.shot_energy!=null and not controller.shot_energy.can_fire():shot_rejected.emit(&"energy");return false
	if not resources.try_consume_shot(grounded):shot_rejected.emit(&"empty");return false
	packet_base_damage=tuning.projectile_damage
	_shot_serial+=1;packet_id=_shot_serial;_packet_session=controller.session_id;packet_direction=direction
	if controller.shot_energy!=null and not controller.shot_energy.consume(packet_id):return false
	cooldown_remaining=tuning.shot_cooldown * item_cooldown_multiplier()
	if controller.item_runtime != null: controller.item_runtime.primary_packet_started(packet_id,direction)
	packet_changed.emit(&"started",packet_id)
	return true
func emit_special_projectile(aim: Vector2, skill: bool, art_kind: StringName, source: WeaponDefinition=null) -> void:
	var definition:=source if source!=null else weapon
	_shot_serial+=1
	var projectile := PlayerProjectile.new()
	projectile.impacted.connect(func(point: Vector2, unit: Vector2)->void:projectile_impacted.emit(point,unit))
	projectile.shot_id=_shot_serial;projectile.energy_receipt_id=packet_id;projectile.owner_id=controller.motor.get_instance_id();projectile.session_id=controller.session_id
	projectile.weapon_epoch=weapon_epoch
	projectile.owner_controller=controller;projectile.owner_body=controller.motor;projectile.fired_airborne=not controller.motor.is_on_floor()
	projectile.direction=aim;projectile.speed=definition.projectile_speed;projectile.damage=(definition.skill_damage if skill else definition.damage)*packet_base_damage;projectile.lifetime=definition.range_limit/definition.projectile_speed
	projectile.art_kind=art_kind;projectile.skill_attack=skill;projectile.radius=5 if art_kind==&"blade" else tuning.projectile_radius
	if skill and source == WeaponActionRuntime.PULSE and behavior().tide_wave_enabled:
		projectile.tide_wave = PlayerProjectile.TideWave.new()
		projectile.pierce_enemies = true
		projectile.max_distance = definition.range_limit
	if art_kind==&"ice":
		projectile.pierce_enemies=true;projectile.pierced_damage_ratio=1.0
		projectile.radius=definition.skill_projectile_radius;projectile.lifetime=definition.skill_projectile_range/definition.projectile_speed
		projectile.chill_seconds=definition.chill_seconds;projectile.chill_speed_scale=definition.chill_speed_scale
		projectile.set_meta(&"ice_projectile",true)
	projectile.weapon_id=definition.id;projectile.weapon_tier=definition.tier;projectile.weapon_mode=definition.mode
	projectile.shot_index=0 if skill else _shot_serial-packet_id+1
	if not skill and art_kind==&"bullet":
		if controller.item_runtime != null:
			projectile.rebounds = int(controller.item_runtime.p("83","bounces"))
			projectile.rebound_ratio = controller.item_runtime.p("83","retained",1)
		projectile.max_distance=minf(definition.range_limit,tuning.projectile_range)*item_range_multiplier()
		projectile.base_distance=minf(definition.range_limit,tuning.projectile_range)
		projectile.direction=ShotAimAssist.resolve(controller,controller.motor.global_position,aim,projectile.max_distance)
		projectile.base_lifetime = projectile.lifetime
		projectile.lifetime *= item_range_multiplier()
		if item_runtime() != null:
			var pierce: Dictionary = item_runtime().call("extra_pierce")
			projectile.extra_enemy_pierces=int(pierce.get("count",0));projectile.pierced_damage_ratio=float(pierce.get("damage_ratio",1.0))
	controller.motor.get_parent().add_child(projectile);var origin := controller.motor.global_position
	projectile.global_position=origin
	var visual := controller.motor.get_node("CourierVisual") as CourierVisual
	if art_kind==&"blade":
		visual.set_state(&"blade_throw");visual.elapsed=maxf(visual.elapsed,1.0/float(visual._action_catalog.states.blade_throw.fps))
	elif definition.mode==WeaponDefinition.Mode.MACHINE:visual.set_state(&"machine_recoil")
	projectile.launch_motion=visual.muzzle_position(aim)-origin
	_projectiles.append(projectile);last_muzzle=origin+projectile.launch_motion;shot_fired.emit(aim,_shot_serial)
	if art_kind==&"bullet": ProjectileFlight.register_at(projectile,controller,"player")

func item_runtime() -> RefCounted:
	return controller.get("item_runtime") as RefCounted if is_instance_valid(controller) else null

func item_cooldown_multiplier() -> float:
	return float(item_runtime().call("weapon_cooldown_multiplier")) if item_runtime() != null else 1.0

func item_range_multiplier() -> float:
	return float(item_runtime().call("projectile_range_multiplier")) if item_runtime() != null else 1.0

func item_hit_committed(event: Dictionary) -> void:
	# This callback belongs to the living ability, not the projectile that queues
	# itself for deletion after submitting to FrameDamagePolicy.
	if not is_instance_valid(controller) or not controller.active or controller.actor_resources.health.terminal or int(event.session) != controller.session_id: return
	var raw: Variant = event.get("receiver")
	var receiver: Damageable = raw as Damageable if is_instance_valid(raw) else null
	var target := int(event.get("target_id", 0))
	if receiver!=null and target!=0 and controller.active and not controller.actor_resources.health.terminal and float(event.get("chill_seconds",0))>0:
		receiver.damage_policy_owner().apply_chill(float(event.chill_seconds),float(event.chill_speed_scale))
	controller.on_weapon_damage(int(event.session),int(event.packet),int(event.shot),bool(event.airborne),target,bool(event.skill),receiver,int(event.weapon_epoch))
	if item_runtime() != null and target != 0 and receiver != null and controller.active and not controller.actor_resources.health.terminal and int(event.session) == controller.session_id: item_runtime().call("on_hit", event)
