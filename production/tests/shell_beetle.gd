extends SceneTree
## Defensive species regression. Real controller, physical shell and independent
## translated/mirrored placements. No world or P06 save required.
const PATH := [[120,0],[158,96],[240,96],[288,260]]
const Config = preload("res://game/enemies/species/shell_beetle_definition.gd")
var checks := 0
var failures := 0
var allowed := false
var commits := 0
var cues: Array[StringName] = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL shell_beetle ",label)

func ticks(count: int) -> void:
	for i in count: await physics_frame

func remember() -> bool:
	if allowed: commits += 1
	return allowed

func shoot(actor: EnemyActor, id: String, y: float, damage := 5.0) -> bool:
	return actor.damageable.receive_damage({
		"event_id":id, "amount":damage, "target_actor_id":actor.damageable.actor_id,
		"target_epoch":actor.damageable.damage_epoch, "source_faction":&"player",
		"hit_point":actor.motor.global_position + Vector2(22,y), "hit_direction":Vector2.LEFT
	})

func run() -> void:
	for invalid: Variant in [null,[],[[1,0],[2,1],[-3,1],[4,2]],[[1,0],[2,1],[3,2],[4,3]],
			[[1,0],[2,0],[3,0],[4,1]],[[1,0],[2,1],[3,1],[4,INF]]]:
		check(not Config.valid_escape_path(invalid),"reject malformed, level or reversing leap")
	var player: PlayerMotor = preload("res://game/player/player.tscn").instantiate()
	var controller: PlayerController = player.get_node("Controller")
	root.add_child(player)
	var hp := controller.actor_resources.health.current
	var scope := DemoLifetime.new()
	var body := EnemyFactory.create_for_behavior(&"shell_beetle")
	var home := Vector2(320,240)
	body.position = home
	root.add_child(body)
	var actor: EnemyActor = body.get_node("Actor")
	var policy := FrameDamagePolicy.new()
	policy.lifetime = scope
	root.add_child(policy)
	policy.register_target(&"player",controller.actor_resources.health,true)
	actor.bind_encounter(controller,policy,scope,&"trial",[])
	var b = actor.attack_behavior
	var shell: StaticBody2D = body.get_node("Shell")
	b.cue.connect(func(event: StringName): cues.append(event))
	check(b.configure_escape(PATH,false,remember) and b.facing == 1,"rightward path")
	check(not body.is_in_group("grapple_target") and body.collision_layer == 4 and shell.collision_layer == 1,"shell and shot receiver are separate")
	check(not actor.damageable.can_receive_effects() and not actor.damageable.receive_damage({
		"event_id":"test", "amount":1, "target_actor_id":body.get_instance_id(),
		"target_epoch":actor.damageable.damage_epoch, "source_faction":&"player"
	}) and not actor.health.terminal,"packet without an impact point and status are rejected")
	player.reset_at(home - Vector2(0,64))
	await ticks(15)
	check(player.is_on_floor() and absf(player.position.y - home.y + 60) < 1,"usable back during blocked write")
	check(b.state == &"watch" and cues == [&"reset"],"rejected alarm stays quiet")
	allowed = true
	await ticks(3)
	check(b.state == &"rear" and commits == 1,"retry once")
	controller.active = false
	var timer: float = b.clock
	await ticks(48)
	check(b.clock == timer and b.state == &"rear","inactive controller freezes escape")
	controller.active = true
	await ticks(65)
	check(b.pinned and body.position == home and cues.count(&"pin") == 1,"rider keeps the ground still")
	controller.router.set_jump_held(&"trial",true)
	await ticks(10)
	check(player.position.y < home.y - 90 and body.position.x > home.x,"controller jumps from the shell, runner released")
	controller.router.set_jump_held(&"trial",false)
	# Mid-descent, the player will clear the previous ridge on the next
	# step, but only catch the moving ridge one step later. A false landing
	# would grant an early jump and emit the controller's landing effects.
	for i in 100:
		if b.state == &"drop": break
		await physics_frame
	await ticks(8)
	var landings := []
	controller.landed.connect(func(): landings.append(player.position.y))
	player.reset_at(body.position - Vector2(0,68.66))
	player.normal_velocity.y = 606.67
	await physics_frame
	check(b.state == &"drop" and not player.grounded_contact() and landings.is_empty() and player.normal_velocity.y > 606.67,
		"crossing the previous ridge position does not land or stop the fall")
	await physics_frame
	check(b.state == &"drop" and player.grounded_contact() and landings.size() == 1 and absf(body.position.y - player.position.y - 60) < 0.2,
		"landing and the current descending ridge coincide")
	await ticks(30)
	check(b.state == &"rest" and body.position == home + Vector2(288,260),"two descents settle precisely")
	check(cues.count(&"land") == 1 and cues.count(&"rest") == 1 and commits == 1,"single landing pair and memory")
	player.reset_at(body.position - Vector2(0,64))
	await ticks(14)
	check(shell.is_in_group(&"one_way_platform") and player.is_on_floor() and controller.actor_resources.health.current == hp,"stone supports without harm")
	cues.clear()
	var mirrored: Array = PATH.map(func(row: Array): return [-row[0],row[1]])
	check(b.configure_escape(mirrored,true,remember) and b.facing == -1 and body.position == home + Vector2(-288,260),"remembered mirrored placement")
	check(cues == [&"reset"] and commits == 1,"no replay on restore")
	b.reset()
	check(body.position == home and not shell.is_in_group(&"one_way_platform"),"explicit fresh reset")
	player.reset_at(home - Vector2(0,64))
	await ticks(8)
	check(not shoot(actor,"guard",-33) and not shoot(actor,"guard",-16) and cues.count(&"block") == 1, "one armour cue, no replay")
	check(shoot(actor,"body",-16) and actor.health.current == 4 and b.tucked_left > 0,"body withdraws")
	check(not shoot(actor,"tucked",-16) and cues.count(&"block") == 2,"closed armour")
	actor.apply_skill_impact(Vector2.RIGHT,0.5,0.7,400,0.1)
	await ticks(80)
	check(body.position == home, "weapon skill cannot move the perch")
	check(b.tucked_left == 0 and cues.count(&"peek") == 1 and cues.count(&"emerge") == 1,"single recovery")
	check(shoot(actor,"finish",-16) and actor.health.terminal and b.state == &"empty","empty shell")
	player.reset_at(home - Vector2(200,90))
	await ticks(130)
	check(body.position == home + Vector2(-288,260) and shell.is_in_group(&"one_way_platform"),"disabled actor still delivers empty shell")
	# Simultaneous restore and defeat must not replay or revoke the route.
	actor.reset()
	cues.clear()
	b.bind_memory(false,remember,true,remember)
	check(actor.health.terminal and b.state == &"empty" and cues == [&"reset"],"empty restore is silent")
	check(body.position == home + Vector2(-288,260),"empty receipt implies the low landing")
	player.reset_at(body.position - Vector2(0,64))
	await ticks(14)
	check(player.grounded_contact() and controller.actor_resources.health.current == hp,"returned shell bears weight")

	actor.reset()
	b.bind_memory(false,remember,false,remember)
	allowed = false
	check(not shoot(actor,"failed",-16,9) and actor.health.current == 9 and b.state == &"watch","failed death receipt leaves HP and perch intact")
	allowed = true
	var prior := commits
	check(shoot(actor,"accepted",-16,9) and commits == prior + 1,"retry before alarm records death once")
	check(not shoot(actor,"replay",-16,9) and commits == prior + 1,"no repeat from empty shell")
	player.reset_at(home + Vector2(200,0))
	await ticks(110)
	check(body.position == home + Vector2(-288,260),"early kill reaches bottom")

	for phase: StringName in [&"hop", &"drop"]:
		actor.reset()
		b.reset()
		player.reset_at(home + Vector2(100,0))
		for i in 160:
			if b.state == phase: break
			await physics_frame
		await ticks(5)
		check(b.state == phase and shoot(actor,"in-flight",-15,9),"hit during " + phase)
		var height := body.position.y
		await ticks(1)
		check(body.position.y > height and not actor.is_physics_processing(),"empty shell continues falling during " + phase)
		await ticks(100)
		check(b.state == &"empty" and body.position == home + Vector2(-288,260),"no suspended corpse after " + phase)

	actor.reset()
	b.bind_memory(true,remember)
	player.reset_at(body.position - Vector2(0,18))
	await ticks(12)
	check(controller.actor_resources.health.current == hp and not &"contact" in cues,"spawn overlap safe until clear")
	player.reset_at(body.position - Vector2(0,64))
	await ticks(14)
	check(player.request_drop_through(),"live shell allows deliberate descent")
	await ticks(14)
	check(controller.actor_resources.health.current == hp - 1 and cues.count(&"contact") == 1,"one committed belly contact")
	prior = commits
	b.reset()
	scope.end()
	player.reset_at(home - Vector2(0,64))
	await ticks(6)
	check(b.state == &"watch" and commits == prior and not shoot(actor,"expired",-16),"expired encounter cannot engage")
	print("SHELL BEETLE failures=", failures, " checks=", checks)
	quit(1 if failures else 0)
