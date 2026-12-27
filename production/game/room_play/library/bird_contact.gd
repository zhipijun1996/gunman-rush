extends EnemyAttackBehavior
## The two opening birds have round bodies. Keep the ordinary monster
## exposure clock, hook protection and post-motion damage transaction.
var _new_position := true

func bind_body() -> void:
	if actor.health.terminal: return
	var contact := DemoContactEmitter.attach(actor.motor, policy, controller,
		StringName(source_id + ":contact"), DamageRequest.Kind.MONSTER, actor.definition.collision_size * .5)
	contact.contact_test_provider = _touches
	controller.motor.repositioned.connect(_repositioned)
	actor.defeated.connect(func(_actor: EnemyActor):
		contact.enabled = false
		contact.set_physics_process(false))

func _repositioned() -> void:
	_new_position = true

func _protected(at: Vector2) -> bool:
	for point in protected_points:
		if at.distance_to(point) < actor.definition.protected_radius: return true
	return false

func _touches(origin: Vector2, previous_relative: Vector2, at: Vector2, half: Vector2) -> bool:
	if not _active() or _protected(at): return false
	var current := at - origin
	# The guard drone has no previous sample of its own. Never sweep from
	# the player to the drone, or across a portal/return reposition.
	if at != controller.motor.global_position:
		previous_relative = current
	elif _new_position:
		previous_relative = current
		_new_position = false
	return _overlaps_body(previous_relative, current, half)

func _overlaps_body(start: Vector2, finish: Vector2, half: Vector2) -> bool:
	return _swept_disc(start, finish, half, actor.definition.collision_size.x * .5)

# Sweep the actual player rectangle against a disc. The expanded rectangle
# has round corners: a diagonal near miss can be inside the bounding box.
static func _swept_disc(start: Vector2, finish: Vector2, half: Vector2, radius: float) -> bool:
	var extent := half + Vector2.ONE * radius
	var lo := start.min(finish)
	var hi := start.max(finish)
	if lo.x > extent.x or lo.y > extent.y or hi.x < -extent.x or hi.y < -extent.y:
		return false
	if (finish.abs() - half).max(Vector2.ZERO).length_squared() <= radius * radius: return true
	if start == finish: return false
	if DemoContactEmitter.segment_intersects_bounds(start, finish, Rect2(-half, half * 2)): return true
	for corner: Vector2 in [half, -half, Vector2(half.x, -half.y), Vector2(-half.x, half.y)]:
		var nearest := Geometry2D.get_closest_point_to_segment(corner, start, finish)
		if nearest.distance_squared_to(corner) <= radius * radius: return true
	return (start.abs() - half).max(Vector2.ZERO).length_squared() <= radius * radius
