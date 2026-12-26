extends RefCounted
## A single curved wavefront on the native projectile. Each swept strip shares
## the centre's shot and target ledger. A clipped wing never regrows behind cover.
const STRIPS := 8
const HALF_SPAN := 60.0
const BOW := 18.0
const OPEN_DISTANCE := 108.0
var front := PackedVector2Array()
var centre_stop := Vector2.ZERO
var shape := CircleShape2D.new()
var _negative := STRIPS
var _positive := STRIPS
var _distance := 0.0
var _last_direction := Vector2.ZERO

func _init() -> void:
	shape.radius = 4.75

func advance(start: Vector2, end: Vector2, axis: Vector2, sweep: Callable) -> void:
	if not axis.is_equal_approx(_last_direction):
		# After a mirror, unfold again instead of sweeping a chord across the room.
		_distance = 0.0
		_last_direction = axis
	var old_scale := _scale_at(_distance)
	_distance += start.distance_to(end)
	var new_scale := _scale_at(_distance)
	var normal := Vector2(-axis.y, axis.x)
	front = PackedVector2Array([end])
	for side: int in [-1, 1]:
		var count := _negative if side < 0 else _positive
		for i: int in range(1, count + 1):
			var t := float(side * i) / STRIPS
			var offset := normal * (HALF_SPAN * t) - axis * (BOW * t * t)
			var from := start + offset * old_scale
			var to := end + offset * new_scale
			if not sweep.call(from, to - from, true):
				if side < 0: _negative = i - 1
				else: _positive = i - 1
				break
			if side < 0: front.insert(0, to)
			else: front.append(to)

func _scale_at(distance: float) -> float:
	var remaining := 1.0 - minf(1.0, distance / OPEN_DISTANCE)
	return 1.0 - remaining * remaining
