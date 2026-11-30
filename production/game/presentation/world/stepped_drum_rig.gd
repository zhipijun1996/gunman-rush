extends RefCounted
## Both ropes run off the same axle. The stroke ratio sets the two winding radii.
const WHEEL := preload("res://assets/plains_v07/native/mill_gear.png")
const CORD := preload("res://assets/underworld_plains/mechanisms/rigging_hemp.png")
const BOARD := preload("res://assets/underworld_plains/mechanisms/weigh_tray_board.png")
const DARK := Color("#302b29")
const IRON := Color("#665b4e")
const EDGE := Color("#b19a79")
const HEMP := Color("#cba67a")
const LARGE_RADIUS := 27.0
const GUIDE_RADIUS := 8.0

static func winding_radii(stroke: Vector2) -> Vector2:
	return stroke * (LARGE_RADIUS / maxf(stroke.x, stroke.y))

static func cord(node: CanvasItem, start: Vector2, end: Vector2, paid: float) -> void:
	var delta := end - start
	if delta.length_squared() < 1.0: return
	node.draw_set_transform(start.round(), delta.angle() - PI * .5, Vector2.ONE)
	var length := roundf(delta.length())
	node.draw_texture_rect_region(CORD, Rect2(-1, 0, 3, length), Rect2(0, -roundf(paid), 3, length), Color.WHITE, false, false)
	node.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

static func guide(node: CanvasItem, center: Vector2, side: float, travel: float) -> void:
	node.draw_circle(center, GUIDE_RADIUS + 2, DARK)
	node.draw_circle(center, GUIDE_RADIUS, IRON)
	node.draw_circle(center, GUIDE_RADIUS - 2, DARK)
	for i in 3:
		var radial := Vector2.from_angle(travel * side / GUIDE_RADIUS + i * TAU / 3.0)
		node.draw_line(center + radial * 2, center + radial * 6, EDGE, 2)
	node.draw_circle(center, 2, EDGE)
	var outer_angle := 0.0 if side > 0 else -PI
	node.draw_arc(center, GUIDE_RADIUS, -PI * .5, outer_angle, 10, HEMP, 2)

static func drum(node: CanvasItem, face: Vector2, radius: float, angle: float) -> void:
	var flange := radius + 3.0
	if face != Vector2.ZERO:
		# The front winding barrel projects along the axle. A small groove can
		# still have tall cheeks; only its winding radius determines payout.
		flange = maxf(flange, 6.5)
		node.draw_circle(Vector2.ZERO, flange, DARK)
		node.draw_circle(Vector2.ZERO, flange - 1, EDGE)
		var barrel := Rect2(minf(0, face.x), -radius, absf(face.x), 2 * radius)
		node.draw_rect(barrel, IRON)
		for rib in range(1, int(absf(face.x)), 3):
			var x := signf(face.x) * rib
			node.draw_line(Vector2(x, -radius), Vector2(x + 1, radius), HEMP, 1)
	node.draw_circle(face, flange, DARK)
	node.draw_circle(face, flange - 1.5, EDGE)
	node.draw_circle(face, flange - 2.5, IRON)
	node.draw_set_transform(face, angle, Vector2.ONE)
	var diameter := radius * 2
	node.draw_texture_rect(WHEEL, Rect2(-radius, -radius, diameter, diameter), false)
	# A brass cotter marks one spoke at a glance, even after a partial turn.
	node.draw_rect(Rect2(radius * .58, -1, maxf(2, radius * .2), 2), HEMP)
	node.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if face != Vector2.ZERO:
		node.draw_rect(Rect2(face - Vector2(2, 2), Vector2(4, 4)), DARK)
		node.draw_rect(Rect2(face - Vector2(1, 2), Vector2(2, 2)), EDGE)

static func rig(node: Node2D, decks: Array[WorldMovingPlatform], progress: float, stroke: Vector2) -> void:
	if decks.size() != 2: return
	var radii := winding_radii(stroke)
	var a_side := 1.0 if node.to_local(decks[0].global_position).x >= 0 else -1.0
	var angle := progress * stroke.x / radii.x * a_side
	var large := 0 if radii.x >= radii.y else 1
	for i: int in [large, 1-large]:
		# The near drum obscures only the boss of the large rear cheek.
		var deck := node.to_local(decks[i].global_position)
		var size := decks[i].platform_size
		var side := 1.0 if deck.x >= 0.0 else -1.0
		var travel := progress * stroke.x if i == 0 else -progress * stroke.y
		var radius := radii[i]
		var tangent_y := radius if i == 1 and side == a_side else -radius
		var head := Vector2(deck.x - side * GUIDE_RADIUS, tangent_y + GUIDE_RADIUS)
		var hook := deck + Vector2.UP * (size.y * .5 + minf(size.x * .3, 30.0))
		var eye_y := deck.y - size.y * .5 + 2
		var face := Vector2.ZERO if i == large else Vector2(10 * side, 0)
		cord(node, Vector2(face.x * .5, tangent_y), Vector2(head.x, tangent_y), travel)
		cord(node, head + Vector2(side * GUIDE_RADIUS, 0), hook, travel)
		guide(node, head, side, travel)
		for sign_x: float in [-1.0, 1.0]:
			cord(node, hook, Vector2(deck.x + sign_x * size.x * .4, eye_y), 0.0)
		node.draw_circle(hook, 4, DARK)
		node.draw_circle(hook, 2, EDGE)
		drum(node, face, radius, angle)

static func pan(node: CanvasItem, size: Vector2) -> void:
	var face := Rect2(-size * .5, size)
	node.draw_rect(face, DARK)
	var span := Rect2(face.position + Vector2(0, 1), Vector2(size.x, maxf(1, size.y - 3)))
	node.draw_texture_rect_region(BOARD, span, Rect2(0, 0, size.x, BOARD.get_height()), Color.WHITE, false, false)
	node.draw_line(face.position, Vector2(face.end.x, face.position.y), EDGE, 1)
	for side: float in [-1.0, 1.0]:
		var x := roundf(side * size.x * .4)
		node.draw_rect(Rect2(x-3, face.position.y, 6, size.y), DARK)
		node.draw_rect(Rect2(x-2, face.position.y + 1, 4, size.y - 2), IRON)
		node.draw_rect(Rect2(x-1, face.position.y + 2, 2, 2), EDGE)
