extends Node2D
## Continuous, constant-speed loops. One shared phase so a missed transfer
## always comes back, no call switches or hidden reset when off-camera.
const STEP := 1.95
const SIZE := Vector2(178, 12)
const COUNTS := [7, 6]
var phase := 0.0
var decks: Array[WorldCarrierSurface] = []

# Parameter in deck intervals, zero at the exchange.
func surface(west: bool, u: float) -> Vector2:
	if west:
		var span := PI * 335
		var d := fposmod(u / 7.0 * (560 + 2*span) - 80, 560 + 2*span)
		if d < 280: return Vector2(1570,710-d)
		if d < 280+span: return Vector2(1235,430)+Vector2.RIGHT.rotated(-(d-280)/335)*335
		if d < 560+span: return Vector2(900,430+d-280-span)
		return Vector2(1235,710)+Vector2.LEFT.rotated(-(d-560-span)/335)*335
	var arc := PI * 205
	var s := fposmod(u / 6.0 * (900+2*arc) + arc/2,900+2*arc)
	if s < arc: return Vector2(2115,697)+Vector2.UP.rotated(-s/205)*205
	if s < arc+450: return Vector2(2115+s-arc,902)
	if s < 2*arc+450: return Vector2(2565,697)+Vector2.DOWN.rotated(-(s-arc-450)/205)*205
	return Vector2(2565-(s-2*arc-450),492)

func install(session: OrdinaryRoomSession) -> void:
	process_physics_priority = -100
	for loop in 2:
		for i: int in COUNTS[loop]:
			var deck := WorldCarrierSurface.new()
			deck.platform_size = SIZE
			deck.one_way = true
			deck.controller = session.controller
			deck.position = surface(loop==0, i) + Vector2.DOWN*6
			add_child(deck)
			deck.shape_node.one_way_collision_margin = 4
			var rim := Line2D.new()
			rim.width = 3
			rim.default_color = Color("ffcd72")
			rim.points = PackedVector2Array([Vector2(-89,-4.5),Vector2(89,-4.5)])
			deck.add_child(rim)
			decks.append(deck)

func _physics_process(delta: float) -> void:
	phase = fposmod(phase + delta/STEP,42.0)
	for i in decks.size():
		decks[i].position = surface(i<7, i%7 + phase) + Vector2.DOWN*6

func _draw() -> void:
	for loop in 2:
		var track := PackedVector2Array()
		for i in 181:
			track.append(surface(loop==0, i/180.0 * COUNTS[loop])+Vector2.DOWN*6)
		draw_polyline(track,Color("61768a"),4,true)
