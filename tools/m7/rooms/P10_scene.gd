extends Node2D

# The lower run is open at both ends. Each shoe unfolds at the east lip,
# then parks flush with the fixed one-way landing before returning off-track.
const COUNT := 8
const PARK := 32.0
const SPEED := 204.0
const TOP := 1888.0
const BEND := 2484.0
const R := 106.0
const EAST := 826.0
const WEST := 222.0
const STRAIGHT := BEND - TOP
const ARC := PI * R * 0.5
const ACROSS := EAST - WEST - 2.0 * R
const LENGTH := 2.0 * (STRAIGHT + ARC) + ACROSS
const RECEIPT := "wr_P12_primary"
const BRASS := Color("ffcd72")
var session: OrdinaryRoomSession
var shoes: Array[WorldCarrierSurface] = []
var offset := 0.0
var grille: StaticBody2D
var lift := 0.0
var shutter: StaticBody2D

func _point(distance: float) -> Vector2:
	if distance < STRAIGHT:
		return Vector2(EAST, TOP + distance)
	distance -= STRAIGHT
	if distance < ARC:
		return Vector2(EAST-R, BEND) + Vector2.RIGHT.rotated(distance/R)*R
	distance -= ARC
	if distance < ACROSS:
		return Vector2(EAST-R-distance, BEND+R)
	distance -= ACROSS
	if distance < ARC:
		return Vector2(WEST+R, BEND) + Vector2.DOWN.rotated(distance/R)*R
	return Vector2(WEST, BEND-(distance-ARC))

func _bar(at: Vector2, size: Vector2, from_above: bool) -> StaticBody2D:
	var bar := StaticBody2D.new()
	bar.position = at
	bar.collision_mask = 0
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = size
	shape.shape = box
	if from_above:
		shape.rotation = PI
		shape.one_way_collision = true
	bar.add_child(shape)
	add_child(bar)
	return bar

func install(room_session: OrdinaryRoomSession) -> void:
	session = room_session
	process_physics_priority = -100
	for i in COUNT:
		var shoe := WorldCarrierSurface.new()
		shoe.position = _point(i*LENGTH/COUNT+PARK) + Vector2.DOWN*7
		shoe.platform_size = Vector2(176,14)
		shoe.one_way = true
		shoe.controller = session.controller
		add_child(shoe)
		shoes.append(shoe)
		var face := Line2D.new()
		face.points = PackedVector2Array([Vector2(-88,-6),Vector2(88,-6)])
		face.width = 4
		face.default_color = BRASS
		shoe.add_child(face)
	if not session.state.value.receipts.has(RECEIPT):
		grille = _bar(Vector2(690,2073),Vector2(22,150),false)
	if not session.state.has("H"):
		shutter = _bar(Vector2(588,1532),Vector2(1180,16),true)

func _physics_process(delta: float) -> void:
	if not session.lifetime.active or not session.controller.active: return
	offset = fposmod(offset + delta*SPEED, LENGTH)
	for i in COUNT:
		var shoe := shoes[i]
		var d := fposmod(offset+i*LENGTH/COUNT,LENGTH)
		# Stop at the receiving shelf. Never wrap a live AnimatableBody
		# while the player still inherits its platform velocity.
		var point := _point(minf(d + PARK, LENGTH)) + Vector2.DOWN*7
		if d > LENGTH-22.0 or d < 10.0:
			shoe.collision_layer = 0
		elif shoe.collision_layer == 0 and not shoe.overlaps_player():
			shoe.collision_layer = 1
		if point.distance_to(shoe.position) > 100:
			shoe.jump_to(point)
		else:
			shoe.position = point
		if d < 24 or d > LENGTH - 24:
			shoe.modulate.a = clampf(minf(d,LENGTH-d)/20.0,0.0,1.0)
		else:
			shoe.modulate.a = 1.0
	if grille and session.state.value.receipts.has(RECEIPT):
		lift = minf(150.0,lift+delta*300)
		grille.position.y = 2073 - lift
		if lift >= 150:
			grille.queue_free()
			grille = null
		queue_redraw()

func _draw() -> void:
	if shutter:
		draw_dashed_line(Vector2(0,1540),Vector2(1175,1540),BRASS,4,20)
	if grille:
		var height := 150.0 - lift
		draw_rect(Rect2(679,1998,22,height),Color("533f37"))
		for x in [679,694]:
			draw_rect(Rect2(x,1998,7,height),BRASS)
		if lift < 72:
			draw_rect(Rect2(660,2070-lift,46,13),BRASS)
			draw_rect(Rect2(662,2067-lift,14,19),Color("d78646"))
