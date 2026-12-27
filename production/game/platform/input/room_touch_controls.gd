class_name RoomTouchControls
extends Control
## Floating dual sticks and independent action contacts, using the production input profile.
const FONT := preload("res://assets/ui/demo_ui_01/r2/fonts/fusion-pixel-12px-proportional-zh_hans.otf")
const BRASS := Color("#e6bc72")
const MOSS := Color("#c0d4b0")
const INK := Color("#172423")
const TEXT := Color("#f3edcf")
signal pause_requested
signal map_requested
var map_button := Rect2()
var map_drawn_by_hud := false
var pause_button := Rect2()
var healing_button := Rect2()
# Presentation only. The healing contact always retains its original region.
var hide_heal_at_full := false
var _heal_label := ""
var session: OrdinaryRoomSession
var router: InputRouter
var aim_origin: Node2D
var enabled := false
var left_center := Vector2.ZERO
var right_center := Vector2.ZERO
var jump_center := Vector2.ZERO
var hook_center := Vector2.ZERO
var hook_radius := 0.0
var context_center := Vector2.ZERO
var skill_center := Vector2.ZERO
var item_skill_center := Vector2.ZERO
var _last_weapon_skill := ""
var _last_item_skill_available := false
var _last_item_skill_label := ""
var _hook_idle := Vector2.ZERO
var _hook_offset := Vector2.ZERO
var _hook_direction := Vector2.ZERO
var _aim_owner: StringName = &"attack"
var _right_suppressed := false
var _wave_consumed_release := false
var radius := 90.0
var jump_radius := 64.0
var jump_hit_radius := 76.0
var _move_running := false
var _move_direction := 0.0
var _captures: Dictionary = {}
var _left_offset := Vector2.ZERO
var _right_offset := Vector2.ZERO
var _direction := Vector2.ZERO
var _vertical_ready := true
var _camera_blocked := false
var _layout_size := Vector2.ZERO
var _safe_rect := Rect2()
var _left_idle := Vector2.ZERO
var _right_idle := Vector2.ZERO

static func mount(owner_session: OrdinaryRoomSession) -> RoomTouchControls:
	var layer := CanvasLayer.new()
	layer.name = "TouchInput"
	layer.layer = 2
	owner_session.add_child(layer)
	var controls := RoomTouchControls.new()
	controls.session = owner_session
	controls.router = owner_session.controller.router
	controls.aim_origin = owner_session.player
	layer.add_child(controls)
	return controls

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	router.cancelled.connect(_cancel)
	router.device_changed.connect(_device_changed)
	set_enabled(OS.has_feature("android") or OS.has_feature("ios") or (OS.has_feature("web") and DisplayServer.is_touchscreen_available()))
	update_layout()

func _notification(what: int) -> void:
	if what==NOTIFICATION_PAUSED:
		hide()
	elif what==NOTIFICATION_UNPAUSED:
		visible=enabled
		queue_redraw()

func set_enabled(value: bool) -> void:
	if enabled != value and is_instance_valid(router):
		router.clear("touch_overlay_changed")
	enabled = value
	visible = value and (not is_inside_tree() or not get_tree().paused)
	if is_instance_valid(router):
		router.touch_enabled = value
		if value:
			router.activate_device(&"touch")

func safe_bounds() -> Rect2:
	return _safe_rect

func update_layout() -> void:
	if not is_inside_tree(): return
	var viewport_size := get_viewport_rect().size
	_layout_size = viewport_size
	_configure_layout(DemoUiModalMetrics.safe_rect(get_viewport()), viewport_size)

