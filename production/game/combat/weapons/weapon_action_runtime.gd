class_name WeaponActionRuntime
extends Node2D
## Stateful behaviors for the single equipped weapon. Visual methods only read accepted state.
const PULSE: WeaponDefinition=preload("res://resources/weapons/pulse_gun.tres")
const ICE: WeaponDefinition=preload("res://resources/weapons/pulse_ice.tres")
var intro_pulse_owned:=false
## Opt-in per controller, independent of the earned skill and save data.
var tide_wave_enabled := false
var shared_skill_owned:=false
var _beam_ticks:=0
signal blast_fired(point: Vector2)
signal phase_changed(phase: StringName)
signal entity_transition(entity: WeaponEntity, action: StringName)
const BASE_BEAM_WIDTH := 2.0
var ability: ShootAbility
var phase: StringName = &"idle"
var age := 0.0
var direction := Vector2.RIGHT
var entities: Array[WeaponEntity] = []
var _session := 0
var _packet := 0
var _skill := false
var _packet_damage := 0.0
var _base_bomb_packet := -1
var _base_bomb_session := -1
var _base_bomb_airborne := false
var _timer := 0.0
var _rounds := 0
var _entity_serial := 0
var _beam_point := Vector2.ZERO
var _beam_start := Vector2.ZERO
var _center := Vector2.ZERO
var _fx: Array[Dictionary] = []
var _art: Dictionary = {}
var _beam_require_release := false
## Optional per-owner presentation leaves. Old consumers retain original cues/draw.
var presentation: CanvasItem
var audio_override: Callable
var _fire_grounded := false
var _beam_elapsed := 0.0
var skill_cooldown := 0.0
var pose_remaining := 0.0
var pose: StringName = &"idle"
func _ready() -> void:
	actor().motor.weapon_blinked.connect(_blink_fx)
func steering_focus() -> bool:
	var items := current_entities()
	return not actor().motor.is_on_floor() and not actor().traversal.busy() and not items.is_empty() and items[0].kind==&"boomerang" and items[0].phase in [&"outbound",&"auto_return"]
func fx_duration(fx: Dictionary) -> float:
	return .55 if fx.kind=="blast" else .22 if fx.kind=="blink" else .3
func return_flash(start: Vector2, finish: Vector2) -> void:
	_fx.append({"kind":"return_blade","start":start,"end":finish,"age":0.0,"skill":false})
func _cue(id: StringName) -> void:
	# Producer keeps its source identity; never suppress global cue IDs or counts.
	if audio_override.is_valid() and audio_override.call(id)==true: return
	GameAudio.cue(actor().motor,id)
func _blink_fx(start: Vector2, finish: Vector2) -> void:
	var visual := actor().motor.get_node("CourierVisual") as CourierVisual
	var transform := visual.body.global_transform
	transform.origin+=start-finish
	_fx.append({"kind":"blink","start":start,"end":finish,"age":0.0,"texture":visual.body.texture,"transform":transform,"skill":false})
	_pose(&"blade_throw",.16)
	_cue(&"focus_start")
	if ability.item_runtime() != null:
		actor().item_runtime.scene.motion_hits.clear()
		actor().item_runtime.scene.motion(start,finish)
func actor() -> PlayerController:return ability.controller
func definition() -> WeaponDefinition:return ability.weapon
func art_catalog() -> Dictionary:
	if _art.is_empty() and FileAccess.file_exists("res://assets/actor_actions/weapon_catalog.json"):
		_art=JSON.parse_string(FileAccess.get_file_as_string("res://assets/actor_actions/weapon_catalog.json"))
	return _art
func valid_session(value: int) -> bool:return is_instance_valid(ability) and is_instance_valid(actor()) and actor().active and actor().session_id==value
func occupied() -> bool:
	return phase!=&"idle" or not current_entities().is_empty()
func locks_movement() -> bool:return phase==&"singularity"
func visual_state() -> StringName:
	if phase==&"singularity":return &"singularity_hold"
	if phase in [&"charge",&"intro_pulse",&"shared_ice"]:return &"weapon_charge"
	if phase==&"throw_windup":return &"blade_throw"
	if phase==&"beam":return &"laser_fire"
	if actor().motor.weapon_pause_remaining>0:return &"blade_throw"
	if phase==&"fan_wait":return &"blade_throw" if age<.13 else &"weapon_charge"
	return pose if pose_remaining>0 else &"idle"
func current_entities() -> Array[WeaponEntity]:
	var alive: Array[WeaponEntity]=[]
	for item: WeaponEntity in entities:
		if is_instance_valid(item) and not item.spent:alive.append(item)
	entities=alive;return alive
func _phase(value: StringName) -> void:
	phase=value;age=0;phase_changed.emit(value);queue_redraw()
func _pose(value: StringName, seconds: float = .18) -> void:
	pose=value;pose_remaining=seconds
