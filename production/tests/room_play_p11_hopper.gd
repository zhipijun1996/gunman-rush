extends SceneTree
## Real room ledger, motor, swept rounds and contact. Put a stepped test bank
## outside the authored shell so these cases do not depend on P11 tuning.
const Hopper = preload("res://game/room_play/stage/p11_hopper.gd")
const EDGE := Vector2(-6000,-4000)
var visit: OrdinaryRoomSession
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, label: String) -> void:
	if condition: return
	failures += 1
	push_error(label)

func enter(id: String, edge: String) -> bool:
	var prior := visit
	visit = OrdinaryRoomSession.new()
	root.add_child(visit)
	var error := visit.open_content(id,"res://config/imported_world/current.lock.json",
		"res://config/imported_world/bindings.json",null,false,prior,edge)
	if not error.is_empty():
		push_error(error)
		quit(1)
		return false
	return true

func solid(x: float, y: float, w: float, h: float) -> StaticBody2D:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(w,h)
	body.position = EDGE + Vector2(x+w*.5,y+h*.5)
	body.add_child(shape)
	visit.room.add_child(body)
	return body

func bank() -> EnemyActor:
	solid(-600,0,632,30)
	solid(32,84,420,30)
	visit.player.reset_at(EDGE + Vector2(-126,-18))
	return Hopper.attach(visit,"test_lip",EDGE)

func shoot(id: int, point: Vector2) -> void:
	var bullet := PlayerProjectile.new()
	bullet.owner_body = visit.player
	bullet.owner_controller = visit.controller
	bullet.owner_id = visit.player.get_instance_id()
	bullet.session_id = visit.controller.session_id
	bullet.direction = Vector2.RIGHT
	bullet.damage = visit.player.tuning.projectile_damage
	bullet.shot_id = id
	bullet.position = point + Vector2(-36,0)
	visit.add_child(bullet)
	bullet.advance(.04)

func run() -> void:
	if not enter("P11","d013"): return
	var lip := bank()
	var far := Hopper.attach(visit,"test_far",EDGE + Vector2(-480,0))
	var wall := solid(-60,-180,12,180)
	for i in 8: await physics_frame
	var jump := visit.controller.jump_ability
	var watch: Hopper.Reaction = lip.attack_behavior
	check(not watch.watching,"wall should block attention")
	check(not watch.touching(lip.motor.global_position,Vector2.ZERO,visit.player.global_position,Vector2(160,20)),"wall blocks even overlapping bounds")
	jump.request_jump()
	check(jump.try_jump(visit.player),"player jump was not accepted")
	check(watch.state == &"idle","jump through wall")
	wall.free()
	for i in 60: await physics_frame
	check(watch.watching and watch.state == &"idle","watch without jumping on player motion")
	jump.request_jump()
	check(jump.try_jump(visit.player),"second jump was not accepted")
	check(watch.state == &"telegraph" and far.attack_behavior.state == &"idle","near vs far jump")
	var start := lip.motor.position
	var peak := 0.0
	for i in 65:
		await physics_frame
		peak = maxf(peak,start.y-lip.motor.position.y)
	check(peak > 220 and watch.state == &"idle" and start.distance_to(lip.motor.position)<1,"high vertical jump and landing")
	shoot(101,lip.motor.position)
	for i in 12: await physics_frame
	check(watch.state == &"attack" and lip.health.current == 5 and lip.motor.position.x > start.x,"ground shot did not deflect")
	check(watch.attack_goal.distance_to(start + Vector2(90,84)) < 1,"kick preview missed lower bank")
	var retry := {"event_id":"%d:%d:101"%[visit.player.get_instance_id(),visit.controller.session_id],
		"amount":5,"target_actor_id":lip.damageable.actor_id,"target_epoch":lip.damageable.damage_epoch}
	check(not lip.damageable.receive_damage(retry),"duplicate deflection became damage")
	var in_flight := lip.motor.position
	check(FixedWorldState.valid_enemy_snapshots(visit.enemy_snapshot()),"bad ordinary snapshot")
	if not enter("P12","d013"): return
	await physics_frame
	if not enter("P11","d013"): return
	lip = bank()
	check(lip.motor.position.distance_to(in_flight)<.1 and lip.attack_behavior.state == &"attack","lost flight on return")
	for i in 55: await physics_frame
	check(lip.motor.position.distance_to(start+Vector2(90,84))<1,"kick did not reach lower bank")
	var health := visit.controller.actor_resources.health
	var before := health.current
	visit.player.reset_at(lip.motor.position)
	for i in 3: await physics_frame
	check(health.current == before-1,"contact did not cost one HP")
	visit.player.reset_at(EDGE+Vector2(210,66))
	for i in 10: await physics_frame
	visit.controller.jump_ability.publish_jump(&"ground",visit.player)
	for i in 16: await physics_frame
	shoot(102,lip.motor.position)
	for i in 4: await physics_frame
	check(lip.health.terminal and not lip.motor.get_node("Presentation").visible,"air hit did not kill")
	check(visit.state.value.enemies.get("test_lip",{}).get("health",-1) == 0,"defeat not committed")
	if not enter("P12","d013"): return
	await physics_frame
	if not enter("P11","d013"): return
	lip = bank()
	check(lip.health.terminal and lip.motor.collision_layer == 0,"dead hopper revived on re-entry")
	visit.free()
	print("P11 hopper failures=",failures)
	quit(1 if failures else 0)
