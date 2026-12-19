extends Node2D

const SIZE := Vector2(2950,1700)
const VIEW := Vector2(800,450)
const PLAYER := preload("res://game/player/player.tscn")

var plan: Dictionary
var player: PlayerMotor
var actor: PlayerController
var beast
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
	plan = JSON.parse_string(FileAccess.get_file_as_string("res://art0/layout.json"))
	prize = Vector2(plan.prize[0],plan.prize[1])
	_build_room()
	player = PLAYER.instantiate()
	add_child(player)
	player.get_node("CourierVisual").hide()
	player.get_node("PlayerFeedback").hide()
	actor = player.get_node("Controller")
	# The lab orders the beast, controller and observations within one tick.
	actor.set_physics_process(false)
	if atlas or not case_name.is_empty():
		for adapter in ["KeyboardMouseAdapter", "GamepadAdapter"]:
			player.get_node(adapter).process_mode = Node.PROCESS_MODE_DISABLED
	hero = load("res://art0/hero.gd").new()
	player.add_child(hero)
	hero.setup(actor)
	camera = Camera2D.new()
	camera.zoom = Vector2(1280.0,720.0)/SIZE if atlas else Vector2(1.6,1.6)
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	add_child(camera)
	restart(port,unlocked)
	beast = load("res://art0/beast.gd").new()
	add_child(beast)
	beast.setup(plan,player)
	decor = load("res://art0/decor.gd").new()
	decor.z_index = -5
	add_child(decor)
	decor.setup(self)
	if atlas: return
	if not case_name.is_empty():
		pilot = load("res://art0/pilot.gd").new()
		add_child(pilot)
		pilot.configure(self,case_name)
	else:
		controls = load("res://art0/controls.gd").new()
		add_child(controls)
		controls.setup(self)

func _build_room() -> void:
	for rect in plan.ground:
		_solid(Rect2(rect[0],rect[1],rect[2],rect[3]))
	for ledge in plan.ledges:
		_solid(Rect2(ledge[0],ledge[1],ledge[2],10),true)
	# Outside the play space, leave the four actual seams open.
	for edge in [
		Rect2(-64,-64,1139,64), Rect2(1425,-64,1589,64),
		Rect2(-64,1700,764,64), Rect2(1100,1700,1914,64),
		Rect2(-64,0,64,575), Rect2(-64,925,64,775),
		Rect2(2950,0,64,550), Rect2(2950,950,64,750)]:
		_solid(edge)
	for point in plan.hooks:
		var anchor := GrappleAnchor.new()
		anchor.position = Vector2(point[0],point[1])
		anchor.hang_enabled = true
		anchor.hide()
		add_child(anchor)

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
	port = clampi(entry,1,4)
	collected = false
	exit_id = 0
	tick = 0
	var spawn: Array = plan.spawns[port-1]
	actor.reset_at(Vector2(spawn[0],spawn[1]))
	gear(with_gear,with_gear)
	if beast != null: beast.reset()
	hero.reset(port)
	_pan(0.0,true)
	if decor != null: decor.queue_redraw()

func gear(wall: bool, hook: bool) -> void:
	actor.traversal.grant(&"wall_climb",wall)
	actor.traversal.grant(&"grapple",hook)
	actor.router.grapple_available = hook
	unlocked = wall and hook

func _physics_process(delta: float) -> void:
	if atlas: return
	if exit_id == 0:
		if pilot: pilot.before()
		beast.advance(delta)
		actor._physics_process(delta)
		_observe()
		_pan(delta)
		hero.advance(delta)
	if pilot: pilot.after()
	tick += 1

func _observe() -> void:
	var here := player.position
	if not collected:
		var body := Rect2(here-Vector2(12,18),Vector2(24,36))
		if prize.distance_to(prize.clamp(body.position,body.end)) <= 12:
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

func _pan(delta: float, snap := false) -> void:
	# Keep the bottom of the notch in view on both summits. The camera
	# tolerates small height changes and catches long drops without a cut.
	var p := player.position
	var near_prize := 1.0 - smoothstep(220,400,absf(p.x-prize.x))
	var desired := p
	var peak_frame := prize.y - VIEW.y*.5 + 48
	desired.y = lerpf(p.y,maxf(p.y,peak_frame),near_prize)
	if snap:
		follow = desired
	else:
		var dead := Vector2(8,40)
		var target := follow.clamp(desired-dead, desired+dead)
		target.y = maxf(target.y,desired.y-dead.y*(1.0-near_prize))
		follow = follow.lerp(target,1.0-exp(-10*delta))
		follow = follow.clamp(p-Vector2(145,110),p+Vector2(145,115))
	camera.position = SIZE*0.5 if atlas else follow.clamp(VIEW*0.5,SIZE-VIEW*0.5)
	camera.force_update_scroll()
