extends CanvasLayer
## Human play only. The player scene already hosts the keyboard and gamepad adapters.
const INK := Color("#23262B")
const HIGHLIGHT := Color("#FFD458")
const PRIZE := Color("#70E5CB")
const PAPER := Color("#F4F4F4")
const FONT := RoomTouchControls.FONT
const SHORTCUTS := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_TAB, KEY_R]
var room
var touch := LabTouch.new()
var hud := Node2D.new()
var buttons: Array[Rect2] = []
var _state: Array = []
var _safe := Rect2()

# Keep the real floating sticks, dead zones, capture, and simultaneous action logic.
# This room has no healing service. Don't let the invisible heal region eat drags.
class LabTouch extends RoomTouchControls:
	func update_layout() -> void:
		super.update_layout()
		healing_button = Rect2()

func setup(root_node) -> void:
	room = root_node
	layer = 8
	# Only supply the typed input context. Never open or process a world session.
	touch.session = OrdinaryRoomSession.new()
	touch.session.controller = room.actor
	touch.router = room.actor.router
	touch.aim_origin = room.player
	add_child(touch)
	add_child(hud)
	hud.draw.connect(_draw_hud)
	_refresh()

func _exit_tree() -> void:
	if is_instance_valid(touch.session):
		touch.session.free()

func _process(_delta: float) -> void:
	_refresh()

func _refresh() -> void:
	var safe := DemoUiModalMetrics.safe_rect(get_viewport())
	var state := [room.port, room.unlocked, room.exit_id, room.collected, touch.enabled]
	if safe == _safe and state == _state:
		return
	_safe = safe
	_state = state
	touch.session.lifetime.active = room.exit_id == 0
	touch.visible = touch.enabled and room.exit_id == 0
	touch.queue_redraw()
	buttons.clear()
	var y := safe.position.y + 10
	for i in 4:
		buttons.append(Rect2(safe.position.x + 68 + 64 * i, y, 58, 52))
	buttons.append(Rect2(safe.end.x - 286, y, 160, 52))
	buttons.append(Rect2(safe.end.x - 118, y, 104, 52))
	hud.queue_redraw()

func _input(event: InputEvent) -> void:
	var action := -1
	if event is InputEventKey and not event.echo and event.pressed:
		action = SHORTCUTS.find(event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode)
	elif event is InputEventScreenTouch and event.pressed and not event.canceled:
		action = _hit(event.position)
		if action >= 0:
			touch.router.observe_touch_pointer(event)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if event.device != InputEvent.DEVICE_ID_EMULATION and not touch.router.touch_owns_pointer():
			action = _hit(event.position)
	if action < 0:
		return
	get_viewport().set_input_as_handled()
	match action:
		4:
			room.gear(not room.unlocked, not room.unlocked)
		5:
			room.restart(room.port, room.unlocked)
		_:
			room.restart(action + 1, room.unlocked or action >= 2)
	_refresh()

func _hit(point: Vector2) -> int:
	for i in buttons.size():
		if buttons[i].has_point(point):
			return i
	return -1

func _label(box: Rect2, title: String, color: Color, size: int = 22) -> void:
	var at := box.position + Vector2(0, (box.size.y + FONT.get_ascent(size) - FONT.get_descent(size)) / 2)
	hud.draw_string(FONT, at.round(), title, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, size, color)

func _draw_hud() -> void:
	var tag := Rect2(buttons[0].position - Vector2(58, 0), Vector2(58, 52))
	hud.draw_rect(tag, Color(INK, .80))
	_label(tag, "入口", PAPER, 20)
	for i in buttons.size():
		var active: bool = room.port == i + 1 or i == 4 and room.unlocked
		var label := str(i + 1)
		if i == 4:
			label = "W/H 开" if room.unlocked else "W/H 关"
			if not touch.enabled: label += "  Tab"
		elif i == 5:
			label = "重试" if touch.enabled else "重试 R"
		hud.draw_rect(buttons[i], HIGHLIGHT if active else Color(INK, .82))
		hud.draw_rect(buttons[i], Color(PAPER, .40), false, 1)
		_label(buttons[i], label, INK if active else PAPER, 26 if i < 4 else 22)
	if room.exit_id != 0:
		var box := Rect2(_safe.get_center() - Vector2(198, 54), Vector2(396, 108))
		hud.draw_rect(box, Color(INK, .94))
		hud.draw_rect(box, HIGHLIGHT, false, 2)
		_label(Rect2(box.position, Vector2(396, 66)), "已从 %d 号口离开" % room.exit_id, HIGHLIGHT, 30)
		var result := "已收集" if room.collected else "未收集"
		_label(Rect2(box.position + Vector2(0, 58), Vector2(396, 40)), result + "   选择入口或重试", PAPER, 20)
	elif room.collected:
		var box := Rect2(buttons[3].position + Vector2(68, 0), Vector2(108, 52))
		hud.draw_rect(box, Color(INK, .84))
		_label(box, "已收集", PRIZE)
