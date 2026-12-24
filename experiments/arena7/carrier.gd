extends Node
## P07 experiment only. Retain each V45 deck, solver and safety sweep.
## Replace its periodic drive with room-local load and accepted victory state.

const WON := "encounter_P07_clear"
var visit: OrdinaryRoomSession
var left: WorldDandelionPlatform
var center: WorldDandelionPlatform
var right: WorldDandelionPlatform
var weights: Array[CharacterBody2D] = []
var loaded := {}
var previous_top: float

func attach(session: OrdinaryRoomSession) -> void:
	visit = session
	process_physics_priority = -100
	var nodes := session.room.element_runtime.nodes
	left = nodes["west_lift"]
	center = nodes["middle"]
	right = nodes["east_lift"]
	for deck: WorldDandelionPlatform in [left,center,right]:
		deck.set_physics_process(false)
		loaded[deck.element_id] = false
		# No head-sized cavity below a raised deck. The skirt occupies only
		# the well and overlaps its solid floor throughout the stroke.
		var skirt := CollisionShape2D.new()
		skirt.name = "Skirt"
		var rect := RectangleShape2D.new()
		rect.size = Vector2(deck.platform_size.x,deck.max_sink + 10.0)
		skirt.shape = rect
		skirt.position.y = (deck.platform_size.y + rect.size.y)*.5
		deck.add_child(skirt)
		deck.sink = deck.max_sink if deck == right and not session.state.has(WON) else 0.0
		deck.position = deck.origin + Vector2.DOWN*deck.sink
		deck.queue_redraw()
	previous_top = center_top()

func register_weight(body: CharacterBody2D) -> void:
	if not weights.has(body):
		weights.append(body)

func center_top() -> float:
	return center.global_position.y - center.platform_size.y*.5

func on_exit_plate() -> bool:
	return right.carries_player()

func _return_pad() -> bool:
	var player := visit.player
	if not player.grounded_contact() or visit.controller.actor_resources.health.terminal: return false
	var foot := player.get_node("CollisionShape2D") as CollisionShape2D
	var box := foot.global_transform * foot.shape.get_rect()
	return absf(box.end.y-622.0) < .25 and box.end.x > 368 and box.position.x < 420

func _enemy_load() -> bool:
	for i in range(weights.size()-1,-1,-1):
		var body := weights[i]
		if not is_instance_valid(body) or not body.is_inside_tree():
			weights.remove_at(i)
			continue
		if body.collision_layer == 0: continue
		# move_attack() uses move_and_collide. A previous slide list and
		# is_on_floor() can both stay populated throughout an entire jump.
		# AnimatableBody publishes its next pose before riders move. Recast
		# the actual sole against the same top it could touch last step.
		var sole := body.get_node("CollisionShape2D") as CollisionShape2D
		var box := sole.global_transform * sole.shape.get_rect()
		var reach := body.safe_margin*2 + .01
		if absf(box.end.y-previous_top) > reach: continue
		var probe := body.global_transform
		probe.origin.y += center_top()-previous_top
		var support := KinematicCollision2D.new()
		if body.test_move(probe,Vector2.DOWN*reach,support):
			if support.get_collider() == center and support.get_normal().y < -.7: return true
	return false

# At a flush wall the ordinary rider margin can overlap solid terrain
# sideways. Repeat both vertical sweeps with exact shapes, retaining the
# pending lift. The production motor and its own margin remain unchanged.
func _clear_at_wall(deck: WorldDandelionPlatform, target: Vector2) -> bool:
	var rider := visit.player
	if not rider.grounded_contact(): return false
	var sole := rider.get_node("CollisionShape2D") as CollisionShape2D
	var box := sole.global_transform * sole.shape.get_rect()
	var top := deck.global_position.y - deck.platform_size.y*.5
	# At a wall the solver may publish only a side slide, even while
	# the rider is grounded. Require the sole to touch the last top.
	if not deck.carries_player():
		if deck != right or target.y >= deck.position.y: return false
		if absf(box.get_center().x-deck.global_position.x) >= deck.platform_size.x*.5: return false
		if absf(box.end.y-top) > (deck.position.y-target.y)+rider.safe_margin*2: return false
	var world := deck.get_world_2d().direct_space_state
	var cast := PhysicsShapeQueryParameters2D.new()
	cast.collision_mask = 1
	cast.exclude = [rider.get_rid(),deck.get_rid()]
	for shape: CollisionShape2D in [deck.shape_node,sole]:
		cast.shape = shape.shape
		cast.transform = shape.global_transform
		cast.motion = target-deck.position
		if shape == sole: cast.motion.y += top-box.end.y
		if world.cast_motion(cast)[0] < 1.0: return false
		cast.transform = cast.transform.translated(cast.motion)
		cast.motion = Vector2.ZERO
		if not world.intersect_shape(cast,1).is_empty(): return false
	return true

func _drive(deck: WorldDandelionPlatform, down: bool, delta: float) -> void:
	loaded[deck.element_id] = down
	var speed := deck.sink_speed if down else deck.rise_speed
	var depth := move_toward(deck.sink,deck.max_sink if down else 0.0,speed*delta*deck.equipment_time_scale)
	var target := deck.origin + Vector2.DOWN*depth
	if target.is_equal_approx(deck.position): return
	if deck.safe_fraction(target) < 1.0 and not _clear_at_wall(deck,target): return
	deck.sink = depth
	deck.position = target
	deck.queue_redraw()

func _physics_process(delta: float) -> void:
	if not visit or not visit.lifetime.active: return
	_drive(left,left.carries_player() or _return_pad(),delta)
	var pressure := center.carries_player() or _enemy_load()
	previous_top = center_top()
	_drive(center,pressure,delta)
	_drive(right,not visit.state.has(WON),delta)

func telemetry() -> Dictionary:
	var report := {}
	for deck: WorldDandelionPlatform in [left,center,right]:
		report[deck.element_id] = {"top":deck.global_position.y-deck.platform_size.y*.5,
			"sink":deck.sink,"rider":deck.carries_player(),"loaded":loaded[deck.element_id]}
	return report
