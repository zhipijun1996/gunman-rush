extends SceneTree
## godot --headless --path production --fixed-fps 60 --script res://tests/tide_wave.gd
## The production controller owns charge, release and damage. Targets are placed
## relative to the actual muzzle, so this also exercises its barrel sweep.
var failures := 0
var checks := 0
var receipts := 0
var room: OrdinaryRoomSession

class Storage extends WorldSaveService:
	func commit(_candidate: Dictionary, _next_revision: int) -> bool: return true
	func load_profile() -> Dictionary: return {"accepted": true, "payload": {}, "revision": 0}

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL tide wave ", message)

func frames(count: int) -> void:
	for i in count: await physics_frame

func fixture(parent: Node, at: Vector2, size: Vector2, enemy := true) -> Damageable:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var target: Damageable
	if enemy:
		target = Damageable.new()
		target.name = "Damageable"
		target.faction = &"enemy"
		target.max_health = 30
		target.actor_id = body.get_instance_id()
		body.add_child(target)
	body.position = at
	parent.add_child(body)
	return target

func flight(axis: Vector2, cover: bool, wave: bool, primary := false) -> void:
	var stage := Node2D.new()
	root.add_child(stage)
	var player := preload("res://game/player/player.tscn").instantiate() as PlayerMotor
	stage.add_child(player)
	player.position = Vector2(640, 350)
	var controller := player.get_node("Controller") as PlayerController
	controller.set_physics_process(false)
	var ability := controller.shoot_ability
	var runtime := ability.behavior()
	runtime.tide_wave_enabled = wave
	runtime.intro_pulse_owned = true
	controller.weapon_damage_committed.connect(func(_p, _s, _r, _session, _epoch): receipts += 1)
	if primary:
		check(ability.try_fire(axis, true), "standard shot accepted")
	else:
		check(runtime.begin(axis, true, true), "skill accepted")
		ability.advance(.26)
		check(ability.get_projectiles().is_empty(), "no early release")
		ability.advance(.03)
	var bullets := ability.get_projectiles()
	check(bullets.size() == 1, "a single real projectile")
	if bullets.is_empty():
		stage.free()
		return
	var shot := bullets[0]
	shot.set_physics_process(false)
	check((shot.tide_wave != null) == (wave and not primary), "opt-in applies only to the earned pulse")
	var muzzle := ability.last_muzzle
	var normal := Vector2(-axis.y, axis.x)
	var near := fixture(stage, muzzle + axis * 105, Vector2(25, 25))
	var second := fixture(stage, muzzle + axis * 164, Vector2(12, 12))
	var wing := fixture(stage, muzzle + axis * 206 + normal * 54, Vector2(8, 8))
	var opposite := fixture(stage, muzzle + axis * 223 - normal * 52, Vector2(8, 8))
	var outside := fixture(stage, muzzle + axis * 202 + normal * 80, Vector2(8, 8))
	var behind := fixture(stage, muzzle - axis * 90, Vector2(14, 14))
	var far := fixture(stage, muzzle + axis * 330, Vector2(12, 12))
	var beyond := fixture(stage, muzzle + axis * 445, Vector2(8, 8))
	if cover:
		fixture(stage, muzzle + axis * 148 + normal * 49, Vector2(8, 55), false)
		fixture(stage, muzzle + axis * 270, Vector2(6, 200), false)
	await frames(2)
	receipts = 0
	for i in 36:
		if shot.spent: break
		shot.advance(1.0/60.0)
		if i == 13 and wave and not primary:
			var front := shot.tide_wave.front
			var span := (front[-1] - front[0]).dot(normal)
			check(span < 95 if cover else is_equal_approx(span, 120.0), "wave opens across aim, solid cover clips one wing")
	check(shot.spent, "ends on a wall, enemy or range cap")
	check(near.health == (29 if primary else 23), "a wide receiver loses HP once")
	check(outside.health == 30 and behind.health == 30 and beyond.health == 30, "outside, behind and beyond range untouched")
	if wave and not primary:
		check(second.health == 23 and opposite.health == 23, "penetrates the first receiver and catches the exposed wing")
		check(wing.health == (30 if cover else 23), "no regrowth behind partial cover")
		check(far.health == (30 if cover else 23), "centre cannot cross a solid wall")
		check(receipts == (3 if cover else 5), "one committed damage receipt per target")
	else:
		check(second.health == 30 and wing.health == 30 and opposite.health == 30 and receipts == 1, "normal and campaign shots stay narrow")
	stage.free()

func touch(index: int, location: Vector2, down: bool) -> void:
	var edge := InputEventScreenTouch.new()
	edge.index = index
	edge.position = location
	edge.pressed = down
	root.push_input(edge, true)

