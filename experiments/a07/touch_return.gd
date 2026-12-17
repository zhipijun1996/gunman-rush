extends Node
## P07 experiment only. A failed east crossing clears both sides of a
## still-held stick. Keep only a real reverse drag from the same finger.
## Never restart forward motion or manufacture a press.
var visit: OrdinaryRoomSession
var host: WorldGameHost
var pad: RoomTouchControls
var finger := -1
var origin := Vector2.ZERO
var waiting := false
var rejected := false
var reverse_drag: InputEventScreenDrag

func attach(s: OrdinaryRoomSession) -> void:
	if s.room.room_id != "P07" or not s.touch_controls: return
	host = s.get_parent() as WorldGameHost
	if not host: return
	visit = s
	pad = s.touch_controls
	# transfer() clears the live captures before emitting crossing_started.
	process_physics_priority = host.process_physics_priority - 1
	pad.router.cancelled.connect(_cancelled)
	pad.router.device_changed.connect(func(_device: StringName): _forget())
	host.crossing_finished.connect(_finished)

func _forget() -> void:
	finger = -1
	waiting = false
	rejected = false
	reverse_drag = null

func _physics_process(_delta: float) -> void:
	if not pad: return
	if host.active != visit or not visit.lifetime.active:
		_forget()
		return
	if waiting: return
	if rejected:
		if &"left" in pad._captures.values(): _forget()
		return
	finger = -1
	if host.crossing or pad.router.current_device != &"touch" or pad.router.axis <= 0: return
	var index: Variant = pad._captures.find_key(&"left")
	if index != null:
		finger = index
		origin = pad.left_center

func _cancelled(reason: String) -> void:
	if finger < 0: return
	if reason == "world_handoff" and host.active == visit and host.waiting_for_clearance == "d007":
		waiting = true
		return
	if waiting and reason == "world_control_restored": return
	_forget()

func _finished(room_id: String, edge: String, ok: bool) -> void:
	if not waiting: return
	if ok or room_id != "P07" or edge != "d007" or host.active != visit \
			or host.last_error != "passage_requirements_unmet":
		_forget()
		return
	var fight: WorldRoomEncounter = visit.encounters[0]
	if not fight.arena.cleared or visit.state.has(fight.encounter.completion_flag):
		_forget()
		return
	waiting = false
	rejected = true
	# crossing_finished runs after world_control_restored. A stationary
	# finger may send no further drag after reversing under the curtain.
	if reverse_drag: _restore(reverse_drag)

func _input(event: InputEvent) -> void:
	if finger < 0: return
	if event is InputEventScreenTouch:
		# A release or a new down with the same index ends continuity.
		if event.index == finger or event.canceled: _forget()
		return
	if not (waiting or rejected) or not event is InputEventScreenDrag or event.index != finger: return
	if not _can_return():
		_forget()
		return
	# The touch driver can repeat the held position with zero delta. Keep
	# that hold, but discard it on a reversal, neutral or vertical gesture.
	if event.relative.x == 0 and reverse_drag and event.position == reverse_drag.position: return
	reverse_drag = null
	if event.relative.x >= 0 or not _leftward(event.position): return
	if waiting:
		reverse_drag = event
	elif _restore(event):
		get_viewport().set_input_as_handled()

func _can_return() -> bool:
	return visit.lifetime.active and host.active == visit and pad.enabled \
		and pad.router.current_device == &"touch" and pad.router.has_application_focus \
		and not get_tree().paused and not pad._captures.has(finger) and not &"left" in pad._captures.values()

func _leftward(point: Vector2) -> bool:
	if pad.radius <= 0: return false
	var profile := pad.router.profile
	var axis := profile.axis((point-origin).limit_length(pad.radius)/pad.radius,"left_sensitivity")
	# Match the native movement entry threshold and neutral vertical band.
	return absf(axis.y) < .35 and -axis.x >= float(profile.values.left_deadzone) \
		and -axis.x > float(profile.values.touch_move_stop_deadzone)

func _restore(event: InputEventScreenDrag) -> bool:
	if not visit.controller.active or not _can_return() or not _leftward(event.position):
		_forget()
		return false
	pad.left_center = origin
	pad._captures[finger] = &"left"
	_forget()
	return pad.handle_touch(event)
