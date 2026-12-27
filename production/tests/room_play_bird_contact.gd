extends "res://tests/room_play_world_parts.gd"
## Run headless at 60 Hz. Place the player near each encounter, then let the
## real controller, moving birds, exposure clock and batch resolution run.
const Contact = preload("res://game/room_play/library/bird_contact.gd")
var hits: Array[DamageRequest] = []

func _record(results: Array[DamageResult]) -> void:
	for result in results:
		if result.request.target_id == &"player":
			hits.append(result.request)
			print("player ",result.request.event_id," hp ",result.health.current," knock ",s.player.damage_velocity)

func _start_room(id: String, entry: String) -> void:
	await open(id, entry)
	hits.clear()
	s.policy.batch_resolved.connect(_record)
	await frames(45)

func _walk_into(uid: String, side: int, height: float) -> void:
	var actor: EnemyActor = s.room.enemies[uid]
	var before := s.controller.actor_resources.health.current
	var count := hits.size()
	s.player.reset_at(actor.motor.position + Vector2(side * 47, height))
	s.controller.router.set_move_axis(-side)
	for i in 10:
		await physics_frame
		if hits.size() != count: break
	s.controller.router.set_move_axis(0)
	check(hits.size() == count + 1 and hits.back().source_id == uid + ":contact"
		and hits.back().contact and hits.back().kind == DamageRequest.Kind.MONSTER, uid+" body contact")
	check(before - s.controller.actor_resources.health.current == 1 and s.player.damage_velocity.x * side > 0
		and s.player.damage_velocity.y < 0, uid+" one heart and knock away from "+str(side))
	var struck := s.player.position
	await frames(2)
	check((s.player.position.x - struck.x) * side > 0, uid+" actual displacement")
	s.player.reset_at(actor.motor.position + Vector2(-side * 12, -2))
	await frames(2)
	check(hits.size() == count + 1, uid+" immediate re-entry uses the ordinary monster iframe")

func _leave() -> void:
	s.player.reset_at(Vector2(110, 677.7655) if s.room.room_id == "P02" else Vector2(110, 2260))
	await frames(47)

func _near_misses(uid: String) -> void:
	var actor: EnemyActor = s.room.enemies[uid]
	var count := hits.size()
	for offset: Vector2 in [Vector2(36,-5),Vector2(28,-33),Vector2(-34,-2)]:
		s.player.reset_at(actor.motor.position+offset)
		await physics_frame
	check(hits.size() == count,uid+" tail, wing and empty corners are safe")

func _defeat(uid: String) -> void:
	var actor: EnemyActor = s.room.enemies[uid]
	var count := hits.size()
	damage(uid, int(actor.health.current))
	await _leave()
	s.player.reset_at(actor.motor.position)
	await frames(4)
	check(actor.health.terminal and hits.size() == count,uid+" corpse has no contact")
	check(s.state.value.receipts.has("income:enemy:%s/%s:cycle:1" % [s.room.room_id,uid]),uid+" defeat credited")

func _sentry() -> void:
	await _start_room("P02", "left")
	var bird: EnemyActor = s.room.enemies.bell
	var attack := bird.attack_behavior
	s.controller.active = false
	s.player.reset_at(bird.motor.position)
	await frames(2)
	check(hits.is_empty(),"inactive player during transfer")
	s.policy.protect_player()
	s.controller.active = true
	await frames(2)
	check(hits.is_empty(),"ordinary arrival protection")
	await _leave()
	await _near_misses("bell")
	attack.protected_points.append(bird.motor.position)
	s.player.reset_at(bird.motor.position + Vector2(-10,-2))
	await frames(2)
	check(hits.is_empty(),"entry safety circle")
	attack.protected_points.pop_back()
	await _walk_into("bell",-1,-2)
	await _leave()
	await _walk_into("bell",1,-2)
	await _leave()
	s.player.reset_at(bird.motor.position + Vector2(-100,-2))
	await frames(2)
	damage("bell",1)
	check(attack.state == &"ruffled" and attack.interrupted == 1,"accepted nonlethal hit interrupts warning")
	await frames(10)
	await _walk_into("bell",1,-2)
	await _leave()
	s.player.reset_at(bird.motor.position + Vector2(-30,-2))
	for i in 120:
		await physics_frame
		if attack.state == &"telegraph" and attack.state_time + 1./60 >= bird.definition.telegraph_duration: break
	s.controller.router.set_move_axis(1)
	await frames(1)
	s.controller.router.set_move_axis(0)
	check(attack.state == &"attack" and absf(s.player.position.x - bird.motor.position.x) < 26,"walk into body as seed launches")
	check(hits.size() == 4 and hits.back().source_id == &"bell" and not hits.back().contact,
		"muzzle sweep and body share one selected hit")
	await _defeat("bell")

func _dive() -> void:
	await _start_room("P03","p02")
	var west: EnemyActor = s.room.enemies.west
	var attack := west.attack_behavior
	await _near_misses("west")
	await _walk_into("west",-1,-8)
	await _leave()
	await _near_misses("east")
	await _walk_into("east",1,-8)
	await _leave()
	# Let both birds finish the first flight before triggering the west lane.
	await frames(150)
	s.player.reset_at(Vector2(387,2020))
	for i in 90:
		await physics_frame
		if attack.state == &"ready": break
	check(attack.state == &"ready","west warning starts")
	damage("west",1)
	check(attack.state == &"rest" and not attack.bit,"interrupt the warning before the beak commits")
	await _leave()
	await frames(110)
	s.player.reset_at(Vector2(387,2020))
	for i in 120:
		await physics_frame
		if attack.state == &"strike": break
	check(attack.state == &"strike","original warning commits a west strike")
	s.player.reset_at(west.motor.position + Vector2(-21,0))
	await frames(4)
	check(attack.bit and hits.size() == 3 and hits.back().source_id == &"west" and hits.back().contact,
		"swept beak and body select one hit")
	await _leave()
	check(attack.state == &"rest","bird settles on landing")
	await _walk_into("west",-1,6)
	await _defeat("west")
	await _defeat("east")
	check(s.checkpoint(),"checkpoint both defeated finches")
	await _start_room("P03","p02")
	for uid in ["west","east"]:
		var corpse: EnemyActor = s.room.enemies[uid]
		s.player.reset_at(corpse.motor.position)
		await frames(3)
		check(corpse.health.terminal and hits.is_empty(),uid+" restored corpse remains safe")

func run() -> void:
	var half := Vector2(12,18)
	check(Contact._swept_disc(Vector2(-42,0),Vector2(42,0),half,18), "fast relative crossing")
	check(not Contact._swept_disc(Vector2(28,-34),Vector2(29,-33),half,18), "rounded diagonal gap")
	await _sentry()
	await _dive()
	await finish()