func _configure_layout(safe: Rect2, viewport_size: Vector2) -> void:
	_safe_rect = safe
	var scale_factor := minf(safe.size.x / 1280.0, safe.size.y / 720.0)
	radius = float(router.profile.values.touch_radius) * scale_factor
	jump_radius = float(router.profile.values.touch_jump_radius) * scale_factor
	jump_hit_radius = jump_radius + float(router.profile.values.touch_jump_hit_padding) * scale_factor
	var inset := float(router.profile.values.touch_jump_left_inset) * scale_factor
	var margin := 24.0 * scale_factor
	var gap := 24.0 * scale_factor
	# Fit configurable controls into their own half-screen even when a
	# profile requests oversized rings; fitting changes only touch layout.
	var fit := minf(1.0, (safe.size.x * 0.5 - gap - margin * 2) / (2 * (radius + jump_hit_radius) + inset))
	fit = minf(fit, (safe.size.y - margin * 2) / (2 * maxf(radius, jump_hit_radius)))
	radius *= fit
	jump_radius *= fit
	jump_hit_radius *= fit
	inset *= fit
	var controls_y := safe.end.y - maxf(radius, jump_hit_radius) - margin
	_left_idle = Vector2(safe.position.x + radius + margin, controls_y)
	jump_center = Vector2(safe.end.x - jump_hit_radius - margin - inset, controls_y)
	hook_radius = radius * .76
	_hook_idle = jump_center - Vector2(0,jump_hit_radius*2.3)
	hook_center = _hook_idle
	context_center=_hook_idle-Vector2(hook_radius*1.75,0)
	skill_center=_hook_idle-Vector2(0,hook_radius*1.75)
	item_skill_center = skill_center-Vector2(hook_radius*1.75,0)
	_right_idle = Vector2(jump_center.x - jump_hit_radius - radius - gap, controls_y)
	left_center = _left_idle
	right_center = _right_idle
	var map_scale := clampf(scale_factor,0.70,1.30)
	var map_size := Vector2(168,88)*map_scale
	map_button = Rect2(Vector2(safe.end.x-map_size.x-16*map_scale,safe.position.y+14*map_scale),map_size)
	pause_button = Rect2(map_button.position-Vector2(70,0)*scale_factor,Vector2(60,52)*scale_factor)
	healing_button = Rect2(safe.position+Vector2(24*scale_factor,safe.size.y-280*scale_factor),Vector2(180,60)*scale_factor)
	_layout_size = viewport_size
	queue_redraw()

func healing_label() -> String:
	var ability:=session.focus_heal
	if ability==null: return ""
	if ability.ratio()>0: return "回复　%d%%" % roundi(ability.ratio()*100)
	var health:=session.controller.actor_resources.health
	if health.current>=health.capacity: return "生命已满"
	var cost:=int(ability.settings.cost)
	if session.controller.combat_energy.current<cost: return "共鸣不足　%d" % cost
	if router.aim_engaged: return "瞄准中"
	return "按住回复　%d" % cost

func _process(_delta: float) -> void:
	if enabled and is_instance_valid(session):
		var healing:=healing_label()
		if hide_heal_at_full:
			var hp := session.controller.actor_resources.health
			if hp.current >= hp.capacity: healing = ""
		if healing!=_heal_label:
			_heal_label=healing
			queue_redraw()
	if enabled and (_layout_size != get_viewport_rect().size or _safe_rect != DemoUiModalMetrics.safe_rect(get_viewport())):
		router.clear("touch_viewport_changed")
	var weapon_label:=router.weapon_skill_label if router.weapon_skill_available else ""
	if enabled and weapon_label!=_last_weapon_skill:
		_last_weapon_skill=weapon_label
		queue_redraw()
	if enabled and (_last_item_skill_available != router.item_skill_available or _last_item_skill_label != router.item_skill_label):
		_last_item_skill_available = router.item_skill_available
		_last_item_skill_label = router.item_skill_label
		queue_redraw()

func _input(event: InputEvent) -> void:
	# GUI owns new contacts; an already captured stick owns its drags/releases,
	# even when the finger crosses another Control on the way up or down.
	if not enabled and event is InputEventScreenTouch and event.pressed:
		set_enabled(true)
	if not enabled: return
	if (event is InputEventScreenDrag or (event is InputEventScreenTouch and not event.pressed)) and _captures.has(event.index):
		if handle_touch(event): get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		if handle_touch(event):
			get_viewport().set_input_as_handled()

