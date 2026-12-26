class_name PlayerProjectile
extends Node2D

signal impacted(point: Vector2, direction: Vector2)
## A wall/solid contact, distinct from an enemy damage receipt.
signal terrain_impacted(point: Vector2, direction: Vector2)

var weapon_epoch := -1
var energy_receipt_id := 0
var shot_id: int
var owner_id: int
var session_id: int
var faction: StringName = &"player"
var direction := Vector2.RIGHT
var speed := 1200.0
var radius := 3.0
var damage := 1.0
var lifetime := 2.0
## Range modifiers stay attached to their live equipment source. Existing
## legacy fixtures without an item runtime retain their directly set lifetime.
var base_lifetime := 0.0
## Distance from the muzzle, independent of simulation tick and time scale.
var max_distance := 0.0
var base_distance := 0.0
var traveled_distance := 0.0
var owner_controller: PlayerController
var owner_body: CollisionObject2D
var art_kind: StringName = &"bullet"
var skill_attack := false
var pierce_enemies := false
const TideWave = preload("res://game/combat/projectiles/tide_wave.gd")
var tide_wave: TideWave
var chill_seconds := 0.0
var chill_speed_scale := 1.0
var weapon_id: StringName
var weapon_tier := 1
var weapon_mode := WeaponDefinition.Mode.PULSE
var shot_index := 1
var extra_enemy_pierces := 0
var pierced_damage_ratio := 1.0
var _pierced := 0
var _hit_targets: Dictionary = {}
var spent := false
var fired_airborne := false
var fired_from := Vector2.ZERO
var _age := 0.0
var _visual_launched := false
var launch_motion := Vector2.ZERO
var trail: Array[Vector2] = []
## Optional sample skin; movement, swept contacts and damage remain here.
var presentation: CanvasItem
const ART := preload("res://assets/plains_v4/spatial/actors.png")
var flight := ProjectileFlight.new()
var ordered_frame := -1
var rebounds := 0
var rebound_ratio := 1.0
var _shape := CircleShape2D.new()

func _ready() -> void:
	fired_from = owner_body.global_position if is_instance_valid(owner_body) else global_position
	process_mode = Node.PROCESS_MODE_PAUSABLE
	z_index = 8
	_shape.radius = radius
	queue_redraw()

func _draw() -> void:
	if is_instance_valid(presentation): return
	if art_kind==&"ice" or UnderworldProjectileVisual.enabled(self):
		UnderworldProjectileVisual.paint(self,direction,radius,_age,trail,art_kind,true,skill_attack,weapon_blade_texture())
		return
	for i: int in range(1, trail.size()):
		draw_line(to_local(trail[i-1]), to_local(trail[i]), Color(1,.83,.38,float(i)/trail.size()*.7), 2.5)
	draw_set_transform(Vector2.ZERO, direction.angle())
	if art_kind == &"blade":
		var art: Dictionary = owner_controller.shoot_ability.behavior().art_catalog()
		if not art.is_empty():
			draw_set_transform(Vector2.ZERO,_age*20)
			draw_texture_rect(PlainsActorAssets.region_texture(art.texture,art.regions[1]),Rect2(-11,-11,22,22),false)
			draw_set_transform(Vector2.ZERO)
		return
	# AI painted head/trail; 3px gameplay radius remains unchanged.
	draw_texture_rect_region(ART, Rect2(-38,-8,46,16), Rect2(80,690,650,240))
	draw_set_transform(Vector2.ZERO)

func _physics_process(delta: float) -> void:
	if ordered_frame != Engine.get_physics_frames(): advance(delta)

func advance(delta: float) -> void:
	trail.append(global_position)
	if trail.size() > 7: trail.pop_front()
	queue_redraw()
	if delta > 0 and not launch_motion.is_zero_approx():
		advance(0.0) # Same swept collision contract through the short barrel path.
	if spent:
		return
	if not is_instance_valid(owner_controller) or not owner_controller.active or session_id != owner_controller.session_id:
		dispose()
		return
	var live_delta := minf(delta,maxf(0,lifetime-_age))
	_age += delta
	if live_delta <= 0 and delta > 0:
		dispose()
		return
	if not _visual_launched:
		_visual_launched = true
		UnderworldProjectileVisual.emit(self,global_position+launch_motion,direction,true,false)
	var barrel_sweep := not launch_motion.is_zero_approx()
	var remaining := maxf(0,max_distance-traveled_distance) if max_distance>0 and not barrel_sweep else INF
	if remaining <= 0: dispose(); return
	var move := launch_motion if barrel_sweep else direction*speed
	launch_motion = Vector2.ZERO
	var sweep := func(motion: Vector2): _move_swept(motion, barrel_sweep)
	if art_kind == &"bullet":
		flight.advance(self, owner_controller, "player", move, 1.0 if barrel_sweep else live_delta, sweep, mechanism_packet(), remaining, barrel_sweep)
	else:
		sweep.call(move if barrel_sweep else move.normalized()*minf(remaining,move.length()*live_delta))
	if not spent and _age >= lifetime: dispose()