func drag(index: int, start: Vector2, end: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.relative = end - start
	event.position = end
	root.push_input(event, true)

func controls() -> void:
	room = OrdinaryRoomSession.new()
	root.add_child(room)
	var catalog := WorldContentCatalog.new()
	var loaded := catalog.load_locked()
	check(loaded.ok, "catalog opens")
	var doc := preload("system_room_fixture.gd").flat("G23")
	var error := room.open(doc, Storage.new(), null, catalog)
	check(error.is_empty(), "flat session opens")
	if not error.is_empty(): return
	var controller := room.controller
	var runtime := controller.shoot_ability.behavior()
	check(not runtime.tide_wave_enabled, "default session does not opt in")
	runtime.tide_wave_enabled = true
	check(runtime.skill_definition() == null, "switch alone grants nothing")
	var state := room.state.candidate()
	state.flags.append("intro_active_skill")
	check(room.state.commit(state, room.state.revision), "progress grants the real pulse")
	room.player.reset_at(Vector2(910,585))
	var ui := room.touch_controls
	ui.set_enabled(true)
	await frames(8)
	var emissions: Array[Vector2] = []
	controller.shoot_ability.shot_fired.connect(func(axis: Vector2, _shot: int): emissions.append(axis))
	var aim := ui.right_center
	var end := aim + Vector2.LEFT * ui.radius
	touch(1, aim, true)
	drag(1, aim, end)
	touch(2, ui.skill_center, true)
	touch(2, ui.skill_center, false)
	await frames(3)
	check(runtime.phase == &"intro_pulse" and runtime.direction.is_equal_approx(Vector2.LEFT), "touch skill locks left before release")
	drag(1, end, aim)
	var upper := aim + Vector2.UP * ui.radius
	drag(1, aim, upper)
	check(controller.router.aim_direction.is_equal_approx(Vector2.UP) and runtime.direction.is_equal_approx(Vector2.LEFT), "drag updates the live aim without steering the locked cast")
	await frames(19)
	var shots := controller.shoot_ability.get_projectiles()
	check(shots.size() == 1 and shots[0].tide_wave != null and shots[0].direction.is_equal_approx(Vector2.LEFT), "floor does not swallow a real horizontal cast")
	check(room.player.position.x > 910, "left cast recoils right")
	check(runtime.skill_cooldown > 0, "skill cooling down with the same finger held")
	for i in 2:
		touch(2, ui.skill_center, true)
		touch(2, ui.skill_center, false)
		await frames(3)
	await frames(122)
	check(emissions.size() == 1 and runtime.phase == &"idle" and runtime.skill_cooldown == 0, "cooldown taps neither fire nor queue another cast")
	var right := aim + Vector2.RIGHT * ui.radius
	drag(1, upper, right)
	check(controller.router.aim_direction.is_equal_approx(Vector2.RIGHT), "same thumb can retarget after cooldown")
	var start_x := room.player.position.x
	touch(2, ui.skill_center, true)
	touch(2, ui.skill_center, false)
	await frames(22)
	check(emissions == [Vector2.LEFT, Vector2.RIGHT], "the second wave follows the new direction")
	check(room.player.position.x < start_x, "right cast recoils left")
	drag(1, right, aim)
	drag(1, aim, upper)
	touch(1, upper, false)
	await frames(110)
	check(emissions.size() == 2, "crossing the deadzone and lifting the held stick never adds a primary")
	emissions.clear()
	touch(1, aim, true)
	drag(1, aim, upper)
	touch(1, upper, false)
	await frames(18)
	check(emissions == [Vector2.UP], "a new touch can still fire the ordinary shot")
	touch(2, ui.skill_center, true)
	touch(2, ui.skill_center, false)
	await frames(3)
	check(runtime.phase == &"intro_pulse" and runtime.direction.is_equal_approx(Vector2.RIGHT), "un-aimed skill follows player facing, not stale aim")
	paused = true
	await frames(2)
	paused = false
	await frames(120)
	check(emissions.size() == 1 and runtime.phase == &"idle", "pause interrupts the pending charge")
	controller.router.set_jump_held(&"touch", true)
	await frames(4)
	check(not room.player.is_on_floor(), "jump with the formal controller")
	end = aim + Vector2(1, -1).normalized() * ui.radius
	touch(1, aim, true)
	drag(1, aim, end)
	touch(2, ui.skill_center, true)
	touch(2, ui.skill_center, false)
	touch(1, end, false)
	await frames(21)
	controller.router.set_jump_held(&"touch", false)
	shots = controller.shoot_ability.get_projectiles()
	check(shots.size() == 1 and shots[0].fired_airborne and shots[0].direction.is_equal_approx(Vector2(1,-1).normalized()), "same-frame lift keeps diagonal air aim")
	check(room.player.recoil_velocity.x < 0 and room.player.recoil_velocity.y > 0, "diagonal air cast recoils opposite the wave")
	await frames(110)
	check(room.player.is_on_floor() and controller.action_resources.shot_charges == 1, "landing restores the air action")
	controller.router.request_action(&"weapon_skill", Vector2.UP)
	await frames(3)
	var hit := DamageRequest.new()
	hit.event_id = &"tide_hurt"
	hit.source_id = &"test"
	hit.target_id = &"player"
	hit.kind = DamageRequest.Kind.MONSTER
	hit.amount = 1
	hit.token = room.lifetime.token()
	hit.actor_epoch = room.lifetime.actor_epoch
	hit.health_epoch = controller.actor_resources.health.epoch
	room.policy.submit(hit)
	room.policy.resolve_batch()
	check(runtime.phase == &"idle", "damage interrupts the charge")
	await frames(122)
	check(emissions.size() == 2, "interrupted charge did not fire")
	controller.router.request_action(&"weapon_skill", Vector2.UP)
	await frames(3)
	check(runtime.phase == &"intro_pulse", "skill available again")
	controller.die()
	check(runtime.phase == &"idle" and controller.shoot_ability.get_projectiles().is_empty(), "death cancels the charge")
	await room.audio_service.shutdown()
	room.free()

func run() -> void:
	await flight(Vector2.RIGHT, false, true)
	await flight(Vector2.LEFT, true, true)
	await flight(Vector2(1,-1).normalized(), false, true)
	await flight(Vector2.RIGHT, false, false)
	await flight(Vector2.RIGHT, false, true, true)
	await controls()
	print("TIDE WAVE checks=", checks, " failures=", failures)
	quit(1 if failures else 0)
