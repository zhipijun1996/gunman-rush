extends Node2D
## Isolated P07 scene. Movement and input sampling belong to player.tscn.
const PLAYER := preload("res://game/player/player.tscn")
const VIEW := preload("res://art2/actor.gd")
const CONTROLS := preload("res://crosswind/controls.gd")
const LAYOUT := "res://crosswind/layout.json"
const HALF_VIEW := Vector2(400,225)
const ZOOM := 1.6

var layout: Dictionary
var size_world: Vector2
var borders: Array[Rect2] = []
var player: PlayerMotor
var actor: PlayerController
var player_view := VIEW.new()
var hero := preload("res://art0/hero.gd").new()
var camera := Camera2D.new()
var hooks: Array[GrappleAnchor] = []
var mechanics
var decor
var pilot
var port := 1
var exit_id := 0
var atlas := false
var art := false
var tick := 0
var _focus := Vector2.ZERO
var _lead := 0.0

func _ready() -> void:
	Engine.physics_ticks_per_second = 60
	process_physics_priority = 200
	var case_name := ""
	for arg in OS.get_cmdline_user_args():
		if arg == "--atlas": atlas = true
		if arg == "--art": art = true
		if arg.begins_with("--case="): case_name = arg.trim_prefix("--case=")
	var spec: Variant = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT))
	if not spec is Dictionary:
		push_error("Missing or invalid P07 layout")
		get_tree().quit(1)
		return
	layout = spec
	for key in ["solid","oneway","hooks"]:
		if not layout.has(key): layout[key] = []
	size_world = Vector2(layout["size"][0], layout["size"][1])
	_setup_camera()
	_setup_player()
	_build_collision()
	if ResourceLoader.exists("res://crosswind/mechanics.gd"):
		mechanics = _module("mechanics")
		if not mechanics: return
		mechanics.z_index = 6
		mechanics.setup(self)
	decor = _module("art" if art else "grey")
	if not decor: return
	decor.setup(self)
	restart(1, false, true)
	if atlas or not case_name.is_empty():
		# Keep physical input from contaminating replay traces.
		for adapter in ["KeyboardMouseAdapter","GamepadAdapter"]:
			player.get_node(adapter).process_mode = Node.PROCESS_MODE_DISABLED
	if not case_name.is_empty():
		pilot = _module("pilot")
		if not pilot: return
		pilot.setup(self, case_name)
		get_tree().physics_frame.connect(_before)
	elif atlas:
		actor.active = false
	else:
		var controls := CONTROLS.new()
		controls.room = self
		add_child(controls)

func _setup_camera() -> void:
	var window := get_window()
	window.content_scale_size = Vector2i(size_world * ZOOM) if atlas else Vector2i(1280,720)
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	if atlas: window.size = window.content_scale_size
	camera.zoom = Vector2.ONE * ZOOM
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	add_child(camera)
	camera.make_current()

func _setup_player() -> void:
	player = PLAYER.instantiate()
	player.collision_mask |= TraversalMechanism.SHOT_ONLY_LAYER
	player.position = _spawn(1)
	add_child(player)
	actor = player.get_node("Controller")
	# art2.install retires the Space2 marker and its shot listener. Install it
	# before adding any terrain, rules or scenery so those nodes stay visible.
	player.add_child(hero)
	hero.setup(actor)
	player_view.install(self)
	add_child(player_view)

func _module(id: String) -> Node:
	var script := load("res://crosswind/%s.gd" % id) as Script
	if not script or not script.can_instantiate():
		push_error("Cannot load P07 module " + id)
		get_tree().quit(1)
		return null
	var node: Node = script.new()
	node.name = id
	add_child(node)
	return node

