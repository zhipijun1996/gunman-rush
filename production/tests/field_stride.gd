extends "res://tests/plains_route_driver.gd"
## Interrupt the stick while the previous room is locked but before the
## destination owns input. Use the real viewport, including cancellation.
func _initialize() -> void:
	run.call_deferred()

func expect(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL STRIDE ", message)

func key(right: int, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = right
	event.pressed = down
	root.push_input(event,true)

func probe(mode: String) -> void:
	host.enter_room("P06","d006")
	await ticks(16)
	var right := int(host.active.controller.router.profile.values.keyboard.right[0])
	var aim: Vector2 = touch.controls.right_center
	if mode.begins_with("key"):
		key(right,true)
	else:
		touch.finger(touch.AIM,aim,true)
		touch.drag(touch.AIM,aim+Vector2.UP*touch.controls.radius)
		touch.move(1)
	for i in 100:
		await physics_frame
		if host.crossing: break
	expect(host.crossing,mode+" reached seam")
	if not host.crossing: return
	match mode:
		"lift": touch.move(0)
		"key_up": key(right,false)
		"cancel":
			var event := InputEventScreenTouch.new()
			event.index = touch.MOVE
			event.canceled = true
			root.push_input(event,true)
		"reverse": touch.move(-1)
		"blur": host.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
		"reuse":
			touch.move(0)
			touch.move(1)
	for i in 150:
		await physics_frame
		if not host.crossing: break
	var s := host.active
	expect(not host.crossing and s.room.room_id == "P07" and s.player.is_on_floor(),mode+" grounded in P07")
	var dir := -1 if mode == "reverse" else (1 if mode == "key_hold" else 0)
	expect(signf(s.controller.router.axis)==dir,mode+" restores only horizontal intent")
	var shots: Array[int] = []
	s.controller.shoot_ability.shot_fired.connect(func(_d: Vector2,n: int): shots.append(n))
	touch.finger(touch.AIM,aim,false)
	var feet := s.player.position
	await ticks(2)
	touch.finger(touch.MOVE,touch.controls.left_center,false)
	key(right,false)
	await ticks(8)
	expect(shots.is_empty() and s.controller.router.axis==0 and host.active==s,mode+" no shot or rebound")
	var dx := s.player.position.x-feet.x
	expect(absf(dx)<1 if dir==0 else dx*dir>1,mode+" short movement matches intent")

func run() -> void:
	await start_host()
	if not await preload("res://tests/plains_start_input.gd").take_ground_gun(host):
		quit(1)
		return
	for mode in ["lift","cancel","blur","reuse","reverse","key_hold","key_up"]:
		await probe(mode)
	await stop_host()
	print("FIELD STRIDE checks=", checks, " failures=",failures)
	quit(1 if failures else 0)
