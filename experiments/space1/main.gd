extends Node2D
## Isolated room host. One controller step per production physics tick.

const SIZE := Vector2(2950, 1700)
const VIEW := Vector2(800, 450)
const PLAYER := preload("res://game/player/player.tscn")
const HERO := preload("res://art0/hero.gd")
const CONTROLS := preload("res://art0/controls.gd")
const DECOR := "res://space1/decor.gd"
const PILOT := "res://space1/pilot.gd"

var plan: Dictionary
var polys: Array[PackedVector2Array] = []
var player: PlayerMotor
var actor: PlayerController
var camera: Camera2D
var tick := 0
var collected := false
var exit_id := 0
var port := 1
var unlocked := false
var pilot: Node
var controls
var decor
var hero
var atlas := false
var prize: Vector2
var follow: Vector2

func _ready() -> void:
	var case_name := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--case="): case_name = arg.trim_prefix("--case=")
		if arg.begins_with("--port="): port = arg.trim_prefix("--port=").to_int()
		if arg == "--atlas": atlas = true
		if arg == "--unlocked": unlocked = true
	plan = _read_plan()
	if not plan.has_all(["spawns", "ground", "ledges", "hooks", "prize"]) or plan.spawns.size() != 4:
		push_error("Expected four spawns, ground, ledges, hooks and prize in res://space1/layout.json")
		set_physics_process(false)
		get_tree().quit(2)
		return
	prize = Vector2(plan.prize[0], plan.prize[1])
	if not _build_room():
		set_physics_process(false)
		get_tree().quit(2)
		return
	player = PLAYER.instantiate()
	add_child(player)
	player.get_node("CourierVisual").hide()
	player.get_node("PlayerFeedback").hide()
	actor = player.get_node("Controller")
	actor.set_physics_process(false)
	if atlas or not case_name.is_empty():
		for adapter in ["KeyboardMouseAdapter", "GamepadAdapter"]:
			player.get_node(adapter).process_mode = Node.PROCESS_MODE_DISABLED
	hero = HERO.new()
	player.add_child(hero)
	hero.setup(actor)
	camera = Camera2D.new()
	camera.zoom = Vector2(1.6, 1.6)
	if atlas:
		var fit := get_viewport_rect().size / SIZE
		camera.zoom = Vector2.ONE * minf(fit.x, fit.y)
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	add_child(camera)
	restart(port, unlocked)
	# Headless route probes can run while the visual scripts are being authored.
	if DisplayServer.get_name() != "headless" or OS.get_cmdline_user_args().has("--with-decor"):
		decor = load(DECOR).new()
		decor.z_index = -5
		add_child(decor)
		decor.setup(self)
	if atlas: return
	if not case_name.is_empty():
		pilot = load(PILOT).new()
		add_child(pilot)
		pilot.configure(self, case_name)
	else:
		controls = CONTROLS.new()
		add_child(controls)
		controls.setup(self)

func _read_plan() -> Dictionary:
	var source := FileAccess.open("res://space1/layout.json", FileAccess.READ)
	if not source: return {}
	var parsed = JSON.parse_string(source.get_as_text())
	return parsed if parsed is Dictionary else {}

func _vertices(raw: Variant) -> PackedVector2Array:
	var points := PackedVector2Array()
	if not raw is Array: return points
	for pair in raw:
		if not pair is Array or pair.size() != 2: return PackedVector2Array()
		for value in pair:
			if typeof(value) not in [TYPE_INT, TYPE_FLOAT]: return PackedVector2Array()
		var point := Vector2(pair[0], pair[1])
		if not point.is_finite() or points.has(point): return PackedVector2Array()
		points.append(point)
	var area := 0.0
	for i in points.size():
		area += points[i - 1].cross(points[i])
		for j in range(i + 2, points.size()):
			if i == 0 and j == points.size() - 1: continue
			if Geometry2D.segment_intersects_segment(points[i - 1], points[i], points[j - 1], points[j]) != null:
				return PackedVector2Array()
	if points.size() < 3 or is_zero_approx(area) or Geometry2D.triangulate_polygon(points).is_empty():
		return PackedVector2Array()
	return points

