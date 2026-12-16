extends Node2D
## Standalone room. The production controller owns every move_and_slide call.
const PLAYER := preload("res://game/player/player.tscn")
const HERO := preload("res://art0/hero.gd")
# Both the touch retry and R start a new attempt. Port changes retain progress.
class Controls extends "res://art0/controls.gd":
	func _input(event: InputEvent) -> void:
		var retry := false
		if event is InputEventKey and event.pressed and not event.echo:
			retry = (event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode) == KEY_R
		elif event is InputEventMouseButton or event is InputEventScreenTouch:
			retry = _hit(event.position) == 5
		room.fresh_retry = retry
		super._input(event)
		room.fresh_retry = false

const LAYOUT := "res://space2/layout.json"
const SPAWNS := [Vector2(934,1638), Vector2(2860,834), Vector2(1250,82), Vector2(70,750)]
const SIZE := Vector2(2950,1700)
const HALF_VIEW := Vector2(400,225)
const ATLAS_SIZE := Vector2i(4720,2720)
const BORDERS := [
	Rect2(0,1700,700,64), Rect2(1100,1700,1850,64),
	Rect2(2950,0,64,550), Rect2(2950,950,64,750),
	Rect2(0,-64,1075,64), Rect2(1425,-64,1525,64),
	Rect2(-64,0,64,575), Rect2(-64,925,64,775),
]

var layout: Dictionary = {}
var actor: PlayerController
var player: PlayerMotor
var hero := HERO.new()
var camera := Camera2D.new()
var hooks: Array[GrappleAnchor] = []
var mechanism
var ferry
var sound
var hazard
var decor
var pilot
var port := 1
var unlocked := false
var collected := false
var exit_id := 0
var atlas := false
var tick := 0
var fresh_retry := false
var latch := Rect2(129,575,10,193)
var latch_open := false
var _bar: StaticBody2D
var _hook_gate: StaticBody2D
var _focus := Vector2.ZERO
var _lead := 0.0
var _climb_x := 0.0
var _climb_time := 0.0

func _ready() -> void:
	Engine.physics_ticks_per_second = 60
	process_physics_priority = 200
	var case_name := ""
	for arg in OS.get_cmdline_user_args():
		if arg == "--atlas": atlas = true
		if arg.begins_with("--case="): case_name = arg.trim_prefix("--case=")
	var window := get_window()
	window.content_scale_size = ATLAS_SIZE if atlas else Vector2i(1280,720)
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	if atlas: window.size = ATLAS_SIZE
	camera.zoom = Vector2(1.6,1.6)
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	add_child(camera)
	camera.make_current()
	var spec: Variant = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT))
	if not spec is Dictionary:
		push_error("Missing or invalid layout.json")
		get_tree().quit(1)
		return
	layout = spec
	for key in ["solid","oneway","poly","hooks","items","devices"]:
		if not layout.has(key): layout[key] = []
	_build_collision()
	player = PLAYER.instantiate()
	player.collision_mask |= TraversalMechanism.SHOT_ONLY_LAYER
	player.position = SPAWNS[0]
	add_child(player)
	actor = player.get_node("Controller")
	player.get_node("CourierVisual").hide()
	player.get_node("PlayerFeedback").hide()
	player.add_child(hero)
	hero.z_index = 10
	hero.setup(actor)
	actor.traversal.hook_contact.connect(_pull_latch)
	mechanism = _module("mechanism")
	ferry = _module("ferry")
	hazard = _module("hazard")
	decor = _module("decor")
	if mechanism:
		mechanism.z_index = 5
		mechanism.setup(self)
	if ferry: ferry.setup(self)
	if hazard:
		hazard.z_index = 6
		hazard.setup(self)
	if decor:
		for anchor in hooks: anchor.hide()
		decor.setup(self)
	if (case_name.is_empty() and not atlas) or not OS.get_environment("SPACE_FRAMES").is_empty():
		sound = _module("sound")
		if sound: sound.setup(self)
	restart(1, false)
	if not case_name.is_empty():
		pilot = _module("pilot")
		if not pilot:
			push_error("--case requires pilot.gd")
			get_tree().quit(1)
			return
		pilot.setup(self, case_name)
		# This signal runs before any node physics callback, including Controller.
		get_tree().physics_frame.connect(_before)
	elif atlas:
		actor.active = false
	else:
		var controls := Controls.new()
		add_child(controls)
		controls.setup(self)