## A failed passage can return the same uninterrupted drag after the router
## relinquishes its contacts. Never replace a new capture or synthesize a press.
func movement_finger() -> int:
	var index: Variant = _captures.find_key(&"left")
	return -1 if index == null else int(index)

func can_resume_movement(index: int) -> bool:
	return index >= 0 and enabled and session.lifetime.active and not get_tree().paused \
		and router.has_application_focus and router.current_device == &"touch" \
		and not _captures.has(index) and movement_finger() < 0

func resume_movement_drag(event: InputEventScreenDrag, origin: Vector2) -> bool:
	if not session.controller.active or not can_resume_movement(event.index): return false
	left_center = origin
	_captures[event.index] = &"left"
	return handle_touch(event)

func handle_touch(event: InputEvent) -> bool:
	if not enabled or not router.has_application_focus or not session.lifetime.active or not session.controller.active:
		return false
	if event is InputEventScreenTouch or event is InputEventScreenDrag:router.observe_touch_pointer(event)
	if event is InputEventScreenTouch:
		if event.canceled:
			router.clear("system_touch_cancel")
			return true
		if event.pressed:
			if _captures.has(event.index):
				return true
			var region: StringName = &""
			# GUI Controls consume their touches before this unhandled adapter. Jump
			# and menu hit tests precede the floating sticks, even inside a ring.
			if healing_button.has_point(event.position):
				region = &"heal"
			elif pause_requested.has_connections() and pause_button.has_point(event.position):
				region = &"pause"
			elif map_requested.has_connections() and map_button.has_point(event.position):
				region = &"map"
			elif router.item_skill_available and event.position.distance_to(item_skill_center)<=hook_radius*.8:
				region = &"item_skill"
			elif router.weapon_context_available and event.position.distance_to(context_center)<=hook_radius*.8:
				region=&"context"
			elif router.weapon_skill_available and event.position.distance_to(skill_center)<=hook_radius*.8:
				region=&"skill"
			elif router.grapple_available and event.position.distance_to(hook_center) <= hook_radius:
				region = &"hook"
			elif event.position.distance_to(jump_center) <= jump_hit_radius:
				region = &"jump"
			elif _safe_rect.has_point(event.position):
				region = &"left" if event.position.x < _safe_rect.get_center().x else &"right"
			if get_tree().paused:
				return false
			if region == &"" or region in _captures.values():
				return false
			_captures[event.index] = region
			router.activate_device(&"touch")
			if region == &"heal":
				# A disabled button still owns this finger. It cannot become a movement
				# stick, start healing after a shot, or aim on release.
				if session.focus_heal.available() and not router.aim_engaged:
					router.set_focus_heal_held(&"touch",true)
				return true
			if region == &"pause":
				pause_requested.emit()
				return true
			if region == &"map":
				map_requested.emit()
			elif region==&"context":
				router.request_action(&"weapon_context")
			elif region in [&"skill",&"item_skill"]:
				pass
			elif region == &"hook":
				hook_center = event.position
				_right_suppressed = _captures.values().has(&"right")
				router.cancel_actions_for(&"shoot_release")
				_update_stick(&"hook", event.position)
			elif region == &"jump":
				router.set_jump_held(&"touch", true)
			else:
				# Keep the exact touch origin; clamping it would create an aim
				# vector on an edge tap. Drawing alone is clipped to the viewport.
				if region == &"left":
					left_center = event.position
				else:
					right_center = event.position
					_right_suppressed = false
					_wave_consumed_release = false
				_update_stick(region, event.position)
			queue_redraw()
			return true
		elif _captures.has(event.index):
			var region: StringName = _captures[event.index]
			if region == &"heal":
				router.set_focus_heal_held(&"touch",false)
			elif region == &"item_skill":
				router.request_action(&"item_skill",router.skill_direction())
				# This gesture consumes the held main aim. Releasing that separate
				# finger later must not also produce a normal shot.
				if _captures.values().has(&"right"): _right_suppressed = true
			elif region==&"skill":
				var runtime := session.controller.shoot_ability.behavior()
				router.request_action(&"weapon_skill", runtime.touch_skill_direction())
				# Consume the release even across deadzone crossings. The held stick
				# still updates aim for the next cast while this one stays locked.
				if runtime.tide_wave_enabled and runtime.skill_definition() == WeaponActionRuntime.PULSE and _captures.values().has(&"right"):
					_wave_consumed_release = true
			elif region == &"hook":
				_update_stick(&"hook", event.position)
				if router.grapple_available and not _hook_direction.is_zero_approx():
					router.request_action(&"grapple",_hook_direction)
				_hook_direction = Vector2.ZERO
				_hook_offset = Vector2.ZERO
				hook_center = _hook_idle
				_restore_other_aim(&"hook")
			elif region == &"jump":
				router.set_jump_held(&"touch", false)
			elif region == &"right":
				_update_stick(region, event.position)
				if not _direction.is_zero_approx() and not _right_suppressed and not _wave_consumed_release and _aim_owner == &"attack":
					router.primary_release(_direction)
				_direction = Vector2.ZERO
				_right_offset = Vector2.ZERO
				_right_suppressed = false
				_wave_consumed_release = false
				_restore_other_aim(&"right")
				right_center = _right_idle
			elif region == &"left":
				_left_offset = Vector2.ZERO
				router.set_source_axis(&"touch", 0.0)
				router.set_look_axis(&"touch", 0.0)
				router.set_camera_look(&"touch", 0.0)
				_camera_blocked = false
				_move_direction = 0.0
				_move_running = false
				_vertical_ready = true
				left_center = _left_idle
			_captures.erase(event.index)
			queue_redraw()
			return true
	elif event is InputEventScreenDrag and _captures.has(event.index):
		if get_tree().paused:
			return false
		if not event.relative.is_zero_approx() or _captures[event.index] in [&"left", &"right", &"hook"]:
			router.activate_device(&"touch")
		_update_stick(_captures[event.index], event.position)
		queue_redraw()
		return true
	return false