func cancel(reason: StringName) -> void:
	if phase==&"beam":actor().motor.stop_weapon_drive()
	actor().motor.cancel_weapon_requests()
	# World entities survive a pause/aim interruption; equip/death/respawn remove them.
	if reason in [&"equipment",&"reset",&"death",&"respawn",&"segment_return",&"scene_changed"]:
		_base_bomb_packet = -1
		_base_bomb_session = -1
		for item: WeaponEntity in current_entities():item.dispose()
		entities.clear();_fx.clear()
	if phase in [&"beam",&"charge",&"intro_pulse",&"shared_ice",&"storm",&"fan_wait",&"throw_windup",&"singularity"]:
		_phase(&"idle");actor().motor.cancel_ability_motion()
	pose_remaining=0
func skill_definition() -> WeaponDefinition:
	if definition().tier==3: return definition()
	if shared_skill_owned: return ICE
	return PULSE if intro_pulse_owned else null

func touch_skill_direction() -> Vector2:
	var router := actor().router
	if not tide_wave_enabled or skill_definition() != PULSE or not router.aim_direction.is_zero_approx():
		return router.skill_direction()
	# Read at the touch edge. By the next physics tick the aim finger may be up.
	var move := router.sample_axes()
	if not is_zero_approx(move): return Vector2(signf(move), 0)
	var body := PlayerPresentationRuntime.current_body(actor().motor)
	if body != null: return Vector2(body.facing, 0)
	var anchor := actor().motor.get_node("CourierVisual") as CourierVisual
	return Vector2(anchor.facing, 0)

func begin(direction_value: Vector2, grounded: bool, skill: bool = false) -> bool:
	var def := definition()
	if skill and def.tier<3:
		var trained:=skill_definition()
		if trained==null or occupied() or skill_cooldown>0 or not direction_value.is_finite() or direction_value.is_zero_approx(): return false
		var cost:=float(ability.item_runtime().call("skill_cost",trained.skill_cost)) if ability.item_runtime()!=null else trained.skill_cost
		if trained==ICE and not actor().combat_energy.can_consume(cost): return false
		direction=direction_value.normalized()
		if not ability.reserve_packet(direction,grounded,true): return false
		_session=actor().session_id
		_packet=ability.packet_id
		if trained==ICE: actor().combat_energy.consume("%s/skill/%s"%[_session,_packet],cost)
		skill_cooldown=trained.skill_cooldown
		_phase(&"shared_ice" if trained==ICE else &"intro_pulse")
		_pose(&"weapon_charge",trained.skill_charge)
		_cue(&"focus_start")
		return true
	if not skill and actor().item_runtime != null:
		direction_value = actor().item_runtime.scene.direction(direction_value,def.range_limit)
	var skill_cost := float(ability.item_runtime().call("skill_cost", def.skill_cost)) if ability.item_runtime() != null else def.skill_cost
	# Main aim starts a laser primary; a valid skill trigger can take ownership
	# without refunding the already accepted primary cost. No other busy action is preempted.
	if skill and def.tier==3 and def.mode==WeaponDefinition.Mode.LASER and phase==&"beam" and skill_cooldown<=0 and actor().active and ability.enabled and direction_value.is_finite() and not direction_value.is_zero_approx() and actor().combat_energy.can_consume(skill_cost) and (actor().shot_energy==null or actor().shot_energy.can_fire()) and (grounded or actor().action_resources.shot_charges>0):
		_end_beam(false);ability.cooldown_remaining=0
	if def.mode==WeaponDefinition.Mode.LASER and not skill and _beam_require_release:return false
	if occupied() or (skill and (def.tier!=3 or skill_cooldown>0)):
		ability.shot_rejected.emit(&"weapon_busy");return false
	if not direction_value.is_finite() or direction_value.is_zero_approx():return false
	if skill and not actor().combat_energy.can_consume(skill_cost):ability.shot_rejected.emit(&"combat_energy");return false
	if def.mode==WeaponDefinition.Mode.LASER and not skill:_beam_require_release=true
	if not ability.reserve_packet(direction_value,grounded,skill):return false
	_session=actor().session_id;_packet=ability.packet_id;_skill=skill;direction=direction_value.normalized()
	_packet_damage=(def.skill_damage if skill else def.damage)*ability.packet_base_damage
	if skill:
		if def.mode==WeaponDefinition.Mode.LASER:_beam_require_release=true
		var receipt := "%s/skill/%s" % [_session,_packet]
		if not actor().combat_energy.consume(receipt,skill_cost):return false
		skill_cooldown=def.skill_cooldown
		if def.mode in [WeaponDefinition.Mode.PULSE,WeaponDefinition.Mode.MACHINE,WeaponDefinition.Mode.LASER]:
			_phase(&"charge");_pose(&"weapon_charge",def.skill_charge);return true
	_start(grounded)
	return true
func _start(grounded: bool) -> void:
	_fire_grounded=grounded
	var def := definition()
	actor().traversal.on_weapon_fired();actor().jump_ability.cancel_ascent()
	_cue(&"focus_start" if _skill or def.mode in [WeaponDefinition.Mode.LASER,WeaponDefinition.Mode.SINGULARITY] else &"jump" if def.mode in [WeaponDefinition.Mode.SHURIKEN,WeaponDefinition.Mode.FAN,WeaponDefinition.Mode.BOOMERANG] else &"confirm")
	if def.mode in [WeaponDefinition.Mode.SHURIKEN,WeaponDefinition.Mode.FAN,WeaponDefinition.Mode.BOOMERANG]:
		_phase(&"throw_windup");return
	_release(grounded)
