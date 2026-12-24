extends Node2D
# Surface triples contain the two horizontal limits and the height of the top.
const FLOORS = [
	Vector3(0,790,518), Vector3(790,930,634), Vector3(930,1070,740),
	Vector3(1070,1930,842), Vector3(1930,2580,568), Vector3(2580,3400,768)
]
const BOARDS = [
	Vector3(1320,1550,360), Vector3(1700,1880,647), Vector3(1775,1930,740)
]
const RACK = Vector2(1433,331)
const COMB = Rect2(1386,391,112,64)
const SKY = [
	Vector2(0,300), Vector2(375,300), Vector2(416.308,263.672),
	Vector2(458.985,229.688), Vector2(503.027,198.047), Vector2(548.438,168.75),
	Vector2(595.215,141.797), Vector2(643.36,117.188), Vector2(692.871,94.922),
	Vector2(743.75,75), Vector2(795.996,57.422), Vector2(849.61,42.1875),
	Vector2(904.59,29.297), Vector2(960.938,18.75), Vector2(1018.65,10.547),
	Vector2(1077.73,4.6875), Vector2(1138.18,1.172), Vector2(1200,0),
	Vector2(1800,0), Vector2(1800,200), Vector2(2600,200),
	Vector2(2646,201.367), Vector2(2690.23,205.469), Vector2(2732.72,212.304),
	Vector2(2773.44,221.875), Vector2(2812.4,234.179), Vector2(2849.61,249.219),
	Vector2(2885.06,266.992), Vector2(2918.75,287.5), Vector2(2950.68,310.742),
	Vector2(2980.86,336.719), Vector2(3009.28,365.43), Vector2(3035.94,396.875),
	Vector2(3060.84,431.055), Vector2(3083.98,467.969), Vector2(3105.37,507.617),
	Vector2(3125,550), Vector2(3400,550),
]
var world

func setup(w):
	world = w
	var turf = PackedVector2Array()
	for span in FLOORS:
		turf.append(Vector2(span.x,span.z))
		turf.append(Vector2(span.y,span.z))
	turf.append_array(PackedVector2Array([Vector2(3400,950),Vector2(2400,950),
			Vector2(2400,1175),Vector2(750,1175),Vector2(750,900),Vector2(0,900)]))
	solid(turf)
	var roof = PackedVector2Array(SKY)
	roof.append(Vector2(3400,-100))
	roof.append(Vector2(0,-100))
	solid(roof)
	for span in BOARDS:
		var deck = StaticBody2D.new()
		var hit = CollisionShape2D.new()
		hit.shape = RectangleShape2D.new()
		hit.shape.size = Vector2(span.y-span.x,17)
		hit.one_way_collision = true
		hit.one_way_collision_margin = 3
		deck.position = Vector2((span.x+span.y)*0.5,span.z+8.5)
		deck.add_child(hit)
		add_child(deck)

func solid(vertices: PackedVector2Array):
	var body = StaticBody2D.new()
	var hit = CollisionPolygon2D.new()
	hit.polygon = vertices
	body.add_child(hit)
	add_child(body)

func _player_box() -> Rect2:
	return Rect2(world.player.position-Vector2(12,18),Vector2(24,36))

func touching_coin() -> bool:
	var body := _player_box()
	var nearest := RACK.clamp(body.position,body.end)
	return nearest.distance_to(RACK) <= PlainsLootMotion.radius(world.wallet.unit)

func after():
	if world.beasts.cargo == "rack":
		world.collect()
	if _player_box().intersects(COMB):
		world.hurt("comb",Vector2(COMB.get_center().x,COMB.end.y))