func _build_collision() -> void:
	# P07 has exactly one opening on each side and a closed roof and floor.
	var w := size_world.x
	var h := size_world.y
	borders.append(Rect2(0,-64,w,64))
	borders.append(Rect2(0,h,w,64))
	for door in layout.exits:
		var x := -64.0 if door[0] == "left" else w
		if door[1] > 0: borders.append(Rect2(x,0,64,door[1]))
		if door[2] < h: borders.append(Rect2(x,door[2],64,h-door[2]))
	for border in borders: add_box(border)
	for key in ["solid","oneway"]:
		for box in layout[key]:
			add_box(Rect2(box[0],box[1],box[2],box[3]), key == "oneway")
	for point in layout.hooks:
		var anchor := GrappleAnchor.new()
		anchor.element_id = "anchor_%d" % hooks.size()
		anchor.position = Vector2(point[0],point[1])
		anchor.hang_enabled = point.size() > 2 and point[2]
		add_child(anchor)
		hooks.append(anchor)
		if art: anchor.hide()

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

func _spawn(entry: int) -> Vector2:
	var point: Array = layout.spawns[entry-1]
	return Vector2(point[0],point[1])

func restart(entry: int, equipped: bool, fresh := false) -> void:
	port = entry
	exit_id = 0
	actor.reset_at(_spawn(entry))
	gear(equipped, equipped)
	for anchor in hooks: anchor.reset_attempt()
	if mechanics: mechanics.reset(fresh)
	_lead = 0.0
	_focus = player.position.clamp(HALF_VIEW, size_world - HALF_VIEW)
	camera.position = size_world * 0.5 if atlas else _focus
	camera.force_update_scroll()

func gear(wall: bool, hook: bool) -> void:
	actor.traversal.grant(&"wall_climb", wall)
	actor.traversal.grant(&"grapple", hook)
	actor.router.grapple_available = hook

func _before() -> void:
	pilot.before(tick)

func _physics_process(delta: float) -> void:
	if exit_id == 0 and actor.active:
		if mechanics: mechanics.advance(delta)
		_check_exit(player.position)
		if not atlas: _follow(delta)
	if decor: decor.advance(delta)
	if pilot: pilot.after(tick)
	tick += 1

func _check_exit(at: Vector2) -> void:
	if at.x > 0 and at.x < size_world.x: return
	var right := at.x >= size_world.x
	if right and (not mechanics or not mechanics.cleared): return
	var door: Array = layout.exits[1 if right else 0]
	if at.y < door[1] or at.y > door[2]: return
	exit_id = 2 if right else 1
	actor.active = false
	actor.router.clear("exit")

func _follow(delta: float) -> void:
	# Smooth the lead separately from the motion of the camera. Only ordinary
	# walking changes the heading. The lag limit keeps long falls in view.
	var at := player.position
	_lead = lerpf(_lead, player.normal_velocity.x * 0.34, 1.0 - exp(-4.0 * delta))
	var target := at + Vector2(_lead, 0)
	var slack := Vector2(19,25)
	_focus = _focus.clamp(target - slack, target + slack).clamp(HALF_VIEW, size_world - HALF_VIEW)
	var lag := Vector2(145,98)
	var framing := _focus
	if mechanics:
		# Keep both the diver and its landing in the shot across the wing gap.
		# The upper lip is a stable horizon even when the player hops over it.
		var teeth: Rect2 = mechanics.slots[1]
		var lip := teeth.position.y - 185.0
		var basin := smoothstep(teeth.position.x - 310, teeth.position.x - 170, at.x) \
			* (1.0 - smoothstep(teeth.end.x - 40, teeth.end.x + 165, at.x))
		var depth := smoothstep(lip, teeth.position.y + 40, at.y)
		var horizon := minf(lip + 95.0 * depth, at.y + 100.0)
		framing.y = lerpf(framing.y, horizon, basin)
		# The lower bowl is asymmetric. Show the far gate while the player
		# sidesteps or recoils back to the near bank, then ease out on either rim.
		var near_edge := teeth.position.x + 28.0 - depth * 180.0
		var crossing := smoothstep(near_edge - 110, near_edge + 100, at.x) * basin
		var overlook: float = mechanics.gates[1].end.x - HALF_VIEW.x + 44.0
		framing.x = lerpf(framing.x, maxf(framing.x, overlook), crossing)
		lag += Vector2(148.0 * crossing, 54.0 * basin)
	var next := camera.position.lerp(framing, 1.0 - exp(-10.0 * delta))
	camera.position = next.clamp(at - lag, at + lag).clamp(HALF_VIEW, size_world - HALF_VIEW)
	camera.force_update_scroll()