func _release(grounded: bool) -> void:
	_fire_grounded = grounded
	var def := definition()
	match def.mode:
		WeaponDefinition.Mode.PULSE:
			ability.emit_special_projectile(direction,true,&"ice")
			base_recoil();_pose(&"weapon_skill",.30);_phase(&"idle")
		WeaponDefinition.Mode.LASER:
			actor().motor.reset_motion();actor().motor.request_weapon_drive(Vector2.ZERO,Vector2.ZERO)
			_beam_elapsed=0;_beam_ticks=0;_phase(&"beam");_timer=0;_pose(&"laser_fire",def.beam_duration)
			beam_damage(direction,_packet_damage,false,false,false)
		WeaponDefinition.Mode.SHURIKEN,WeaponDefinition.Mode.FAN:
			var count := 9 if _skill else 3 if def.mode==WeaponDefinition.Mode.FAN else 1
			var spread := PI*1.25 if _skill else .55
			for i: int in count:
				var angle := spread*(float(i)/maxi(1,count-1)-.5) if count>1 else 0.0
				ability.emit_special_projectile(direction.rotated(angle),_skill,&"blade")
			blink(-direction,base_displacement()*(def.skill_multiplier if _skill else 1))
			_pose(&"blade_throw")
			if def.mode==WeaponDefinition.Mode.FAN and not _skill:_phase(&"fan_wait")
			else:_phase(&"idle")
		WeaponDefinition.Mode.BOOMERANG:
			spawn(&"boomerang",actor().motor.global_position+direction*25)
			blink(-direction,base_displacement());_pose(&"blade_throw");_phase(&"idle")
		WeaponDefinition.Mode.BOMB:
			var bomb := spawn(&"bomb",actor().motor.global_position+direction*18)
			if bomb.valid_owner():
				# The real accepted Lv1 blast is a shot, just as a spawned bullet is.
				# Register its unique reserved identity before existing gate/Boss sinks run.
				_base_bomb_packet = _packet
				_base_bomb_session = _session
				_base_bomb_airborne = not actor().motor.is_on_floor()
				ability.last_muzzle = bomb.global_position
				ability.shot_fired.emit(direction, _packet)
			explode(bomb);_pose(&"bomb_place");_phase(&"idle")
		WeaponDefinition.Mode.MINE:
			if not _fire_grounded and not _skill:
				var bomb := spawn(&"bomb",actor().motor.global_position+direction*18)
				explode(bomb)
			else:spawn(&"mine",actor().motor.global_position+direction*15)
			_pose(&"bomb_place");_phase(&"idle")
		WeaponDefinition.Mode.SINGULARITY:
			_center=actor().motor.global_position;actor().motor.reset_motion();actor().motor.request_ability_velocity(Vector2.ZERO);actor().jump_ability.cancel_requests();_phase(&"singularity")
		WeaponDefinition.Mode.MACHINE:
			_phase(&"storm");_rounds=def.skill_rounds;_timer=0
func spawn(kind: StringName, point: Vector2) -> WeaponEntity:
	_entity_serial+=1
	var item := WeaponEntity.new()
	item.runtime=self;item.kind=kind;item.direction=direction;item.packet=_packet;item.session=_session;item.skill=_skill;item.serial=_entity_serial
	item.start_point=actor().motor.global_position
	actor().motor.get_parent().add_child(item);item.global_position=item.start_point;entities.append(item)
	item._sweep(point-item.start_point)
	return item
func base_displacement() -> float:
	return actor().motor.weapon_motion.base_distance(actor().motor.tuning,_fire_grounded)
func base_recoil() -> void:
	ability.recoil.execute(direction,_fire_grounded)
	if ability.recoil.enabled and actor().item_runtime != null: actor().item_runtime.recoil_started(_packet)
func blink(unit: Vector2, distance: float) -> void:
	if actor().traversal.busy():actor().traversal.cancel()
	actor().jump_ability.cancel_ascent()
	actor().motor.request_weapon_blink(unit.normalized()*distance,_fire_grounded)
func flash(unit: Vector2, speed: float, duration: float) -> void:
	if actor().traversal.busy():actor().traversal.cancel()
	actor().motor.reset_motion();actor().jump_ability.cancel_ascent()
	actor().motor.start_weapon_burst(unit,speed,duration,actor().motor.is_on_floor())
	if actor().item_runtime != null and speed > 0: actor().item_runtime.recoil_started(_packet)
