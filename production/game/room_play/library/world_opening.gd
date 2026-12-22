extends PlainsOpening
## Keep the pickup and gesture lesson, with the ordinary opening's transaction
## and acquisition sequence. The straw screen itself stops an unarmed runner.
const Pickup = preload("sidearm_pickup.gd")
var item := Pickup.new()
var activity := 0

func install_pickup_stop() -> void:
	# No second collision across the lesson or its overhead ledge.
	add_child(pickup_stop)

func install(owner_session: OrdinaryRoomSession, point: Vector2) -> void:
	super(owner_session,point)
	item.session = session
	item.ctrl = session.controller
	item.position = point
	item.z_index = -1
	item.waking = waking
	session.room.add_child(item)
	activity = session.controller.router.camera_activity_serial
	session.controller.shoot_ability.shot_fired.connect(_shot)

func _shot(_direction: Vector2, _id: int) -> void:
	item.hide()
	item.set_physics_process(false)

func _physics_process(delta: float) -> void:
	if waking:
		super(delta)
		item.waking = waking
		return
	if not session.lifetime.active or session.state.has("gun"):
		set_physics_process(false)
		return
	if not session.controller.active: return
	if not session.state.has("p01_awake"):
		retry_in -= delta
		if retry_in <= 0:
			retry_in = 1
			remember_wake()
	if pickup_feedback > 0:
		pickup_feedback -= delta
		if pickup_feedback <= 0: prompt.hide()
	var serial := session.controller.router.camera_activity_serial
	if serial != activity and item.prompt and can_reach():
		item.attention = .32
		item.gesture_age = .08
	activity = serial

func interact() -> bool:
	if not super(): return false
	if session.state.has("gun"):
		item.hide()
		item.set_physics_process(false)
	return true

func _teach_recoil() -> void:
	if not session.lifetime.active: return
	item.lesson = 2.4
	item.gesture_age = 0
	item.prompt = false
	item.position = session.player.position
	item.show()
	item.set_physics_process(true)

func _draw() -> void:
	pass