func _module(id: String) -> Node:
	var path := "res://space2/%s.gd" % id
	var script := load(path) as Script if ResourceLoader.exists(path) else null
	if not script or not script.can_instantiate():
		push_error("Cannot load room module " + path)
		get_tree().quit(1)
		return null
	var instance: Node = script.new()
	instance.name = id
	add_child(instance)
	return instance

func _build_collision() -> void:
	for border in BORDERS: add_box(border)
	_hook_gate = add_box(Rect2(-64,575,64,350))
	# The bars block movement but must not consume the hook sweep ahead of the ring.
	_bar = add_box(latch)
	_bar.collision_layer = TraversalMechanism.SHOT_ONLY_LAYER
	for key in ["solid","oneway"]:
		for box in layout[key]:
			add_box(Rect2(box[0],box[1],box[2],box[3]), key == "oneway")
	for points in layout.poly:
		var body := StaticBody2D.new()
		var shape := CollisionPolygon2D.new()
		shape.polygon = _polygon(points)
		body.add_child(shape)
		add_child(body)
	for point in layout.hooks:
		var anchor := GrappleAnchor.new()
		anchor.element_id = "anchor_%d" % hooks.size()
		anchor.position = Vector2(point[0],point[1])
		anchor.hang_enabled = point.size() > 2 and point[2]
		add_child(anchor)
		hooks.append(anchor)