func advance(delta: float) -> void:
	if delta <= 0.0:
		if not valid_session(_session) and (phase != &"idle" or not current_entities().is_empty()): cancel(&"reset")
		return
	pose_remaining=maxf(0,pose_remaining-delta);skill_cooldown=maxf(0,skill_cooldown-delta)
	if not actor().router.primary_aim_held() or actor().router.aim_mode==&"grapple":_beam_require_release=false
	for i: int in range(_fx.size()-1,-1,-1):
		_fx[i].age+=delta
		if _fx[i].age>fx_duration(_fx[i]):_fx.remove_at(i)
	if not valid_session(_session):
		if phase!=&"idle" or not current_entities().is_empty():cancel(&"reset")
		queue_redraw();return
	age+=delta
	var aim := actor().router.aim_direction
	if not actor().router.primary_aim_held() or actor().router.aim_mode==&"grapple":_beam_require_release=false
	if phase not in [&"intro_pulse",&"shared_ice"] and not aim.is_zero_approx() and actor().router.aim_mode in [&"attack",&"singularity_launch"]:direction=aim
	if actor().router.aim_mode!=&"grapple":
		actor().router.aim_mode=&"singularity_launch" if phase==&"singularity" else &"steer_blade" if not current_entities().is_empty() and current_entities()[0].kind==&"boomerang" else &"attack"
	var def := definition()
	match phase:
		&"intro_pulse", &"shared_ice":
			var trained:=ICE if phase==&"shared_ice" else PULSE
			if age>=trained.skill_charge:
				actor().traversal.on_weapon_fired()
				actor().jump_ability.cancel_ascent()
				ability.emit_special_projectile(direction,true,&"ice" if trained==ICE else &"bullet",trained)
				ability.recoil.execute(direction,actor().motor.is_on_floor())
				_pose(&"weapon_skill")
				_phase(&"idle")
		&"throw_windup":
			if age>=def.throw_windup:_release(actor().motor.is_on_floor())
		&"charge":
			if age>=def.skill_charge:
				if def.mode==WeaponDefinition.Mode.LASER:
					(actor().motor.get_node("CourierVisual") as CourierVisual).set_state(&"laser_fire")
					beam_damage(direction,_packet_damage,true,true)
					flash(-direction,def.flash_speed*def.skill_multiplier,.14);_pose(&"weapon_skill",.25);_phase(&"idle")
				else:_start(actor().motor.is_on_floor())
		&"storm":
			_timer-=delta
			if _timer<=0:
				for angle: float in [-.16,0,.16]:ability.emit_special_projectile(direction.rotated(angle),true,&"bullet")
				actor().motor.start_shot_burst(-direction,def.recoil_scale,actor().motor.is_on_floor())
				if actor().motor.recoil_burst_remaining > 0:
					actor().motor.recoil_burst_remaining = def.burst_duration
					if actor().item_runtime != null: actor().item_runtime.recoil_started(_packet)
				_pose(&"weapon_skill");_rounds-=1;_timer+=def.skill_interval
				if _rounds<=0:_phase(&"idle")
		&"fan_wait":
			if age>=def.second_flash_delay:
				_fire_grounded=actor().motor.is_on_floor()
				blink(-direction,base_displacement()*actor().motor.weapon_motion.secondary_ratio);_pose(&"blade_throw",.13);_phase(&"idle")
		&"beam":
			if not actor().router.primary_aim_held() or actor().router.aim_mode!=&"attack":
				_end_beam(false)
			else:
				var step := minf(delta,maxf(0,def.beam_duration-_beam_elapsed))
				var cost := (def.beam_drain+_beam_elapsed*def.beam_growth)*step
				var stamina := actor().actor_resources.stamina
				var legacy_drain := actor().shot_energy != null and actor().shot_energy.definition.shooting_consumes_energy
				if legacy_drain and stamina.current+1e-9<cost:_end_beam(false)
				else:
					if legacy_drain: stamina.consume_continuous(cost,stamina.epoch)
					actor().traversal.on_weapon_fired()
					var budget := base_displacement()*actor().motor.weapon_motion.lv2_total_ratio
					var acceleration := 2*budget/(def.beam_duration*def.beam_duration)
					var distance := acceleration*(_beam_elapsed*step+.5*step*step)
					_beam_elapsed+=step
					actor().motor.request_weapon_drive(-direction*distance/delta,-direction*acceleration*_beam_elapsed,actor().motor.is_on_floor())
					var ticks:=maxi(1,ceili(def.beam_duration/def.beam_tick-0.00001))
					var tick_damage:=_packet_damage/ticks
					beam_damage(direction,tick_damage,false,false,false)
					while _beam_ticks<ticks and _beam_elapsed>_beam_ticks*def.beam_tick:
						beam_damage(direction,tick_damage,false,false,true)
						_beam_ticks+=1
						_cue(&"focus_start")
					if _beam_elapsed>=def.beam_duration-1e-9:_end_beam(true)
		&"singularity":
			actor().motor.request_ability_velocity(Vector2.ZERO)
			actor().jump_ability.cancel_requests()
			attract(delta)
			if age>=def.hold_seconds:
				damage_burst(_center,def.blast_radius*(def.skill_multiplier if _skill else 1)*_bomb_radius_multiplier(),_skill)
				actor().motor.cancel_ability_motion()
				flash(direction,base_displacement()*(def.skill_multiplier if _skill else 1)/actor().motor.tuning.shot_burst_duration,actor().motor.tuning.shot_burst_duration);_pose(&"weapon_skill");_phase(&"idle")
	queue_redraw()
func _end_beam(final_step: bool) -> void:
	_beam_require_release=actor().router.primary_aim_held() and actor().router.aim_mode==&"attack"
	if final_step:actor().motor.finish_weapon_drive()
	else:actor().motor.stop_weapon_drive()
	pose_remaining=0;_phase(&"idle")
func context() -> bool:
	for item: WeaponEntity in current_entities():
		if item.kind==&"boomerang":return item.recall()
		if item.kind==&"mine" and item.phase==&"attached":explode(item);return true
	return false