func _update_stick(region: StringName, location: Vector2) -> void:
	if region in [&"skill",&"item_skill"]:return
	if region == &"hook":
		_hook_offset = (location-hook_center).limit_length(hook_radius)
		var conditioned := router.profile.axis(_hook_offset / hook_radius,"right_sensitivity")
		_hook_direction = Vector2.ZERO
		if conditioned.length() > float(router.profile.values.touch_deadzone):
			var inverse := aim_origin.get_canvas_transform().affine_inverse() if is_instance_valid(aim_origin) else Transform2D.IDENTITY
			_hook_direction = ((inverse*(hook_center+_hook_offset))-(inverse*hook_center)).normalized()
		_aim_owner = &"grapple"
		router.aim_mode = _aim_owner
		router.set_aim(&"touch",_hook_direction,not _hook_direction.is_zero_approx())
	elif region == &"left":
		_left_offset = (location - left_center).limit_length(radius)
		var axis := router.profile.axis(_left_offset / radius, "left_sensitivity")
		router.set_source_axis(&"touch", _movement_axis(axis.x))
		router.set_look_axis(&"touch", axis.y)
		if absf(axis.y)<.35: _camera_blocked=false
		router.set_camera_look(&"touch", signf(axis.y) if absf(axis.y)>=0.65 and not _camera_blocked else 0.0)
		if absf(axis.y) < 0.35:
			_vertical_ready = true
		elif absf(axis.y) >= 0.65 and _vertical_ready:
			_vertical_ready = false
			if axis.y < 0.0:router.request_action(&"interact")
	elif region == &"right":
		_right_offset = (location - right_center).limit_length(radius)
		_direction = Vector2.ZERO
		var conditioned := router.profile.axis(_right_offset / radius, "right_sensitivity")
		if conditioned.length() > float(router.profile.values.touch_deadzone):
			var inverse := aim_origin.get_canvas_transform().affine_inverse() if is_instance_valid(aim_origin) else Transform2D.IDENTITY
			_direction = ((inverse * (right_center + _right_offset)) - (inverse * right_center)).normalized()
		# A captured hook owns the aim until release. Gun micro-drags only
		# update its stored direction, and a revoked gun needs a new finger.
		if _captures.values().has(&"hook") or _right_suppressed: return
		_aim_owner = &"attack"
		router.aim_mode = _aim_owner
		router.set_aim(&"touch", _direction, not _direction.is_zero_approx())

