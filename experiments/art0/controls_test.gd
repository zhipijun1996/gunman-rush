extends SceneTree
## Run against human mode with --script res://art0/controls_test.gd.
var failures := 0
var shots := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", message)

func key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = down
	root.push_input(e, true)

func finger(id: int, pos: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = id
	e.position = pos
	e.pressed = down
	root.push_input(e,true)

func drag(id: int, start: Vector2, end: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = id
	e.position = end
	e.relative = end - start
	root.push_input(e,true)

func click(point: Vector2) -> void:
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.position = point
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		root.push_input(e,true)

func tap(box: Rect2) -> void:
	finger(4,box.get_center(),true)
	finger(4,box.get_center(),false)

func run() -> void:
	var scene = load("res://art0/main.tscn").instantiate()
	root.add_child(scene)
	for i in 6: await physics_frame
	var controls = scene.controls
	var touch: RoomTouchControls = controls.touch
	var router: InputRouter = scene.actor.router
	scene.actor.shoot_ability.shot_fired.connect(func(_d, _i): shots += 1)
	click(controls.buttons[1].get_center())
	check(scene.port == 2, "select via mouse")
	for i in 4: await physics_frame
	check(shots == 0, "no shot after HUD click")
	click(Vector2(180,300))
	for i in 3: await physics_frame
	check(shots == 1, "fire via mouse")
	key(KEY_R,true)
	key(KEY_R,false)
	for i in 4: await physics_frame
	key(KEY_D,true)
	for i in 45: await physics_frame
	key(KEY_D,false)
	check(scene.exit_id == 2 and not scene.actor.active, "exit through 2")
	key(KEY_1,true)
	key(KEY_1,false)
	key(KEY_TAB,true)
	key(KEY_TAB,false)
	check(scene.port == 1 and scene.exit_id == 0 and scene.unlocked, "keyboard restart and W/H")
	for i in 4: await physics_frame
	tap(controls.buttons[4])
	check(not scene.unlocked and touch.visible, "disable W/H by touch")
	var start := touch.left_center
	finger(0,start,true)
	drag(0,start,start + Vector2.LEFT * touch.radius)
	check(router.sample_axes() < -.9,"touch move")
	var y: float = scene.player.position.y
	finger(1,touch.jump_center,true)
	for i in 6: await physics_frame
	check(scene.player.position.y < y - 20, "touch jump")
	finger(1,touch.jump_center,false)
	var aim := touch.right_center
	finger(2,aim,true)
	drag(2,aim,aim + Vector2.DOWN * 72)
	check(router.aim_engaged and router.aim_direction.y > .98,"touch aim")
	finger(2,aim + Vector2.DOWN * 72,false)
	for i in 3: await physics_frame
	check(shots == 2, "touch shot")
	tap(controls.buttons[5])
	drag(0,start,start + Vector2.LEFT * touch.radius)
	finger(0,start,false)
	check(router.sample_axes() == 0 and scene.port == 1, "restart clears captures")
	for i in 5: await physics_frame
	finger(0,start,true)
	drag(0,start,start + Vector2.DOWN * touch.radius)
	finger(1,touch.jump_center,true)
	for i in 3: await physics_frame
	finger(0,start,false)
	finger(1,touch.jump_center,false)
	for i in 27: await physics_frame
	check(scene.exit_id == 1 and not touch.visible, "down+jump exits through 1 and hides sticks")
	tap(controls.buttons[2])
	check(scene.port == 3 and scene.unlocked, "entry 3 auto-grant")
	tap(controls.buttons[3])
	check(scene.port == 4 and scene.unlocked, "entry 4 auto-grant")
	for i in 5: await physics_frame
	var hook := touch.hook_center
	finger(3,hook,true)
	drag(3,hook,hook + Vector2(60,-25))
	check(router.aim_engaged and router.aim_mode == &"grapple", "touch hook")
	finger(3,hook + Vector2(60,-25),false)
	for i in 3: await physics_frame
	check(scene.actor.traversal.busy(), "hook accepted")
	print("ART0 controls failures=", failures)
	quit(1 if failures else 0)