func mechanism_packet() -> Dictionary:
	var packet := energy_receipt_id if energy_receipt_id > 0 else shot_id
	return {"packet_id":"%d:%d:%d" % [owner_id,session_id,packet], "attack_id":packet, "shot_id":shot_id,
		"source_faction":"player", "controller":owner_controller, "hit_direction":direction,
		"attack_kind":"charged_shot" if skill_attack and weapon_mode in [WeaponDefinition.Mode.PULSE,WeaponDefinition.Mode.MACHINE] else "shot"}

func _move_swept(motion: Vector2, barrel_sweep: bool) -> void:
	var origin := global_position
	if tide_wave != null: tide_wave.centre_stop = origin
	var clear := _sweep_path(origin, motion, false, barrel_sweep)
	if not barrel_sweep and tide_wave != null:
		tide_wave.advance(origin, global_position if clear else tide_wave.centre_stop, direction, _sweep_path)
	if not clear: dispose()

## The centre owns travel, walls and mechanisms. Wings reuse the native
## collision ordering and damage path, returning false to clip only that wing.
func _sweep_path(origin: Vector2, motion: Vector2, wing: bool, barrel_sweep := false) -> bool:
	var items := owner_controller.get("item_runtime") as RefCounted
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = tide_wave.shape if wing else _shape
	query.transform = Transform2D(0.0, origin)
	query.motion = motion
	query.collision_mask = 0xFFFFFFFF
	query.collide_with_areas = true
	query.collide_with_bodies = true
	var excluded: Array[RID] = flight.grate_excludes.duplicate()
	if is_instance_valid(owner_body):
		excluded.append(owner_body.get_rid())
	var space := get_world_2d().direct_space_state
	# Ignore friendly hurtboxes while retaining geometry as blockers. Re-query
	# after each excluded RID so a friendly body cannot hide a wall behind it.
	for _attempt: int in 128:
		query.exclude = excluded
		# Godot intersects the whole supplied motion. Initial overlaps must be
		# stationary; cast_motion then selects the first swept contact.
		var travel:Vector2=query.motion
		query.motion=Vector2.ZERO
		var overlaps := space.intersect_shape(query, 128)
		query.motion=travel
		var hit: Dictionary = {}
		if not overlaps.is_empty():
			hit = choose_contact(overlaps,origin)
		else:
			var fractions := space.cast_motion(query)
			if fractions.size() != 2 or fractions[0] >= 1.0:
				if wing: return true
				global_position += query.motion
				if not barrel_sweep:
					traveled_distance+=query.motion.length()
					if max_distance>0 and traveled_distance>=max_distance-.0001:dispose()
				return true
			# get_rest_info ignores query.motion; query at unsafe contact point.
			query.transform.origin = origin + query.motion * minf(1.0, fractions[1] + 0.0001)
			query.motion=Vector2.ZERO
			var contacts := space.intersect_shape(query, 128)
			query.motion=travel
			if contacts.is_empty(): return false
			hit = choose_contact(contacts,query.transform.origin)
		if not wing and tide_wave != null:
			tide_wave.centre_stop = query.transform.origin
		var collider: Object = hit.get("collider")
		var receiver: Damageable = null
		if collider is Node:
			receiver = (collider as Node).get_node_or_null("Damageable") as Damageable
		var mechanism := collider as Node
		while mechanism != null and not mechanism.has_method("mechanism_shot") and not mechanism.has_method("set_equipment_time"):
			mechanism = mechanism.get_parent()
		# Only the native centre can open a mechanism or damage terrain.
		if wing and (mechanism != null or (receiver == null and not collider is Area2D)):
			return false
		if mechanism != null:
			var packet := mechanism_packet()
			packet.collider = collider
			packet.hit_point = query.transform.origin
			packet.hit_fraction = flight.frame_start + flight.frame_length * clampf(global_position.distance_to(query.transform.origin)/maxf(motion.length(),0.00001),0,1)
			if mechanism.has_method("mechanism_shot"): mechanism.call("mechanism_shot",packet)
			var equipment_target := not mechanism.has_method("equipment_hit_part") or bool(mechanism.call("equipment_hit_part",collider))
			if items != null and equipment_target and art_kind == &"bullet" and not skill_attack:
				owner_controller.item_runtime.mechanism_hit(mechanism,packet.attack_id)
			UnderworldProjectileVisual.emit(self,packet.hit_point,direction,true,true)
			impacted.emit(packet.hit_point,direction)
			return false
		if collider is Area2D and receiver == null:
			excluded.append(hit.rid)
			query.transform.origin = origin
			continue
		if receiver != null and (receiver.faction == faction or receiver.actor_id == owner_id or not receiver.active):
			excluded.append(hit.rid)
			query.transform.origin = origin
			continue
		if wing and receiver != null and receiver.faction != &"enemy": return false
		var target_key := 0
		if receiver != null:
			target_key = receiver.get_instance_id()
			if tide_wave != null: target_key = receiver.damage_policy_owner().get_instance_id()
		if receiver != null and _hit_targets.has(target_key):
			excluded.append(hit.rid)
			query.transform.origin = origin
			continue
		var can_pierce := false
		if receiver != null:
			var packet := energy_receipt_id if energy_receipt_id > 0 else shot_id
			var amount := damage * (pierced_damage_ratio if _pierced > 0 and not pierce_enemies else 1.0)
			if items != null: amount = float(items.call("modify_direct_damage", amount, receiver, skill_attack, packet))
			var event := {"session":session_id,"packet":packet,"shot":shot_id,"shot_index":shot_index,"airborne":fired_airborne,"skill":skill_attack,"receiver":receiver,"target_id":(receiver.actor_id if receiver.actor_id != 0 else receiver.get_instance_id()) if receiver.faction == &"enemy" else 0,"point":query.transform.origin,"direction":direction,"amount":amount,"weapon_id":weapon_id,"tier":weapon_tier,"weapon_mode":weapon_mode,"weapon_epoch":weapon_epoch}
			event.bullet = art_kind == &"bullet"
			if items != null and event.bullet: owner_controller.item_runtime.scene.mark(query.transform.origin,receiver)
			event.chill_seconds=chill_seconds;event.chill_speed_scale=chill_speed_scale
			var context := {"session_id": session_id, "event_id": "%d:%d:%d" % [owner_id, session_id, shot_id], "source_actor_id": owner_id, "target_actor_id": receiver.actor_id, "target_epoch": receiver.damage_epoch, "attack_id": shot_id, "shot_id": shot_id, "amount": amount, "damage_type": &"projectile", "skill_attack": skill_attack, "hit_direction": direction, "fired_airborne": fired_airborne, "fired_from": fired_from, "source_faction": faction, "hit_point": query.transform.origin, "on_committed": owner_controller.shoot_ability.item_hit_committed.bind(event)}
			if tide_wave != null: context["tide_wave"] = true
			var accepted := receiver.receive_damage(context)
			_hit_targets[target_key] = true
			can_pierce = accepted and receiver.faction == &"enemy" and (pierce_enemies or (not skill_attack and art_kind == &"bullet" and _pierced < extra_enemy_pierces))
			if tide_wave != null and receiver.impact_style() == &"boss": can_pierce = false
		# Boss armour/core presentation subscribes to armour contact / committed HP.
		if receiver == null or receiver.impact_style() != &"boss":
			UnderworldProjectileVisual.emit(self,query.transform.origin,direction,true,true)
			impacted.emit(query.transform.origin, direction)
		if receiver == null:
			terrain_impacted.emit(query.transform.origin,direction)
			if items != null and art_kind == &"bullet":
				owner_controller.item_runtime.scene.mark(query.transform.origin,null)
				if rebounds > 0:
					var ray := PhysicsRayQueryParameters2D.create(global_position-direction*radius,query.transform.origin+direction*(radius+2),1,[owner_body.get_rid()])
					var wall := space.intersect_ray(ray)
					if not wall.is_empty() and wall.normal != Vector2.ZERO:
						traveled_distance += global_position.distance_to(wall.position)
						direction = direction.bounce(wall.normal)
						global_position = wall.position + wall.normal*(radius+.1)
						damage *= rebound_ratio
						rebounds -= 1
						return true
		if can_pierce:
			_pierced += 1
			excluded.append(hit.rid)
			query.transform.origin = origin
			continue
		return false
	# Pathological overlapping geometry fails closed rather than tunnelling.
	return false

func choose_contact(hits: Array[Dictionary], center: Vector2) -> Dictionary:
	var first := hits[0]
	var body := first.collider as Node2D
	if hits.size()<2 or body==null or not body.get_parent() is BreakableTerrain: return first
	var terrain: BreakableTerrain = body.get_parent()
	var nearest := INF
	var cell_index := -1
	for hit: Dictionary in hits:
		var index := terrain.pieces.find(hit.collider)
		if index<0: continue
		var rect := terrain.rectangles[index]
		var point := terrain.to_local(center).clamp(rect.position,rect.end)
		var distance := terrain.to_global(point).distance_squared_to(global_position)
		if distance<nearest or (is_equal_approx(distance,nearest) and index<cell_index):
			first = hit
			nearest = distance
			cell_index = index
	return first

func dispose() -> void:
	spent = true
	set_physics_process(false)
	queue_free()

func weapon_blade_texture() -> Texture2D:
	if art_kind != &"blade" or not is_instance_valid(owner_controller): return null
	var catalog: Dictionary = owner_controller.shoot_ability.behavior().art_catalog()
	if catalog.is_empty(): return null
	return PlainsActorAssets.region_texture(catalog.texture,catalog.regions[1])
