extends SceneTree
## Neutral-species regression. Real controller, physical shell and independent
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
	actor.bind_encounter(controller,null,scope,&"trial",[])
	var b = actor.attack_behavior
	var shell: StaticBody2D = body.get_node("Shell")
	b.cue.connect(func(event: StringName): cues.append(event))
	check(b.configure_escape(PATH,false,remember) and b.facing == 1,"rightward path")
	check(not body.is_in_group("grapple_target") and body.collision_layer == 0 and shell.collision_layer == 1,"only the shell is collidable")
	check(not actor.damageable.can_receive_effects() and not actor.damageable.receive_damage({
		"event_id":"test", "amount":1, "target_actor_id":body.get_instance_id(),
		"target_epoch":actor.damageable.damage_epoch, "source_faction":&"player"
	}) and not actor.health.terminal,"no damage, status or death")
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
	scope.end()
	player.reset_at(home - Vector2(0,64))
	await ticks(6)
	check(b.state == &"watch" and commits == 1,"expired encounter cannot engage")
	print("SHELL BEETLE failures=", failures, " checks=", checks)
	quit(1 if failures else 0)