func _build_room() -> bool:
	if not plan.get("polys", []) is Array:
		push_error("Expected polys to be an array")
		return false
	for raw in plan.get("polys", []):
		var points := _vertices(raw)
		if points.is_empty():
			push_error("Invalid solid in polys[%d]. Use simple outlines without repeating the first point." % polys.size())
			return false
		polys.append(points)
		var body := StaticBody2D.new()
		var collision := CollisionPolygon2D.new()
		collision.build_mode = CollisionPolygon2D.BUILD_SOLIDS
		collision.polygon = points
		body.add_child(collision)
		add_child(body)
	for rect in plan.ground:
		_solid(Rect2(rect[0], rect[1], rect[2], rect[3]))
	for ledge in plan.ledges:
		_solid(Rect2(ledge[0], ledge[1], ledge[2], 10), true)
	# v45 construction.opening_world, in port order: bottom, right, top, left.
	for edge in [
		Rect2(-64, 1700, 764, 64), Rect2(1100, 1700, 1914, 64),
		Rect2(2950, 0, 64, 550), Rect2(2950, 950, 64, 750),
		Rect2(-64, -64, 1139, 64), Rect2(1425, -64, 1589, 64),
		Rect2(-64, 0, 64, 575), Rect2(-64, 925, 64, 775)]:
		_solid(edge)
	for point in plan.hooks:
		var anchor := GrappleAnchor.new()
		anchor.position = Vector2(point[0], point[1])
		anchor.hang_enabled = true
		anchor.hide()
		add_child(anchor)
	return true

func _solid(rect: Rect2, one_way := false) -> void:
	var body := StaticBody2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	collision.shape = shape
	collision.one_way_collision = one_way
	body.position = rect.get_center()
	body.add_child(collision)
	if one_way: body.add_to_group(&"one_way_platform")
	add_child(body)

func restart(entry: int = 1, with_gear: bool = false) -> void:
	port = clampi(entry, 1, 4)
	collected = false
	exit_id = 0
	tick = 0
	var spawn: Array = plan.spawns[port - 1]
	actor.reset_at(Vector2(spawn[0], spawn[1]))
	gear(with_gear, with_gear)
	hero.reset(port)
	_pan(0.0, true)
	if decor != null: decor.queue_redraw()

func gear(wall: bool, hook: bool) -> void:
	actor.traversal.grant(&"wall_climb", wall)
	actor.traversal.grant(&"grapple", hook)
	actor.router.grapple_available = hook
	unlocked = wall and hook

func _physics_process(delta: float) -> void:
	if atlas: return
	if exit_id == 0:
		if pilot: pilot.before()
		actor._physics_process(delta)
		_observe()
		_pan(delta)
		hero.advance(delta)
	if pilot: pilot.after()
	tick += 1

func _observe() -> void:
	var here := player.position
	if not collected:
		var body := Rect2(here - Vector2(12, 18), Vector2(24, 36))
		if prize.distance_to(prize.clamp(body.position, body.end)) <= 12:
			collected = true
			hero.pickup = 0.5
			if decor != null: decor.queue_redraw()
	if here.y >= SIZE.y: exit_id = 1
	elif here.x >= SIZE.x: exit_id = 2
	elif here.y <= 0: exit_id = 3
	elif here.x <= 0: exit_id = 4
	if exit_id != 0:
		actor.router.clear("exit")
		actor.active = false

func _framing_target(here: Vector2) -> Vector2:
	# Keep both destinations visible before take-off, tapering the lead on
	# descent into the channel. No dependency on the approach or gear state.
	var x := here.x
	var y := here.y
	var target := here
	var shoulder := smoothstep(930, 1170, x) * (1.0 - smoothstep(1350, 1600, x))
	shoulder *= smoothstep(510, 700, y) * (1.0 - smoothstep(845, 1030, y))
	target.x += shoulder * (95.0 + 35.0 * (1.0 - smoothstep(1200, 1280, x)))
	target.y += shoulder * clampf(907.0 - y, 0, 115)
	var lower := smoothstep(1260, 1390, x) * (1.0 - smoothstep(1470, 1650, x))
	target.x += lower * smoothstep(845, 965, y) * (1.0 - smoothstep(1090, 1310, y)) * 60.0
	var lip := 1.0 - smoothstep(110, 265, absf(x - 605))
	lip *= 1.0 - smoothstep(75, 245, absf(y - 1030))
	target += lip * Vector2(-70, -105)
	var pool := 1.0 - smoothstep(105, 365, absf(x - 1510))
	target.x += 90.0 * pool * smoothstep(1280, 1540, y)
	var crown := 1.0 - smoothstep(125, 370, absf(x - prize.x))
	target.y += crown * clampf((710.0 - y) * 0.55, -105, 95)
	return target

func _pan(delta: float, snap := false) -> void:
	var p := player.position
	var desired := _framing_target(p)
	if snap:
		follow = desired
	else:
		var dead := Vector2(8, 40) * (1.0 - smoothstep(0, 60, desired.distance_to(p)))
		var target := follow.clamp(desired - dead, desired + dead)
		follow = follow.lerp(target, 1.0 - exp(-10 * delta))
		follow = follow.clamp(p - Vector2(145, 110), p + Vector2(145, 115))
	camera.position = SIZE * 0.5 if atlas else follow.clamp(VIEW * 0.5, SIZE - VIEW * 0.5)
	camera.force_update_scroll()