func steer_direction(item: WeaponEntity, fallback: Vector2) -> Vector2:
	if actor().traversal.busy() or actor().motor.is_on_floor():return fallback
	if actor().router.current_device==&"keyboard_mouse":
		var world_mouse := item.get_canvas_transform().affine_inverse()*get_viewport().get_mouse_position()
		var value := world_mouse-item.global_position
		return value.normalized() if actor().router.aim_engaged and value.length()>12 else fallback
	var aim := actor().router.aim_direction
	return aim if actor().router.aim_engaged and not aim.is_zero_approx() else fallback
func _accepted_base_bomb(packet: int) -> bool:
	return definition().id == &"recoil_bomb" and definition().tier == 1 and packet == _base_bomb_packet and _session == _base_bomb_session and valid_session(_session)

func hit(receiver: Damageable, packet: int, serial: int, stage: String, skill: bool, point: Vector2, unit: Vector2, amount: float = -1) -> bool:
	var base_bomb := _accepted_base_bomb(packet)
	var mechanism := receiver.faction == &"mechanism"
	if not receiver.active or (receiver.faction != &"enemy" and not (base_bomb and mechanism)):return false
	var damage := amount if amount>0 else _packet_damage
	if ability.item_runtime() != null: damage = float(ability.item_runtime().call("modify_direct_damage", damage, receiver, skill, packet))
	var event := "%s:%s:weapon:%s:%s:%s" % [actor().motor.get_instance_id(),_session,packet,serial,stage]
	var target_id := receiver.actor_id if receiver.actor_id!=0 else receiver.get_instance_id()
	var context := {"session_id":_session,"event_id":event,"source_actor_id":actor().motor.get_instance_id(),"source_faction":&"player","target_actor_id":receiver.actor_id,"target_epoch":receiver.damage_epoch,"amount":damage,"damage_type":&"weapon","skill_attack":skill,"hit_point":point,"hit_direction":unit}
	context.shot_id = packet
	context.attack_id = packet
	if base_bomb:
		context.shot_id = packet
		context.attack_id = packet
		context.fired_airborne = _base_bomb_airborne
	if not mechanism:
		# A mechanism is not an enemy hit: it must not grant combat/air resources.
		var hit_event := {"session":_session,"packet":packet,"shot":packet if base_bomb else serial,"shot_index":0,"airborne":_base_bomb_airborne if base_bomb else not actor().motor.is_on_floor(),"skill":skill,"receiver":receiver,"target_id":target_id,"point":point,"direction":unit,"amount":damage,"weapon_id":definition().id,"tier":definition().tier,"weapon_mode":definition().mode,"weapon_epoch":ability.weapon_epoch}
		context.on_committed = ability.item_hit_committed.bind(hit_event)
	return receiver.receive_damage(context)
func beam_terrain(collider: Node, point: Vector2, skill: bool, unit: Vector2) -> void:
	var target := collider.get_parent() as BreakableTerrain
	if target != null:
		target.mechanism_shot({"controller":actor(),"collider":collider,"attack_kind":"charged_shot" if skill else "shot",
			"packet_id":"%d:%d:%d" % [actor().motor.get_instance_id(),_session,_packet],"hit_point":point,"hit_direction":unit})

func beam_damage(unit: Vector2, amount: float, skill: bool, pierce: bool, commit: bool = true) -> void:
	var visual := actor().motor.get_node("CourierVisual") as CourierVisual
	var start := visual.muzzle_position(unit)
	_beam_start=start
	var barrel := PhysicsRayQueryParameters2D.create(actor().motor.global_position,start,1,[actor().motor.get_rid()])
	var obstruction := get_world_2d().direct_space_state.intersect_ray(barrel)
	if not obstruction.is_empty():
		_beam_start = obstruction.position
		_beam_point = obstruction.position
		if commit: beam_terrain(obstruction.collider,obstruction.position,skill,unit)
		return
	if beam_item_width_scale() > 1.0:
		_wide_beam_damage(start, unit, amount, skill, pierce, commit)
		return
	var finish := start+unit*definition().range_limit
	var exclude: Array[RID]=[actor().motor.get_rid()]
	var extra := ability.controller.item_runtime.extra_pierce() if not skill and ability.controller.item_runtime != null else {}
	var targets := 0
	_entity_serial+=1
	for i: int in 12:
		var ray := PhysicsRayQueryParameters2D.create(start,finish,0xFFFFFFFF,exclude);ray.collide_with_areas=true
		var contact := get_world_2d().direct_space_state.intersect_ray(ray)
		if contact.is_empty():_beam_point=finish;break
		_beam_point=contact.position
		var collider := contact.collider as Node
		var receiver := collider.get_node_or_null("Damageable") as Damageable if collider!=null else null
		if receiver!=null and receiver.faction==&"enemy":
			var ratio := float(extra.get("damage_ratio",1)) if targets > 0 and not pierce else 1.0
			if commit: hit(receiver,_packet,_entity_serial,"beam",skill,contact.position,unit,amount*ratio)
			targets += 1
			if not pierce and targets > int(extra.get("count",0)): break
		elif not collider is Area2D:
			if commit: beam_terrain(collider,contact.position,skill,unit)
			break
		exclude.append(contact.rid)
	if skill:_fx.append({"kind":"beam","start":start,"end":_beam_point,"age":0.0,"skill":skill})
