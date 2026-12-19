extends RefCounted
## "x" and "jump" are held for n physics ticks. "fire" and "use" are edges.
## A string target requests the direction to a living actor at the edge.
var touch := preload("res://tests/plains_touch_driver.gd").new()
var session: OrdinaryRoomSession
var previous := 0.0
var jumping := false

func direction(target: Variant) -> Vector2:
	if target is Array: return Vector2(target[0],target[1]).normalized()
	if target is Vector2: return target.normalized()
	var at := session.player.position
	var best := Vector2.INF
	for id: String in session.room.enemies:
		var enemy: EnemyActor = session.room.enemies[id]
		if enemy.health.terminal or (id != target and target != "nearest"): continue
		if at.distance_squared_to(enemy.motor.position) < at.distance_squared_to(best):
			best = enemy.motor.position
	return at.direction_to(best) if best.is_finite() else Vector2.ZERO

func apply(s: OrdinaryRoomSession, device: String, step: Dictionary, age: int) -> Dictionary:
	if not is_instance_valid(session) or session != s:
		session = s
		previous = 0
		jumping = false
		if device == "touch": touch.attach(s)
	var x := clampf(step.get("x",0),-1,1)
	var jump := bool(step.get("jump",false))
	var use := age == 0 and bool(step.get("use",false))
	var every := int(step.get("every",0))
	var aim := Vector2.ZERO
	if step.has("fire") and (age == 0 or (every > 0 and age % every == 0)):
		aim = direction(step.fire)
	match device:
		"touch":
			if use: touch.interact()
			touch.move(x)
			if jumping != jump: touch.jump(jump)
			if aim != Vector2.ZERO: touch.fire(aim)
		"pad":
			axis(JOY_AXIS_LEFT_X,x)
			if jumping != jump: button(JOY_BUTTON_A,jump)
			if use:
				axis(JOY_AXIS_LEFT_Y,-1)
				axis(JOY_AXIS_LEFT_Y,0)
			if aim != Vector2.ZERO:
				axis(JOY_AXIS_RIGHT_X,aim.x)
				axis(JOY_AXIS_RIGHT_Y,aim.y)
				button(JOY_BUTTON_RIGHT_SHOULDER,true)
				button(JOY_BUTTON_RIGHT_SHOULDER,false)
				axis(JOY_AXIS_RIGHT_X,0)
				axis(JOY_AXIS_RIGHT_Y,0)
		"keyboard":
			if (x < 0) != (previous < 0): key(KEY_A,x < 0)
			if (x > 0) != (previous > 0): key(KEY_D,x > 0)
			if jump != jumping: key(KEY_SPACE,jump)
			if use:
				key(KEY_W,true)
				key(KEY_W,false)
			if aim != Vector2.ZERO:
				var p := s.player.get_global_transform_with_canvas().origin + aim*200
				for down in [true,false]:
					var event := InputEventMouseButton.new()
					event.position = p
					event.pressed = down
					event.button_index = MOUSE_BUTTON_LEFT
					s.get_viewport().push_input(event,true)
	previous = x
	jumping = jump
	return {"device":device,"x":x,"jump":jump,"use":use,"fire":[aim.x,aim.y] if aim != Vector2.ZERO else null}

func inject(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	inject(event)

func axis(index: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = index
	event.axis_value = value
	inject(event)

func button(index: JoyButton, down: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = index
	event.pressed = down
	inject(event)
