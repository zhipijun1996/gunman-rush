extends Node2D
## Attempt-local wake and pickup. The room host owns profile transitions.
const INK := Color("#172b3a")
const LIGHT := Color("#fff6d6")
const BRASS := Color("#ffbd4a")
const MOSS := Color("#a7efcd")
var session: OrdinaryRoomSession
var ctrl: PlayerController
var body: UnderworldPlayer
var waking := false
var pending := false
var lesson := 0.0
var prompt := false
var gesture_age := 0.0
var guide: PlayerAimGuide
var guide_ticks := 0
var attention := 0.0
var display_side := 1.0

# An unarmed release emits no shot_rejected, and the public activity serial
# also counts jumps. Keep this read-only compatibility adapter local to the
# pickup prompt. Only the player controller consumes the queued actions.
class ReleaseCue extends Node:
	var router: InputRouter
	var item: Node2D

	func _physics_process(_delta: float) -> void:
		if not item.prompt: return
		for action: Dictionary in router._queue:
			if action.type == &"shoot_release":
				item.attention = 0.32
				item.gesture_age = 0.08
				return

func setup(owner_session: OrdinaryRoomSession, point: Vector2, first: bool) -> void:
	session = owner_session
	ctrl = session.controller
	position = point
	z_index = -1
	session.state.value.flags = [] if first else ["p01_awake", "gun"]
	ctrl.shoot_ability.enabled = session.state.has("gun")
	ctrl.router.set_meta(&"world_up_interaction",true)
	var player := ctrl.motor
	player.get_node("CourierVisual").hide()
	player.get_node("PlayerVisualAdapter").process_mode = Node.PROCESS_MODE_DISABLED
	body = PlayerPresentationRuntime.make_body(player,ctrl,"PlayerBody")
	player.add_child(body)
	guide = PlayerAimGuide.new()
	guide.controller = ctrl
	guide.hide()
	player.add_child(guide)
	ctrl.shoot_ability.shot_fired.connect(_on_shot)
	if first:
		var cue := ReleaseCue.new()
		cue.item = self
		cue.router = ctrl.router
		cue.process_physics_priority = -500
		add_child(cue)
		waking = true
		ctrl.router.clear("wake")
		ctrl.active = false
		body.authored_pose.begin_wake(ctrl)
	else:
		hide()
		set_physics_process(false)

func finish_wake(tick: int) -> bool:
	if tick < ceili(PlayerAuthoredPoses.WAKE_SECONDS * Engine.physics_ticks_per_second): return false
	waking = false
	body.authored_pose.clear()
	ctrl.router.clear("wake_finished")
	ctrl.active = true
	session.state.value.flags.append("p01_awake")
	return true

func can_take() -> bool:
	return not waking and not session.state.has("gun") and session.lifetime.active \
		and ctrl.active and not ctrl.has_pending_damage() and ctrl.motor.is_on_floor() \
		and ctrl.motor.position.distance_squared_to(position) <= 32.0 * 32.0

func take() -> bool:
	if not can_take(): return false
	session.state.value.flags.append("gun")
	ctrl.router.clear("sidearm_picked_up")
	# The controller has already dequeued this tick's actions. Arm after that
	# batch so a pre-pickup trigger release cannot fire on the pickup frame.
	pending = true
	return true

func _physics_process(delta: float) -> void:
	if guide_ticks > 0:
		guide_ticks -= 1
		if guide_ticks == 0:
			guide.hide()
			set_physics_process(false)
		return
	if pending:
		pending = false
		ctrl.shoot_ability.enabled = session.state.has("gun")
		lesson = 2.4
		prompt = false
		gesture_age = 0
	if lesson > 0.0:
		lesson -= delta
		if lesson <= 0.0 or not ctrl.active:
			hide()
			set_physics_process(false)
			return
		position = ctrl.motor.position
	else:
		var near := can_take()
		if near != prompt:
			if near:
				display_side = -1.0 if ctrl.motor.position.x > position.x else 1.0
			attention = 0.0
			prompt = near
			gesture_age = 0
			queue_redraw()
	z_index = 20 if prompt or lesson > 0.0 else -1
	if prompt or lesson > 0.0:
		attention = maxf(0.0,attention-delta)
		gesture_age += delta
		queue_redraw()