func _polygon(points: Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point in points: result.append(Vector2(point[0],point[1]))
	return result

func add_box(rect: Rect2, one_way := false) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = rect.get_center()
	var box := RectangleShape2D.new()
	box.size = rect.size
	var shape := CollisionShape2D.new()
	shape.name = "CollisionShape2D"
	shape.shape = box
	shape.one_way_collision = one_way
	if one_way: body.add_to_group(&"one_way_platform")
	body.add_child(shape)
	add_child(body)
	return body

func _pull_latch(_at: Vector2) -> void:
	if hooks.is_empty() or actor.traversal.hook_target != hooks[0]: return
	_set_latch(true)

func _set_latch(open: bool) -> void:
	latch_open = open
	_bar.collision_layer = 0 if open else TraversalMechanism.SHOT_ONLY_LAYER
	queue_redraw()
	if decor: decor.queue_redraw()

func restart(entry: int, equipped: bool, fresh := false) -> void:
	port = entry
	exit_id = 0
	collected = false
	actor.reset_at(SPAWNS[port - 1])
	_set_latch(false)
	gear(equipped, equipped)
	hero.reset(port)
	for anchor in hooks: anchor.reset_attempt()
	if mechanism: mechanism.reset(fresh or fresh_retry)
	if hazard: hazard.reset(fresh or fresh_retry)
	if ferry: ferry.reset(fresh or fresh_retry)
	if sound: sound.reset(fresh or fresh_retry)
	_lead = 0.0
	_climb_time = 0.0
	_focus = player.position.clamp(HALF_VIEW, SIZE - HALF_VIEW)
	camera.position = SIZE * 0.5 if atlas else _focus
	camera.force_update_scroll()

func gear(wall: bool, hook: bool) -> void:
	unlocked = wall or hook
	actor.traversal.grant(&"wall_climb", wall)
	actor.traversal.grant(&"grapple", hook)
	actor.router.grapple_available = hook
	_hook_gate.collision_layer = 0 if hook else 1
	_hook_gate.collision_mask = 0 if hook else 1
	queue_redraw()
	if decor: decor.queue_redraw()

func _before() -> void:
	pilot.before(tick)

func _physics_process(delta: float) -> void:
	if exit_id == 0 and actor.active:
		if hazard: hazard.advance(delta)
		if mechanism: mechanism.advance(delta)
		if ferry: ferry.advance(delta)
		hero.advance(delta)
		_check_exit(player.position)
		if not atlas: _follow(delta)
	if decor: decor.advance(delta)
	if sound: sound.advance()
	if pilot: pilot.after(tick)
	tick += 1

func _check_exit(point: Vector2) -> void:
	if point.y >= SIZE.y and point.x >= 700 and point.x <= 1100: exit_id = 1
	elif point.x >= SIZE.x and point.y >= 550 and point.y <= 950: exit_id = 2
	elif point.y <= 0 and point.x >= 1075 and point.x <= 1425: exit_id = 3
	elif point.x <= 0 and point.y >= 575 and point.y <= 925 and actor.traversal.hook_enabled: exit_id = 4
	if exit_id:
		actor.active = false
		actor.router.clear("exit")

func _follow(delta: float) -> void:
	# Filter the target, not the player. A small dead zone absorbs floor contact
	# noise. Constrain lag during a fast fall or burst so the landing stays visible.
	var at := player.position
	# Read continuous running speed only. Recoil and quick reversals should
	# never snap the camera toward a new heading.
	_lead = lerpf(_lead, player.normal_velocity.x * 0.34, 1.0 - exp(-4.0 * delta))
	var shaft := 1.0 - smoothstep(90.0,250.0,absf(at.x - 1836.0))
	var look_up := shaft * (1.0 - smoothstep(48.0,210.0,absf(at.y - 1219.0)))
	# The hinges below the bridge should enter the shot before the surface parts.
	# Keep the upper stone framed on approach. Ease the camera down only for
	# runners on the bridge, never for the shortcut or for the higher jump.
	var reveal := 0.0
	if mechanism and mechanism.bridge_state != 0:
		reveal = shaft * (1.0 - smoothstep(34.0, 120.0, absf(at.y - 986.0)))
	var well := (1.0 - smoothstep(170.0,350.0,absf(at.x - 934.0))) * (1.0 - smoothstep(28.0,128.0,absf(at.y - 1290.0)))
	# On the right landing, show the clapper before the player chooses
	# between the upper ledge on the left and the doorway to the right.
	var porch := (1.0 - smoothstep(100.0,220.0,absf(at.x - 2645.0))) * (1.0 - smoothstep(32.0,180.0,absf(at.y - 1032.0)))
	var target := at + Vector2(_lead - 48.0*porch, 98.0*reveal - 50.0*look_up + 74.0*well - 180.0*porch)
	var slack := Vector2(19,25)
	_focus = _focus.clamp(target - slack, target + slack).clamp(HALF_VIEW, SIZE - HALF_VIEW)
	# Each kick includes a brief free-flight phase before the next attachment.
	# Keep the same framing through that phase, then resume ordinary tracking
	# on landing, steering away, or actually leaving the wall.
	var climb := actor.traversal
	_climb_time = maxf(0.0, _climb_time - delta)
	if climb.state == &"wall_attach":
		if _climb_time == 0.0:
			var middle := at.x + climb.wall_normal * 23.0
			_climb_x = clampf(camera.position.x, middle - 48.0, middle + 48.0)
		_climb_time = 0.45
	if player.grounded_contact() or not climb.wall_enabled or actor.router.axis * climb.wall_normal > 0.1 or absf(at.x - _climb_x) > 105.0:
		_climb_time = 0.0
	if _climb_time > 0.0:
		_lead = 0.0
		_focus.x = _climb_x
	var lag := Vector2(145,98 + 62*porch)
	var next := camera.position.lerp(_focus, 1.0 - exp(-10.0 * delta))
	camera.position = next.clamp(at - lag, at + lag).clamp(HALF_VIEW, SIZE - HALF_VIEW)
	camera.force_update_scroll()

func _draw() -> void:
	if decor: return
	draw_rect(Rect2(Vector2.ZERO,SIZE),Color("182431"))
	for key in ["solid","oneway"]:
		for box in layout[key]:
			draw_rect(Rect2(box[0],box[1],box[2],box[3]),Color("9eafb5") if key == "solid" else Color("61cbd1"))
	for points in layout.poly: draw_colored_polygon(_polygon(points),Color("9eafb5"))
	for border in BORDERS: draw_rect(border.grow(3),Color("9eafb5"))
	if not latch_open: draw_rect(latch,Color("61cbd1"))
	if not actor.traversal.hook_enabled: draw_line(Vector2(2,575),Vector2(2,925),Color("61cbd1"),4)
