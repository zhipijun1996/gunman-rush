extends RefCounted
## A visit-local variant of the ordinary hopper. The standard actor, policy
## and room ledger own HP, accepted hits, death, refresh and re-entry.

static func attach(session: OrdinaryRoomSession, id: String, sole: Vector2,
		radius := 260.0, stride := 90.0, reaction: Reaction = null) -> EnemyActor:
	var body := EnemyFactory.create_for_behavior(&"hopper", {"patrol_speed":0.0})
	var actor := body.get_node("Actor") as EnemyActor
	var hp := actor.definition.health_definition
	hp.max_health = 5
	hp.initial_current = hp.max_health
	actor.definition.activation_range = radius
	var saved: Dictionary = session.state.value.enemies.get(id,{})
	body.position = sole - Vector2(0,actor.definition.collision_size.y * .5)
	if saved.has("position"): body.position = FixedWorldProvider.point(saved.position)
	body.ground_recovery_enabled = true
	# Replace the regular skin before it installs its own particles and corpse.
	body.get_node("Presentation").free()
	var pose := Pose.new()
	pose.name = "Presentation"
	pose.z_index = 5
	body.add_child(pose)
	session.room.add_child(body)
	if reaction == null: reaction = Reaction.new()
	reaction.stride = stride
	# Leaves pass bullets and sight. The solid risers still screen a jump.
	for node in session.room.get_children():
		if node is StaticBody2D and node.is_in_group(&"one_way_platform"):
			reaction.leaves.append(node.get_rid())
	for strip: Dictionary in session.room.spike_strips:
		reaction.thorns.append(FixedWorldProvider.rect(strip.bounds))
	reaction.pose = pose
	pose.reaction = reaction
	session.policy.bind_damageable(StringName(id),actor.damageable,actor.health)
	actor.bind_encounter(session.controller,session.policy,session.lifetime,StringName(id),[],reaction)
	reaction.forward_hit = actor.damageable.damage_sink
	actor.damageable.damage_sink = reaction.receive
	if saved.has("health"): actor.restore_instance_health(saved.health)
	if not saved.is_empty(): reaction.restore_region_state(saved)
	session.room.enemies[id] = actor
	# A defeat still gets a cycle receipt. Only the cache issues gold.
	session.content_enemy_gold[id] = 0
	actor.defeated.connect(session._defeated.bind(id))
	if actor.health.terminal:
		pose.hide()
		return actor
	var contact := DemoContactEmitter.attach(body,session.policy,session.controller,
		StringName(id+":contact"),DamageRequest.Kind.MONSTER,actor.definition.collision_size * .5)
	contact.contact_test_provider = reaction.touching
	actor.defeated.connect(func(_fallen: EnemyActor) -> void:
		contact.enabled = false
		pose.hide())
	session.controller.jump_ability.accepted_jump.connect(reaction.observe_jump)
	return actor


