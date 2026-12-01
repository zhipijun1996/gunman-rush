extends Node2D
## Horizontal walkable treads. The step-up assistance only runs beside a
## grounded player's leading foot; jumps, drops and recoil use normal physics.
@export var element_id := ""
@export var state_scope := "attempt"
@export var walk_under := false
@export var rise_to := Vector2(160, -96)

const STEP_HEIGHT := 8.0
var count: int
var step: Vector2
var controller: PlayerController
var foot_shape: CollisionShape2D

func _ready() -> void:
	count = ceili(-rise_to.y / STEP_HEIGHT)
	step = rise_to / count
	var tread := RectangleShape2D.new()
	tread.size = Vector2(absf(step.x) + 0.1, 3.0)
	for index in count:
		var body := StaticBody2D.new()
		body.position = Vector2(step.x * (index + 0.5), step.y * (index + 1) + 1.5)
		body.collision_layer = 1
		body.collision_mask = 0
		body.set_meta(&"stair_flight", self)
		var shape := CollisionShape2D.new()
		shape.shape = tread
		shape.one_way_collision = true
		shape.one_way_collision_margin = 1.0
		body.add_child(shape)
		add_child(body)
	process_physics_priority = 5

## The floor solver may only reach the next tread inside this flight. Once
## the trailing foot passes the last edge, walking off is an ordinary fall.
## The player traverses these treads at a measured walking pace along their
## incline. Feet still land on the individual, horizontal collision shapes.
func walking_speed(horizontal_speed: float) -> float:
	return horizontal_speed * 0.78 * absf(step.x) / step.length()

func surface_at(world_x: float) -> float:
	var index := clampi(floori((world_x - global_position.x) / step.x) + 1, 0, count)
	return global_position.y + index * step.y

## Interpolate between tread centres for the hips. The soles use surface_at()
## separately. At either end both height functions meet the adjoining landing.
func weight_height(world_x: float) -> float:
	var phase := (world_x - global_position.x) / step.x + 0.5
	return global_position.y + clampf(phase, 0.0, count) * step.y

func descending_snap(foot: Rect2, stride: float) -> float:
	if stride * step.x >= 0.0: return 0.0
	var uphill_edge := foot.end.x if step.x > 0.0 else foot.position.x
	var index := (uphill_edge + stride - global_position.x) / step.x
	if index < 0.0 or index >= count: return 0.0
	return -step.y * ceilf(absf(stride / step.x)) + 0.5

func element_bind(context: Dictionary) -> void:
	controller = context.controller
	foot_shape = controller.motor.get_node("CollisionShape2D")

func element_state() -> Dictionary:
	return {}

func element_restore(_data: Dictionary) -> void:
	pass

func _physics_process(delta: float) -> void:
	if not is_instance_valid(controller) or not controller.active: return
	var motor := controller.motor
	if not motor.grounded_contact() or motor.normal_velocity.y < 0 or motor.damage_remaining > 0 or motor.recoil_burst_remaining > 0: return
	var stride := motor.normal_velocity.x * delta
	if stride * step.x <= 0.0: return
	var box := foot_shape.global_transform * foot_shape.shape.get_rect()
	var leading := box.end.x if step.x > 0 else box.position.x
	var ratio := (leading - signf(step.x) - global_position.x) / step.x
	if ratio < 0 or ratio >= count + 1: return
	var next := mini(floori(ratio) + 1, count)
	# A lower through-street and an ascending flight can share one landing.
	# Walking stays on the street. Hold up while walking, or jump onto a
	# tread, to choose the staircase. Once aboard, ordinary walking suffices.
	if walk_under and box.end.y > global_position.y - 2.0 and controller.router.look_axis > -0.35:
		return
	var height := box.end.y - (global_position.y + next * step.y)
	if height < 0.25 or height > -step.y * (1.0 + ceilf(absf(stride / step.x))) + 0.65: return
	var motion := Vector2.UP * (height + 0.1)
	if not motor.test_move(motor.global_transform, motion):
		motor.move_and_collide(motion)

static func validate_configuration(p: Dictionary, _row: Dictionary, _doc: Dictionary) -> String:
	var raw: Variant = p.get("rise_to")
	if not WorldRoomValidation.vector(raw): return "stairs_require_rise"
	if raw[1] > -4 or raw[1] < -512 or absf(raw[0]) < ceilf(-raw[1] / STEP_HEIGHT) * 4 or absf(raw[0]) > 1024:
		return "stairs_run_out_of_range"
	return ""