func _restore_other_aim(released: StringName) -> void:
	if released == &"right" and _captures.values().has(&"hook"):
		_aim_owner = &"grapple"
		router.aim_mode = _aim_owner
		router.set_aim(&"touch", _hook_direction, not _hook_direction.is_zero_approx())
	elif released == &"hook" and _captures.values().has(&"right") and not _right_suppressed:
		_aim_owner = &"attack"
		router.aim_mode = _aim_owner
		router.set_aim(&"touch", _direction, not _direction.is_zero_approx())
	else:
		_aim_owner = &"attack"
		router.aim_mode = _aim_owner
		router.set_aim(&"touch", Vector2.ZERO, false)

func _device_changed(source: StringName) -> void:
	if source == &"touch": return
	_camera_blocked = _captures.values().has(&"left")
	# Only aim captures are revoked; an independently held jump can release.
	for index: int in _captures.keys():
		if _captures[index] in [&"hook", &"right"]: _captures.erase(index)
	_direction = Vector2.ZERO
	_hook_direction = Vector2.ZERO
	_right_offset = Vector2.ZERO
	_hook_offset = Vector2.ZERO
	_right_suppressed = false
	_wave_consumed_release = false
	_aim_owner = &"attack"
	router.aim_mode = &"attack"
	router.cancel_actions_for(&"shoot_release")
	router.cancel_actions_for(&"grapple")

func _movement_axis(value: float) -> float:
	var p := router.profile.values
	var magnitude := absf(value)
	var direction := signf(value)
	if magnitude <= float(p.touch_move_stop_deadzone) or (direction != _move_direction and magnitude < float(p.left_deadzone)):
		_move_direction = 0.0
		_move_running = false
		return 0.0
	if direction != _move_direction:
		_move_running = false
	_move_direction = direction
	if p.touch_move_mode == "analog":
		return value if magnitude >= float(p.left_deadzone) else 0.0
	if p.touch_move_mode == "digital":
		return direction
	# Separate enter/exit thresholds keep a resting thumb from changing gears.
	if magnitude >= float(p.touch_run_enter):
		_move_running = true
	elif magnitude <= float(p.touch_run_exit):
		_move_running = false
	return direction * (1.0 if _move_running else float(p.touch_walk_ratio))

func _cancel(_reason: String) -> void:
	_camera_blocked=false
	_captures.clear()
	_move_direction = 0.0
	_move_running = false
	_left_offset = Vector2.ZERO
	_right_offset = Vector2.ZERO
	_direction = Vector2.ZERO
	_hook_direction = Vector2.ZERO
	_hook_offset = Vector2.ZERO
	_right_suppressed = false
	_wave_consumed_release = false
	_aim_owner = &"attack"
	_vertical_ready = true
	update_layout()