func receivers(point: Vector2, radius: float, include_mechanisms := false) -> Array[Dictionary]:
	var shape := CircleShape2D.new();shape.radius=radius
	var query := PhysicsShapeQueryParameters2D.new();query.shape=shape;query.transform=Transform2D(0,point);query.collide_with_areas=true;query.exclude=[actor().motor.get_rid()]
	var values: Array[Dictionary]=[];var seen: Dictionary={}
	for item: Dictionary in get_world_2d().direct_space_state.intersect_shape(query,64):
		var node := item.collider as Node2D
		var receiver := node.get_node_or_null("Damageable") as Damageable if node!=null else null
		if receiver==null or not receiver.active or (receiver.faction!=&"enemy" and not (include_mechanisms and receiver.faction==&"mechanism")) or seen.has(receiver.get_instance_id()):continue
		if receiver.faction == &"enemy" and not receiver.can_receive_effects(): continue
		seen[receiver.get_instance_id()]=true;values.append({"node":node,"receiver":receiver})
	values.sort_custom(func(a: Dictionary,b: Dictionary)->bool:return point.distance_squared_to(a.node.global_position)<point.distance_squared_to(b.node.global_position))
	return values
func clear_line(start: Vector2, finish: Vector2) -> bool:
	var ray := PhysicsRayQueryParameters2D.create(start,finish,1,[actor().motor.get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()
func damage_burst(point: Vector2, radius: float, skill: bool) -> void:
	ProjectileImpact.blast_mechanisms(actor(),point,radius,{"packet_id":"%d:%d:%d" % [actor().motor.get_instance_id(),_session,_packet],
		"attack_kind":"bomb" if definition().id == &"recoil_bomb" else "explosion","controller":actor()})
	_entity_serial+=1
	var def := definition()
	var chain_count := 0;var chain_origin := point
	for value: Dictionary in receivers(point,radius+(def.chain_range*def.chain_limit if skill and def.mode==WeaponDefinition.Mode.MINE else 0),_accepted_base_bomb(_packet)):
		var target: Node2D=value.node
		var within := target.global_position.distance_to(point)<=radius
		if not within:
			if not skill or def.mode!=WeaponDefinition.Mode.MINE or chain_count>=def.chain_limit or target.global_position.distance_to(chain_origin)>def.chain_range or not clear_line(chain_origin,target.global_position):continue
			_fx.append({"kind":"arc","start":chain_origin,"end":target.global_position,"age":0.0,"skill":true});chain_count+=1
		elif not clear_line(point,target.global_position):continue
		var amount := _packet_damage
		hit(value.receiver,_packet,_entity_serial,"blast",skill,target.global_position,(target.global_position-point).normalized(),amount)
		chain_origin=target.global_position
	_fx.append({"kind":"blast","start":point,"radius":radius,"age":0.0,"skill":skill})
	blast_fired.emit(point)
func explode(item: WeaponEntity) -> void:
	if not item.valid_owner():return
	var def := definition();_packet=item.packet;_skill=item.skill
	var radius: float = def.blast_radius*(def.skill_multiplier if item.skill else 1.0)
	damage_burst(item.global_position,radius*_bomb_radius_multiplier(),item.skill)
	var offset := actor().motor.global_position-item.global_position
	if offset.length()<=radius and clear_line(item.global_position,actor().motor.global_position):
		if item.kind==&"bomb":base_recoil()
		else:flash(offset.normalized() if not offset.is_zero_approx() else Vector2.UP,base_displacement()*(def.skill_multiplier if item.skill else 1)/actor().motor.tuning.shot_burst_duration,actor().motor.tuning.shot_burst_duration)
	_pose(&"weapon_skill" if item.skill else &"bomb_place")
	item.dispose();_phase(&"idle");_cue(&"impact")
func caught(item: WeaponEntity, unit: Vector2) -> void:
	if not item.valid_owner() or item.phase not in [&"returning",&"auto_return"]:return
	if item.manual_recall and not unit.is_zero_approx():
		var distance: float = base_displacement()*actor().motor.weapon_motion.secondary_ratio*(definition().skill_multiplier if item.skill else 1)
		flash(unit,distance/actor().motor.tuning.shot_burst_duration,actor().motor.tuning.shot_burst_duration)
	entity_transition.emit(item,&"caught")
	_pose(&"blade_catch");item.dispose();_cue(&"confirm")
func entity_failed(item: WeaponEntity) -> void:
	_fx.append({"kind":"fizzle","start":item.global_position,"radius":12.0,"age":0.0,"skill":false})
	_cue(&"denied")
func entity_attached(item: WeaponEntity) -> void:
	entity_transition.emit(item,&"attached");_cue(&"confirm")
func attract(_delta: float) -> void:
	var def := definition();var count := 0
	for value: Dictionary in receivers(_center,def.attract_radius*(def.skill_multiplier if _skill else 1)):
		var target := value.node as EnemyMotor
		if target==null or value.receiver.impact_style()==&"boss" or count>=def.attract_limit or not clear_line(_center,target.global_position):continue
		if target.get_node("CollisionShape2D").shape.size.length()>70:continue
		target.request_attraction(_center,def.attract_speed,def.attract_stop_ring);count+=1
func beam_visual_segment() -> PackedVector2Array:
	# Damage uses the accepted physics ray. Presentation follows the current
	# visible barrel after Motor movement; it never changes receipts or motion.
	if phase!=&"beam" or not valid_session(_session) or _beam_start.is_equal_approx(_beam_point):return PackedVector2Array()
	var start := (actor().motor.get_node("CourierVisual") as CourierVisual).visible_muzzle_position()
	var offset := _beam_point-start
	if offset.dot(direction)<=0:return PackedVector2Array()
	return PackedVector2Array([start,start+offset.limit_length(definition().range_limit)])

func beam_item_width_scale() -> float:
	return float(ability.item_range_multiplier()) if ability.item_runtime() != null else 1.0

func _bomb_radius_multiplier() -> float:
	return float(ability.item_range_multiplier()) if ability.item_runtime() != null else 1.0

func _wide_beam_damage(start: Vector2, unit: Vector2, amount: float, skill: bool, pierce: bool, commit: bool) -> void:
	# Preserve the authored centre line and its terrain clipping. Only the equipped
	# mirror adds its actual capsule; it never replaces walls with target queries.
	var finish := start + unit * definition().range_limit
	var terrain := PhysicsRayQueryParameters2D.create(start, finish, 1, [actor().motor.get_rid()])
	var contact := get_world_2d().direct_space_state.intersect_ray(terrain)
	if not contact.is_empty(): finish = contact.position
	_beam_point = finish
	var length := start.distance_to(finish)
	if length <= 0.000001: return
	var shape := CapsuleShape2D.new()
	shape.radius = BASE_BEAM_WIDTH * beam_item_width_scale() * 0.5
	shape.height = length + shape.radius * 2.0
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(unit.angle()+PI*0.5, (start+finish)*0.5)
	query.collide_with_areas = true
	query.exclude = [actor().motor.get_rid()]
	var candidates: Array[Dictionary] = []
	var seen: Dictionary = {}
	for value: Dictionary in get_world_2d().direct_space_state.intersect_shape(query,64):
		var node := value.collider as Node2D
		var receiver := node.get_node_or_null("Damageable") as Damageable if node != null else null
		if receiver == null or receiver.faction != &"enemy" or not receiver.active or seen.has(receiver.get_instance_id()) or not clear_line(start,node.global_position): continue
		var projection := (node.global_position-start).dot(unit)
		if projection < 0.0 or projection > length: continue
		seen[receiver.get_instance_id()] = true
		candidates.append({"receiver":receiver,"node":node,"projection":projection})
	candidates.sort_custom(func(a: Dictionary,b: Dictionary)->bool:
		if not is_equal_approx(float(a.projection),float(b.projection)): return float(a.projection)<float(b.projection)
		return (a.receiver as Damageable).get_instance_id()<(b.receiver as Damageable).get_instance_id())
	_entity_serial += 1
	var extra := ability.controller.item_runtime.extra_pierce() if not skill and ability.controller.item_runtime != null else {}
	var targets := 0
	for candidate: Dictionary in candidates:
		var point: Vector2 = (candidate.node as Node2D).global_position
		var ratio := float(extra.get("damage_ratio",1)) if targets > 0 and not pierce else 1.0
		if commit: hit(candidate.receiver,_packet,_entity_serial,"beam",skill,point,unit,amount*ratio)
		targets += 1
		if not pierce and targets > int(extra.get("count",0)):
			_beam_point = start+unit*float(candidate.projection)
			break
	if commit and not contact.is_empty() and _beam_point.is_equal_approx(finish): beam_terrain(contact.collider,finish,skill,unit)
	if skill: _fx.append({"kind":"beam","start":start,"end":_beam_point,"age":0.0,"skill":true})
func _draw() -> void:
	var underworld := UnderworldProjectileVisual.enabled(self)
	var custom := is_instance_valid(presentation) and presentation.is_visible_in_tree()
	var beam := beam_visual_segment()
	if beam.size()==2 and not custom:
		draw_line(to_local(beam[0]),to_local(beam[1]),Color(.67,.52,.29,.4) if underworld else Color(.15,.55,.8,.4),8,not underworld)
		draw_line(to_local(beam[0]),to_local(beam[1]),Color("f3dda0") if underworld else Color(.65,.95,1),BASE_BEAM_WIDTH*beam_item_width_scale(),not underworld)
	for fx: Dictionary in _fx:
		var duration := fx_duration(fx)
		var alpha := 1-float(fx.age)/duration
		if fx.kind=="blink":
			var start := to_local(fx.start);var end := to_local(fx.end)
			draw_line(start,end,Color(.67,.52,.29,alpha*.45) if underworld else Color(.35,.65,1,alpha*.45),3,not underworld)
			for position: Vector2 in [fx.start,fx.end]:
				var transform: Transform2D=fx.transform
				transform.origin+=position-fx.start
				draw_set_transform_matrix(global_transform.affine_inverse()*transform)
				draw_texture(fx.texture,Vector2.ZERO,Color(.82,.76,.52,alpha*.65) if underworld else Color(.65,.8,1,alpha*.65))
				draw_set_transform_matrix(Transform2D.IDENTITY)
			for i: int in 8:
				var angle := float(i)*TAU/8
				var offset := Vector2.from_angle(angle)*(8+float(fx.age)*100)
				PixelVfx.streak(self,end+offset,Vector2.from_angle(angle),7*alpha,1,Color(.95,.86,.63,alpha) if underworld else Color(.7,.85,1,alpha))
		elif fx.kind=="blast":
			if not custom: _draw_blast(fx,alpha)
		elif fx.kind in ["beam","return_blade","arc"]:
			if custom and fx.kind!="arc": continue
			var color := Color(.95,.86,.63,alpha) if underworld else Color(.35,.86,1,alpha)
			draw_line(to_local(fx.start),to_local(fx.end),Color(.67,.52,.29,alpha*.4) if underworld else Color(.2,.5,.8,alpha*.4),14 if fx.skill else 6,true)
			draw_line(to_local(fx.start),to_local(fx.end),color,5 if fx.skill else 2,true)
		else:
			var progress := float(fx.age)/duration
			PixelVfx.arc(self,to_local(fx.start),float(fx.radius)*(.2+.8*progress),0,TAU,(Color(.57,.58,.43,alpha) if underworld else Color(.45,.65,.8,alpha)) if fx.kind=="fizzle" else Color(1,.65,.25,alpha),2)
	if phase==&"singularity" and not custom:
		var center := to_local(_center);var progress := clampf(age/(definition().hold_seconds),0,1)
		draw_circle(center,24,Color(.22,.35,.27,.4) if underworld else Color(.3,.1,.5,.4))
		for i: int in 4:draw_arc(center,12+i*10,age*7+i,age*7+i+PI*1.3,24,Color(.62,.71,.49,.7) if underworld else Color(.6,.5,1,.7),2,not underworld)
		draw_arc(center,definition().attract_radius,0,TAU*progress,64,Color(.62,.71,.49,.2) if underworld else Color(.6,.55,1,.2),1,not underworld)
		draw_line(center,center+direction*60,Color(1,.85,.45),2,not underworld)
		PixelVfx.glint(self,center+direction*60,3,Color(1,.85,.45))
	elif phase==&"fan_wait" and age>.13:
		var center := to_local(actor().motor.global_position)
		var progress := clampf((age-.13)/maxf(.01,definition().second_flash_delay-.13),0,1)
		PixelVfx.arc(self,center,23,0,TAU*progress,Color(.83,.72,.45,.6) if underworld else Color(.45,.8,1,.6))
		draw_line(center,center-direction*32,Color(.95,.86,.63,.65) if underworld else Color(.6,.85,1,.65),1,not underworld)
	elif phase==&"charge" and not (custom and definition().branch==&"ice"):
		PixelVfx.arc(self,to_local(actor().motor.global_position),25,0,TAU*minf(1,age/definition().skill_charge),Color("f3dda0") if underworld else Color(.3,.9,1),2)

func _draw_blast(fx: Dictionary, alpha: float) -> void:
	var underworld := UnderworldProjectileVisual.enabled(self)
	var center := to_local(fx.start)
	var age_value: float=fx.age
	var radius: float=fx.radius
	var flare := clampf(age_value/.13,0,1)
	var hot := maxf(0,1-age_value/.16)
	# Readable core -> irregular flame petals -> shock front -> rising smoke.
	for i: int in 9:
		var angle := float(i)*TAU/9
		var unit := Vector2.from_angle(angle)
		var r := radius*(.22+.20*sin(float(i)*5))*(.25+.75*flare)
		var points := PackedVector2Array([center+unit*6,center+unit*r+unit.orthogonal()*r*.22,center+unit*r*1.5,center+unit*r-unit.orthogonal()*r*.22])
		draw_colored_polygon(points,Color(1,.22+.13*float(i%3),.06,alpha*.7))
		draw_circle(center+unit*r*.55,r*.28,Color(1,.68,.16,alpha*.6))
	if hot>0:
		draw_circle(center,radius*.20*(.7+.3*flare),Color(1,.87,.5,hot))
		draw_circle(center,radius*.09,Color(1,.98,.88,hot))
	PixelVfx.clip(self,&"ember",center,age_value/.55,0,Color(1,1,1,alpha*.7))
	var wave := radius*(1-pow(1-clampf(age_value/.28,0,1),3))
	PixelVfx.arc(self,center,wave,0,TAU,Color(1,.8,.45,maxf(0,1-age_value/.32)),2)
	for i: int in 18:
		var unit := Vector2.from_angle(float(i)*TAU/18+.17*sin(float(i)))
		var point := center+unit*radius*(.2+age_value*(1.1+.2*sin(float(i)*7)))+Vector2.DOWN*age_value*age_value*90
		PixelVfx.shard(self,point,unit,8*alpha,.75,Color(1,.8,.3,alpha))
	if age_value>.08:
		for i: int in 7:
			var unit := Vector2.from_angle(float(i)*TAU/7)
			var point := center+unit*radius*(.12+age_value*.3)+Vector2.UP*age_value*36
			draw_circle(point,radius*(.07+age_value*.12),Color(.25,.23,.27,alpha*.35))
