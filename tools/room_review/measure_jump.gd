extends SceneTree
## Sample the shipping player's feet on an unobstructed descent. Run at 60 physics ticks.
## Room authors still have to test the actual lip, collision, next foothold and retry.
const FLOOR_Y := 880.0
const EDGE_X := 800.0
const HEIGHTS := [-128, -64, 0, 64, 96, 128, 160, 192, 224, 256]
const SHOT_FRAMES := [1, 6, 12, 18, 24, 30, 36, 42]
const ANGLES := [0, 15, 30, 45, 60, 75, 90]
const Touch := preload("res://tests/plains_touch_driver.gd")
const Fixture := preload("res://tests/system_room_fixture.gd")
var room := OrdinaryRoomSession.new()
var fingers := Touch.new()
var fired := 0
var error := ""
var best := {}

func _initialize() -> void:
	run.call_deferred()

func tick(count: int) -> void:
	for i in count:
		await physics_frame

func trial(running: bool, delay: int, degrees: int) -> void:
	var body := room.player
	var half_height := (body.get_node("CollisionShape2D").shape as RectangleShape2D).size.y * 0.5
	fingers.move(0)
	fingers.jump(false)
	body.reset_at(Vector2(EDGE_X - (160 if running else 3), FLOOR_Y - half_height))
	await tick(60)
	if running:
		fingers.move(1)
		for frame in 90:
			if body.position.x >= EDGE_X - 4:
				break
			await physics_frame
	if not body.is_on_floor() or absf(body.position.x - EDGE_X) > 8:
		error = "invalid takeoff support"
		return
	var start := body.position
	var previous := start
	var before := fired
	var maximum_height := 0.0
	var descent := {}
	fingers.move(1)
	fingers.jump(true)
	for frame in 120:
		if frame == delay:
			var angle := deg_to_rad(degrees)
			fingers.fire(Vector2(-sin(angle), cos(angle)))
		await physics_frame
		var pos := body.position
		maximum_height = maxf(maximum_height, start.y - pos.y)
		if pos.y > previous.y:
			for height: int in HEIGHTS:
				var line := start.y - float(height)
				if previous.y <= line and pos.y >= line:
					var x := lerpf(previous.x, pos.x, (line - previous.y) / (pos.y - previous.y))
					descent[height] = maxf(float(descent.get(height, 0.0)), x - start.x)
		previous = pos
		if pos.y > start.y + 144:
			break
	fingers.move(0)
	fingers.jump(false)
	if maximum_height < 10 or fired - before != (1 if delay >= 0 else 0):
		error = "jump or shot was not executed"
		return
	var group := ("run" if running else "stand") + (" + sidearm" if delay >= 0 else " + jump")
	if not best.has(group):
		best[group] = {}
	descent["apex"] = maximum_height
	for key: Variant in descent:
		var old: Dictionary = best[group].get(str(key), {})
		if old.is_empty() or descent[key] > old.wu:
			best[group][str(key)] = {
				"wu": snappedf(descent[key], 0.1),
				"shot_frame": delay,
				"degrees_from_down": degrees
			}

func run() -> void:
	var doc := Fixture.flat("G12", Vector2i(2600, 1600), int(FLOOR_Y))
	doc.entities.floor.properties.rect[2] = EDGE_X
	root.add_child(room)
	error = room.open(doc)
	if error.is_empty():
		var state := room.state.candidate()
		if "gun" not in state.flags:
			state.flags.append("gun")
		if not room.state.commit(state, room.state.revision):
			error = "initial sidearm grant failed"
	if error.is_empty():
		fingers.attach(room)
		room.controller.shoot_ability.shot_fired.connect(func(_aim: Vector2, _packet: int) -> void: fired += 1)
		for running: bool in [false,true]:
			await trial(running, -1, 0)
			for delay: int in SHOT_FRAMES:
				for angle: int in ANGLES:
					if not error.is_empty():
						break
					await trial(running, delay, angle)
				if not error.is_empty():
					break
			if not error.is_empty():
				break
	if error.is_empty():
		print("JUMP SAMPLE ", JSON.stringify({"physics_hz": Engine.physics_ticks_per_second, "foot_center": best}))
	else:
		printerr("FAIL jump sample ", error)
	if room.audio_service != null:
		await room.audio_service.shutdown()
	room.free()
	quit(0 if error.is_empty() else 1)