func _on_shot(_dir: Vector2, _id: int) -> void:
	# Briefly echo an accepted shot even on a discrete release.
	guide_ticks = 10
	guide.show()
	hide()
	set_physics_process(true)

func _draw() -> void:
	if prompt:
		_sidearm(Vector2(display_side*34,-1),0.76)
		_instruction(true)
	elif lesson > 0.0:
		_instruction(false)
	else:
		_sidearm(Vector2(0,-6),0.9)

func _sidearm(at: Vector2, size: float) -> void:
	# Bold slide, ring guard, canted grip and a bright front sight.
	draw_set_transform(at,0,Vector2.ONE*size)
	var silhouette := PackedVector2Array([Vector2(-25,-11),Vector2(15,-11),Vector2(15,-15),Vector2(22,-15),
		Vector2(22,-11),Vector2(27,-11),Vector2(27,4),Vector2(-3,4),Vector2(-10,22),
		Vector2(-26,22),Vector2(-20,4),Vector2(-25,4),Vector2(-25,-11)])
	draw_polyline(silhouette,LIGHT,6,true)
	draw_colored_polygon(silhouette,INK)
	draw_arc(Vector2(-3,4),9,0,PI,12,INK,4,true)
	draw_rect(Rect2(-22,-8,45,8),BRASS)
	draw_rect(Rect2(13,-8,10,8),LIGHT)
	draw_rect(Rect2(-18,-8,3,8),INK)
	draw_rect(Rect2(-12,-8,3,8),INK)
	draw_line(Vector2(-14,6),Vector2(-18,18),BRASS,7,true)
	draw_set_transform(Vector2.ZERO)

func _instruction(pickup: bool) -> void:
	# Mirror the two floating touch zones. The thumb ring travels along the
	# requested swipe, then lifts. The first shot is a horizontal release.
	var y := -80.0
	var edge := 74.0 if pickup else 52.0
	draw_line(Vector2(-edge+22,y),Vector2(edge-22,y),INK,62)
	for side in [-1,1]:
		draw_circle(Vector2(side*(edge-22),y),31,INK,true,-1,true)
	if pickup:
		draw_string(EquipmentMenu.UI_FONT,Vector2(-70,y+8),"拾取",HORIZONTAL_ALIGNMENT_CENTER,57,23,LIGHT)
	_sticks(Vector2(33 if pickup else 0,y),pickup)

func _sticks(center: Vector2, pickup: bool) -> void:
	var side := -1 if pickup else 1
	var tint := MOSS if pickup else BRASS
	var active := center + Vector2(18*side,0)
	var passive := center - Vector2(18*side,0)
	draw_arc(passive,12,0,TAU,32,Color(LIGHT,.4),3,true)
	draw_circle(passive,4,Color(LIGHT,.4))
	if pickup and attention>0:
		var wave := 1.0-attention/.32
		draw_circle(active,19,Color(MOSS,.46*(1-wave)),true,-1,true)
		draw_arc(active,18+wave*10,0,TAU,32,Color(MOSS,1-wave),3,true)
	draw_arc(active,17,0,TAU,32,tint,3,true)
	var direction := Vector2.UP if pickup else Vector2.RIGHT
	var start := active - direction*10
	var end := active + direction*(19 if pickup else 16)
	_arrow(start,end if pickup else end+direction*12,LIGHT)
	var phase := fmod(gesture_age,.9)
	var thumb := start.lerp(end,smoothstep(.10,.52,phase))
	if phase < .55:
		draw_circle(thumb,8,INK,true,-1,true)
		draw_circle(thumb,6,LIGHT,true,-1,true)
	elif phase < .8:
		var lift := (phase-.55)*4
		draw_arc(thumb,7+lift*6,0,TAU,24,Color(tint,1-lift),3,true)

func _arrow(start: Vector2, end: Vector2, tint: Color) -> void:
	var back := (start-end).normalized()*10
	draw_line(start,end,tint,5,true)
	draw_polyline(PackedVector2Array([end+back.rotated(.85),end,end+back.rotated(-.85)]),tint,5,true)