func _draw() -> void:
	if enabled and router.item_skill_available:
		draw_circle(item_skill_center,hook_radius*.8,Color(BRASS,0.30))
		draw_arc(item_skill_center,hook_radius*.8,0,TAU,32,Color(BRASS,.65),2)
		var title := router.item_skill_label.left(4) if not router.item_skill_label.is_empty() else "道具"
		var title_size := FONT.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,13)
		draw_string(FONT,item_skill_center+Vector2(-title_size.x*.5,5),title,HORIZONTAL_ALIGNMENT_LEFT,-1,13,TEXT)
	if enabled and router.weapon_context_available:
		draw_circle(context_center,hook_radius*.8,Color(MOSS,0.28))
		draw_string(FONT,context_center+Vector2(-23,4),router.weapon_context_label,HORIZONTAL_ALIGNMENT_LEFT,-1,10,TEXT)
	if enabled and router.weapon_skill_available:
		draw_circle(skill_center,hook_radius*.8,Color(Color("#96ced4"),0.28))
		if router.weapon_skill_label=="冰弹":
			for i:int in 3:
				var arm:=Vector2.from_angle(i*PI/3)*7
				draw_line(skill_center+Vector2(0,-7)-arm,skill_center+Vector2(0,-7)+arm,Color("91d6ff"),2)
			var size:=FONT.get_string_size("冰弹",HORIZONTAL_ALIGNMENT_LEFT,-1,11)
			draw_string(FONT,skill_center+Vector2(-size.x*.5,15),"冰弹",HORIZONTAL_ALIGNMENT_LEFT,-1,11,TEXT)
		else:draw_string(FONT,skill_center+Vector2(-16,4),"脉冲" if router.weapon_skill_label=="共鸣脉冲" else "技能",HORIZONTAL_ALIGNMENT_LEFT,-1,11,TEXT)
		if router.weapon_skill_cooldown_ratio>0:
			draw_arc(skill_center,hook_radius*.8-3,-PI/2,-PI/2+TAU*router.weapon_skill_cooldown_ratio,32,Color("91d6ff"),2)
	if not enabled:
		return
	for center: Vector2 in [left_center, right_center]:
		draw_circle(center, radius, Color(INK,0.10))
		draw_arc(center, radius, 0, TAU, 48, Color(MOSS,0.32), 2)
	draw_circle(left_center + _left_offset, radius * 0.25, Color(MOSS,0.38))
	draw_circle(right_center + _right_offset, radius * 0.25, Color(BRASS,0.38))
	if router.grapple_available:
		draw_circle(hook_center,hook_radius,Color(INK,0.18))
		draw_arc(hook_center,hook_radius,0,TAU,48,Color(BRASS,0.48),2)
		draw_circle(hook_center+_hook_offset,hook_radius*.25,Color(BRASS,0.42))
		draw_string(FONT,hook_center+Vector2(-20,5),"钩索",HORIZONTAL_ALIGNMENT_LEFT,-1,14)
	draw_circle(jump_center, jump_radius, Color(MOSS,0.30 if _captures.values().has(&"jump") else 0.16))
	draw_arc(jump_center,jump_radius,0,TAU,48,Color(BRASS,0.48),1)
	var font := FONT
	draw_string(font,jump_center+Vector2(-jump_radius,7),"跳跃",HORIZONTAL_ALIGNMENT_CENTER,jump_radius*2,20,TEXT)
	var aim_label := "瞄准" if session.controller.shoot_ability.enabled else "未拾枪"
	for stick: Dictionary in [{"at":_left_idle,"action":&"left","label":"移动"},{"at":_right_idle,"action":&"right","label":aim_label}]:
		if not stick.action in _captures.values():
			draw_string(font,stick.at+Vector2(-radius,7),stick.label,HORIZONTAL_ALIGNMENT_CENTER,radius*2,18,TEXT)
	if not _heal_label.is_empty():
		var active_heal:=session.focus_heal.available() and not router.aim_engaged
		draw_rect(healing_button,Color(INK,.78 if active_heal else .54))
		draw_rect(healing_button,Color(BRASS,.86 if active_heal else .36),false,2)
		draw_string(font,healing_button.position+Vector2(0,healing_button.size.y*.63),_heal_label,HORIZONTAL_ALIGNMENT_CENTER,healing_button.size.x,18,TEXT if active_heal else MOSS.darkened(.16))
	if pause_requested.has_connections():
		draw_rect(pause_button,Color(INK,.72))
		draw_string(font,pause_button.position+Vector2(0,pause_button.size.y*.64),"暂停",HORIZONTAL_ALIGNMENT_CENTER,pause_button.size.x,17,TEXT)
	if map_requested.has_connections() and not map_drawn_by_hud:
		draw_rect(map_button,Color(INK,.7))
		draw_string(font,map_button.position+Vector2(0,map_button.size.y*.65),"地图",HORIZONTAL_ALIGNMENT_CENTER,map_button.size.x,20,TEXT)
