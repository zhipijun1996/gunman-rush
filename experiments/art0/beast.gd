extends AnimatableBody2D
## The beast has its own lane. Only the level back supports the courier.
## The room advances this once immediately before PlayerMotor.step.

const PURSUIT := 316.0
const DECK_LAYER := 1 << 27
const INK := Color("151b22")
const HIDE := Color("65737e")
const RIDGE := Color("cddbe4")
const WHITE := Color("fafcfc")
var facing := 1
var riding := false
var _player: PlayerMotor
var _lane := PackedVector2Array()
var _half: float
var _stride := 0.0
var _effort := 0.0
var _time := 0.0
var _retreat := 0.0
var _landing_x := 0.0

func setup(plan: Dictionary, player: PlayerMotor) -> void:
	_player = player
	for p in plan.track:
		_lane.append(Vector2(p[0], p[1]))
	_half = plan.back_width * 0.5
	z_index = -3
	# Commit the pose before the motor tests the surface. Walking on the back
	# must not add a second, inherited horizontal velocity to normal movement.
	sync_to_physics = false
	collision_layer = DECK_LAYER
	collision_mask = 0
	_player.collision_mask |= DECK_LAYER
	_player.platform_floor_layers &= ~DECK_LAYER
	var deck := CollisionShape2D.new()
	deck.name = "CollisionShape2D"
	var rect := RectangleShape2D.new()
	rect.size = Vector2(2 * _half, 10)
	deck.shape = rect
	deck.position.y = 5
	deck.one_way_collision = true
	add_child(deck)
	reset()

func reset() -> void:
	var x := _target()
	position = Vector2(x, _at(x))
	facing = 1 if x < (_lane[0].x + _lane[-1].x) * 0.5 else -1
	riding = false
	_time = 0
	_stride = 0
	_effort = 0
	_retreat = 0
	queue_redraw()

func _target() -> float:
	return clampf(_player.position.x, _lane[0].x, _lane[-1].x)

func _at(x: float) -> float:
	for i in range(1, _lane.size()):
		var b := _lane[i]
		if x <= b.x:
			var a := _lane[i - 1]
			return remap(x, a.x, b.x, a.y, b.y)
	return _lane[-1].y

func _supports() -> bool:
	if not _player.grounded_contact():
		return false
	for i in _player.get_slide_collision_count():
		var hit := _player.get_slide_collision(i)
		if hit.get_collider() == self and hit.get_normal().y < -0.7:
			return true
	return false

func advance(delta: float) -> void:
	# A skim along the surface can give no slide event for one tick.
	# Keep a planted foot only while it actually overlaps the deck.
	var foot := _player.position + Vector2(0, 18)
	var planted := _supports() or (riding and absf(foot.y - position.y) < 0.2 and absf(foot.x - position.x) < _half + 12)
	if planted and not riding:
		_landing_x = foot.x
	riding = planted
	var x := position.x
	var target := _target()
	if riding:
		# The beast can adjust its stance over a short distance on flat
		# ground. It plants its feet at a bend until the next leap.
		var reach := 2.8 * _half
		var slack := 0.4 * _half
		var step := clampf(x, target - slack, target + slack)
		step = clampf(step, _landing_x - reach, _landing_x + reach)
		if is_equal_approx(_at(step), position.y):
			x = step
	else:
		x = move_toward(x, target, PURSUIT * delta)
	var dx := x - position.x
	_retreat = maxf(0, _retreat - dx * facing)
	if _retreat > 8:
		facing = -facing
		_retreat = 0
	_time += delta
	_stride += absf(dx) * TAU / 108.0
	_effort = move_toward(_effort, minf(1, absf(dx) / (PURSUIT * delta)), delta * 9)
	position = Vector2(x, _at(x))
	queue_redraw()

func _leg(x: float, phase: float, far: bool) -> void:
	var hip := Vector2(x, 31)
	var hoof := Vector2(x + _effort * 18 * sin(phase), 62 - _effort * 12 * maxf(0, cos(phase)))
	var knee := hip.lerp(hoof, 0.55) + Vector2(signf(x) * 6, 0)
	var leg := PackedVector2Array([hip, knee, hoof])
	draw_polyline(leg, INK, 12, true)
	draw_polyline(leg, Color("374550") if far else HIDE, 8, true)
	draw_line(hoof - Vector2(4, 0), hoof + Vector2(7, 0), INK, 6)

func _draw() -> void:
	if _lane.is_empty():
		return
	draw_set_transform(Vector2.ZERO, 0, Vector2(facing, 1))
	var h := _half
	var bob := sin(_stride * 2) * _effort * 2 + sin(_time * 3) * 1.1
	_leg(-h * 0.63, _stride + PI, true)
	_leg(h * 0.48, _stride, true)
	# A low rump and proud, blunt brow keep the silhouette directional.
	var body := PackedVector2Array([
		Vector2(-h, 0), Vector2(h, 0), Vector2(h + 9, 20 + bob),
		Vector2(h + 7, 32 + bob), Vector2(h - 6, 39 + bob),
		Vector2(h - 19, 35), Vector2(h - 30, 45 + bob),
		Vector2(-h + 22, 43 + bob), Vector2(-h + 4, 32), Vector2(-h, 0)])
	draw_colored_polygon(body, HIDE)
	draw_polyline(body, INK, 4, true)
	_leg(-h * 0.56, _stride, false)
	_leg(h * 0.37, _stride + PI, false)
	draw_rect(Rect2(-h, 0, h * 2, 5), RIDGE)
	for i in 3:
		var x := -h + 17 + i * 12
		draw_line(Vector2(x, 10), Vector2(x - 7, 23 - i * 2), Color("94a4af"), 5)
	draw_colored_polygon(PackedVector2Array([
		Vector2(h - 34, 3), Vector2(h - 43, -5), Vector2(h - 24, -2),
		Vector2(h - 31, -12 - bob), Vector2(h - 11, -5),
		Vector2(h - 14, -10), Vector2(h, 0),
		Vector2(h + 5, 14 + bob), Vector2(h - 18, 10 + bob)]), WHITE)
	draw_circle(Vector2(h - 9, 19 + bob), 6, INK)
	draw_circle(Vector2(h - 7, 18 + bob), 2.5, WHITE)
	draw_line(Vector2(h + 1, 26 + bob), Vector2(h + 7, 23 + bob), INK, 4)
