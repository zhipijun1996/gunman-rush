class_name WorldAcquisition
extends Node
## Presents accepted non-coin grants, independently of their source or receipt format.
signal started(kind: StringName, id: String)
signal finished

const DURATION := 1.8
const EASE_SECONDS := 0.34
var session: OrdinaryRoomSession
var active := false
var elapsed := 0.0
var menu_suspended := false
var accepted_revision := -1
var presentation: WorldAcquisitionPresentation
var _pending: Array[Dictionary] = []
var _center: Vector2
var _zoom: Vector2
var _suspended := false

func install(host: OrdinaryRoomSession) -> void:
	session = host
	process_mode = PROCESS_MODE_ALWAYS
	set_physics_process(false)
	session.state.grants_committed.connect(_granted)

func _granted(revision: int, awards: Array[Dictionary]) -> void:
	accepted_revision = revision
	_pending.append_array(awards)
	if not active: _begin()

func _begin() -> void:
	var reward: Dictionary = _pending.pop_front()
	active = true
	elapsed = 0.0
	if session.content_sites != null and is_instance_valid(session.content_sites.menu):
		session.content_sites.menu.close()
		session.content_sites.hint.hide()
	session.equipment_menu.close()
	session.controller.router.clear("acquisition")
	session.controller.air_focus_ability.stop()
	session.controller.active = false
	_center = session.camera.global_position
	_zoom = session.camera.zoom
	var title: String = WorldAcquisitionPresentation.item_title(reward.kind,reward.id,reward.title)
	if reward.get("quantity",1)>1: title+=" ×%s"%str(reward.quantity)
	presentation = WorldAcquisitionPresentation.show_for(session,reward.kind,reward.id,title,reward.get("art_path",""))
	get_tree().paused = true
	set_physics_process(true)
	started.emit(reward.kind,reward.id)

func suspend_menu(value: bool) -> void:
	menu_suspended = value
	_update_suspension()

func _update_suspension() -> void:
	var value := menu_suspended or not session.controller.router.has_application_focus
	if value != _suspended and is_instance_valid(presentation):
		_suspended = value
		presentation.set_suspended(value)

func _physics_process(delta: float) -> void:
	if not active: return
	_update_suspension()
	if _suspended: return
	elapsed = minf(elapsed+delta,DURATION)
	var weight := smoothstep(0,EASE_SECONDS,elapsed)*(1.0-smoothstep(DURATION-EASE_SECONDS,DURATION,elapsed))
	session.camera.frame_acquisition(_center,_zoom,weight)
	presentation.present(elapsed/DURATION)
	if elapsed >= DURATION:
		if _pending.is_empty():
			_finish()
		else:
			presentation.finish()
			_begin()

func _finish() -> void:
	active = false
	set_physics_process(false)
	presentation.finish()
	presentation = null
	session.camera.frame_acquisition(_center,_zoom,0)
	session.controller.router.clear("acquisition_finished")
	var keyboard := session.player.get_node_or_null("KeyboardMouseAdapter") as KeyboardMouseAdapter
	if keyboard != null: keyboard.observe_current_key_neutral()
	session.controller.active = not session.controller.actor_resources.health.terminal
	get_tree().paused = menu_suspended
	finished.emit()

func _exit_tree() -> void:
	if active:
		active = false
		if is_instance_valid(presentation): presentation.finish()
		get_tree().paused = menu_suspended