class Reaction extends EnemyAttackBehavior:
	const CROUCH := 5.0 / 60.0
	const HIGH_TIME := .80
	const HIGH_PEAK := 230.0
	const KICK_TIME := .54
	const KICK_PEAK := 94.0
	var stride: float
	var pose: Pose
	var forward_hit: Callable
	var leaves: Array[RID] = []
	var thorns: Array[Rect2] = []
	var watching := false
	var blocked_hits := {}
	var last_jump := -1

	func clear_to(point: Vector2, sight := false) -> bool:
		var body := actor.motor
		var exclude: Array[RID] = [body.get_rid(),controller.motor.get_rid()]
		if sight: exclude.append_array(leaves)
		var ray := PhysicsRayQueryParameters2D.create(body.global_position,point,1,exclude)
		return body.get_world_2d().direct_space_state.intersect_ray(ray).is_empty()

	func touching(center: Vector2, previous: Vector2, point: Vector2, half: Vector2) -> bool:
		var extent := actor.definition.collision_size * .5 + half
		var relative := point - center
		# No imaginary sweep on a relocation or for the separate guard drone.
		if point != controller.motor.global_position or previous.distance_to(relative) > 48:
			previous = relative
		return DemoContactEmitter.segment_intersects_bounds(previous,relative,Rect2(-extent,2*extent)) and clear_to(point)

	func notices(at: Vector2) -> bool:
		return actor.motor.global_position.distance_to(at) <= actor.definition.activation_range and clear_to(at,true)

	func observe_jump(_kind: StringName, serial: int, center: Vector2) -> void:
		if serial <= last_jump: return
		last_jump = serial
		if state != &"idle" or not _active() or not notices(center): return
		attack_origin = actor.motor.global_position
		attack_goal = attack_origin
		locked_direction = Vector2.UP
		_set_state(&"telegraph")
		pose.queue_redraw()

	func receive(context: Dictionary) -> bool:
		var event := str(context.event_id)
		if blocked_hits.has(event) or not _active(): return false
		if state == &"attack": return forward_hit.call(context)
		# Immunity consumes this event, including a retry after takeoff. Don't
		# submit it or award an accepted-hit refill for a deflection.
		blocked_hits[event] = true
		if pose.art: pose.art.deflect(context)
		if state == &"telegraph" and kicking(): return false
		attack_origin = actor.motor.global_position
		var direction: Vector2 = context.get("hit_direction",Vector2.ZERO)
		var side := signf(direction.x)
		if side == 0: side = signf(attack_origin.x-controller.motor.global_position.x)
		if side == 0: side = -actor.brain.direction
		locked_direction = Vector2(side,0)
		attack_goal = landing()
		_set_state(&"telegraph")
		state_time = 0
		pose.queue_redraw()
		return false

	func kicking() -> bool:
		return locked_direction.x != 0

	# Sweep the actual body along the kick, including the drop beyond a lip.
	# This predicts a cue only. Live collisions decide where the body stops.
	func landing() -> Vector2:
		# The thorn strips hurt players, not enemies. Keep both feet on
		# this bank even after several consecutive ground deflections.
		var distance := stride
		for bed in thorns:
			var gap := bed.position.x-attack_origin.x if locked_direction.x > 0 else attack_origin.x-bed.end.x
			if gap >= 0:
				distance = minf(distance,maxf(0,gap-actor.definition.collision_size.x*.5))
		var at := actor.motor.global_transform
		var hit := KinematicCollision2D.new()
		for i in range(1,17):
			var t := float(i)/16
			var aim := attack_origin + Vector2(locked_direction.x*distance*t,-4*KICK_PEAK*t*(1-t))
			if actor.motor.test_move(at,aim-at.origin,hit):
				at.origin += hit.get_travel()
				break
			at.origin = aim
		for i in 8:
			if actor.motor.test_move(at,Vector2.DOWN*90,hit):
				at.origin += hit.get_travel()
				break
			at.origin += Vector2.DOWN*90
		return at.origin

	func advance(delta: float) -> bool:
		if not _active(): return true
		if state != &"attack": state_time += delta
		if state == &"idle":
			watching = notices(controller.motor.global_position)
			if watching: actor.brain.direction = 1 if controller.motor.global_position.x > actor.motor.global_position.x else -1
		elif state == &"telegraph":
			if state_time >= CROUCH:
				_set_state(&"attack")
				_fly(delta)
		elif state == &"attack":
			_fly(delta)
		elif state_time >= .10:
			_set_state(&"idle")
		pose.queue_redraw()
		return true

	func _fly(delta: float) -> void:
		var body := actor.motor
		var duration := KICK_TIME if kicking() else HIGH_TIME
		var peak := KICK_PEAK if kicking() else HIGH_PEAK
		var t := state_time/duration
		state_time += delta
		var next := state_time/duration
		var dx := (attack_goal.x-attack_origin.x)*(minf(1,next)-minf(1,t))
		var dy := minf(800*delta,4*peak*(next-t)*(next+t-1))
		body.velocity = Vector2(dx,dy)/delta
		if dx != 0: body.move_and_collide(Vector2(dx,0))
		var hit := body.move_and_collide(Vector2(0,dy))
		if hit == null: return
		if dy < 0:
			state_time = duration*.5
		elif hit.get_normal().y < -.6:
			body.stop()
			_set_state(&"recovery")


class Pose extends Node2D:
	const Art = preload("../views/dawn_hopper/hopper.gd")
	var art: Art
	var reaction: Reaction
	var dawn := false

	func use_dawn(enabled: bool) -> void:
		dawn = enabled
		if not art and not reaction.actor.health.terminal:
			art = Art.new()
			art.z_index = z_index
			art.bind(reaction)
			get_parent().add_child(art)
		if art: art.select(enabled)
		queue_redraw()

	func _draw() -> void:
		if dawn: return
		var r := reaction
		var air := r.state == &"attack"
		var coil := r.state == &"telegraph"
		var ink := Color("342535")
		var tone := Color("fd7853") if r.watching else Color("bb695b")
		if coil: tone = Color("ffdc63")
		if air: tone = Color("ffae82")
		if (coil or air) and r.kicking():
			var foot := to_local(r.attack_goal) + Vector2(0,16)
			var lean := sin(r.state_time*28)*4
			for x in [-8,0,8]:
				var root := foot+Vector2(x,0)
				var tip := root+Vector2(lean+x*.45,-10)
				draw_line(root,tip,ink,5)
				draw_line(root,tip,Color("ffe777"),2)
		var face := r.actor.brain.direction
		var y := 6 if coil or r.state == &"recovery" else (-5 if air else 0)
		var knee := Vector2(-18*face,y-7)
		var foot := Vector2(-10*face,16)
		var joint := Vector2(2*face,y+6)
		if air: knee = Vector2(-14*face,6)
		draw_line(joint,Vector2(10*face,16),ink,3)
		var head := Vector2(7*face,y-6)
		for reach in [4,12]:
			var tip := head+Vector2(reach*face,(-15+reach*.4) if not coil else -6)
			draw_line(head,tip,ink,2)
			draw_circle(tip,2,ink)
		var shell := Rect2(-10 if face > 0 else -13,y-10,23,18)
		draw_rect(shell.grow(2),ink)
		draw_rect(shell,tone)
		draw_polyline(PackedVector2Array([foot,knee,joint]),ink,6)
		draw_polyline(PackedVector2Array([foot,knee,joint]),tone,2)
		var eye := Vector2(6*face,y-4)
		draw_circle(eye,5,Color.WHITE if r.watching or coil else Color("d6b29a"))
		draw_circle(eye+Vector2(2*face,0),2.5,ink)
		if air: draw_rect(Rect2(-6,y+2,12,4),Color.WHITE)
