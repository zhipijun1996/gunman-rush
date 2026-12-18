# Static greybox. Keep the landscape in a cached CanvasItem.
extends Node2D

const LAND = preload("res://level.gd")
const INK := Color("#192f3e")
const WOOD := Color("#735238")
const MILLS := [Vector2(659, 290), Vector2(2443, 394)]
const SCALE := [1.0, 0.65]

func _poly(points: Array, color: Color) -> void:
	var p := PackedVector2Array()
	for i in range(0, points.size(), 2):
		p.append(Vector2(points[i], points[i + 1]))
	draw_colored_polygon(p, color)

func _bar(x: float, y: float, width: float, height: float, color: Color) -> void:
	draw_rect(Rect2(x, y, width, height), color)

func _hill(ridge: Array, color: Color) -> void:
	# Smooth every ridge, including its endpoints on the room boundary.
	var p := PackedVector2Array()
	for j in range(0, ridge.size() - 2, 2):
		var x: float = ridge[j]
		var y: float = ridge[j + 1]
		for i in 14:
			var t := i / 14.0
			p.append(Vector2(lerpf(x, ridge[j+2], t), lerpf(y, ridge[j+3], t*t*(3-2*t))))
	p.append(Vector2(3400, ridge[-1]))
	p.append(Vector2(3400, 860))
	p.append(Vector2(0, 860))
	draw_colored_polygon(p, color)

func _hamlet(x: float, y: float, s: float) -> void:
	draw_set_transform(Vector2(x, y), 0, Vector2.ONE * s)
	for p in [Vector2(-43, 4), Vector2(13, -2), Vector2(45, 4)]:
		var a: float = p.x
		var b: float = p.y
		_bar(a-20,b-18,40,30,Color("#f2d797"))
		_poly([a-27,b-16,a-10,b-30,a+16,b-30,a+25,b-16,a,b-16,a-10,b-24,a-18,b-16], Color("#bba474"))
		_bar(a+6,b-10,6,19,Color("#d5b47d"))
	draw_set_transform(Vector2.ZERO)

func _sky() -> void:
	_bar(0,0,3400,860,Color("#ffedc1"))
	_poly([0,0,3400,0,3400,594,3125,594,2872,460,2670,416,2224,406,1750,340,1360,237,969,230,580,312,0,368],Color("#f7dba0"))
	draw_circle(Vector2(994,219),113,Color("#fffbdc"))
	for c in [Vector3(524,233,1.3),Vector3(988,157,.72),Vector3(1378,94,.68),Vector3(1868,277,1.1),Vector3(2632,337,.87),Vector3(179,345,1.0),Vector3(2878,560,.6)]:
		draw_set_transform(Vector2(c.x,c.y), 0, Vector2.ONE*c.z)
		_poly([0,0,61,-5,110,-13,142,-25,160,-27,177,-21,194,-11,270,-6,180,-2,102,0],Color("#fff9d9"))
	draw_set_transform(Vector2.ZERO)
	_hill([0,408,842,301,1709,411,2150,375,2790,457,3228,622,3400,609],Color("#e6cb8b"))
	_hamlet(537,369,0.69)
	_hamlet(749,357,0.93)
	_hamlet(2328,451,1.08)
	_hamlet(2538,445,.68)
	_hamlet(2774,533,.84)
	# Distant clock on the approach from the east.
	draw_set_transform(Vector2(3000,629),0,Vector2.ONE*.84)
	_bar(-20,-100,40,103,Color("#c7af7e"))
	_bar(-20,-100,13,103,Color("#d3bb81"))
	_poly([-30,-96,0,-154,30,-96],Color("#b7a47a"))
	draw_circle(Vector2(0,-74),13,Color("#fae3a7"))
	draw_line(Vector2(0,-83),Vector2(0,-74),Color("#b7a47a"),2)
	draw_line(Vector2(0,-74),Vector2(7,-69),Color("#b7a47a"),2)
	for i in MILLS.size():
		draw_set_transform(MILLS[i],0,Vector2.ONE*SCALE[i])
		_poly([-16,86,-9,-4,0,-19,10,-4,18,86],Color("#b9ab78"))
		_poly([-16,86,-9,-4,0,-19,-2,86],Color("#c3b882"))
	draw_set_transform(Vector2.ZERO)
	_hill([0,420,746,341,1452,486,2528,431,3058,622,3400,615],Color("#cfca90"))
	_hill([0,483,374,437,970,523,1738,483,2280,519,2824,622,3400,688],Color("#b0c59d"))
	_hill([0,720,730,622,1273,584,1810,638,2237,559,3400,738],Color("#92b4a0"))
	_hill([0,790,776,734,1480,674,1946,717,2320,765,3400,798],Color("#7fa59a"))
	_hill([0,842,1017,723,1618,812,1940,743,3400,830],Color("#afbc89"))
	var cap := PackedVector2Array([Vector2(0,-12)])
	for point in LAND.SKY:
		cap.append(point)
	cap.append(Vector2(3400,-12))
	draw_colored_polygon(cap,Color("#0f192a"))

func _rail(a: int,b: int,y: int) -> void:
	var shade := Color("#a2986c")
	for dy in [20,35]:
		_bar(a,y-dy,b-a,5,shade)
	for x in range(a,b+1,64):
		_bar(x-3,y-48,7,48,shade)
		_bar(x-3,y-48,2,46,Color("#cfb172"))

func _floor(f: Vector3, rng: RandomNumberGenerator) -> void:
	var x := f.x
	var y := f.z
	var width := f.y - x
	_bar(x,y,width,1175-y,INK)
	# Single solid silhouette. Broken facets below the rim never extend past the lip.
	var p := PackedVector2Array([Vector2(x,y),Vector2(f.y,y),Vector2(f.y,y+85)])
	var edge := f.y
	while edge > x:
		edge = maxf(x,edge-rng.randf_range(70,163))
		p.append(Vector2(edge,y+rng.randf_range(61,142)))
	draw_colored_polygon(p,Color("#2c434e"))
	_bar(x,y,width,24,Color("#99783c"))
	_bar(x,y,width,17,INK)
	_bar(x+3,y+3,width-6,7,Color("#ffdc6c"))
	_bar(x+3,y+3,width-6,2,Color("#ffef99"))
	edge = x+12
	while edge + 32 < f.y:
		var d := rng.randf_range(3,20)
		var h := rng.randf_range(9,30)
		_poly([edge,y+23,edge+h*.5,y+23+d,edge+h,y+23],Color("#99783c"))
		edge += h + rng.randf_range(1,32)
	edge = x+20
	while edge + 95 < f.y:
		var b := y + rng.randf_range(50,155)
		_poly([edge,b,edge+59,b-15,edge+96,b-9],Color("#40545a"))
		edge += rng.randf_range(179,376)
	# Rooted straw. Longer blades animate on the upper layer.
	edge = x+9
	while edge < f.y-3:
		var h := rng.randf_range(3,11)
		_poly([edge-5,y,edge-7-h*.54,y-h,edge+2,y],Color("#ba9149"))
		edge += rng.randf_range(3,9)

func _board(b: Vector3) -> void:
	var x := b.x
	var y := b.z
	var width := b.y-x
	if x > 1600:
		draw_line(Vector2(x+12,y+14),Vector2(1927,y+68),WOOD,8)
		draw_line(Vector2(1927,y+68),Vector2(1927,y+10),WOOD,6)
		_bar(x+13,y+14,width-26,6,WOOD)
	_bar(x,y,width,16,INK)
	_bar(x+2,y+2,width-4,9,Color("#42dab1"))
	_bar(x+2,y+2,width-4,2,Color("#bfffdc"))
	for px in [x+11,b.y-16]:
		_bar(px-2,y,9,16,INK)
		_bar(px,y,5,16,Color("#ffface"))

func _rack() -> void:
	var wood := Color("#865f3d")
	var rope := Color("#987246")
	draw_line(Vector2(1342,360),Vector2(1354,246),wood,8)
	draw_line(Vector2(1532,360),Vector2(1520,172),wood,8)
	draw_line(Vector2(1327,360),Vector2(1351,304),wood,6)
	draw_line(Vector2(1546,360),Vector2(1523,270),wood,6)
	_poly([1355,249,1520,210,1522,250,1462,276,1396,286,1350,283],Color("#f9d899"))
	for line in [[1354,246,1520,208],[1355,256,1414,256,1477,242,1520,218],[1351,285,1414,287,1467,275,1524,250],[1350,295,1418,299,1472,286,1524,266]]:
		for j in range(0,line.size()-2,2):
			draw_line(Vector2(line[j],line[j+1]),Vector2(line[j+2],line[j+3]),rope,3)
	_bar(1377,376,130,10,INK)
	_bar(1384,386,116,5,Color("#883233"))
	# Five teeth occupy the full red hazard interval.
	for i in 5:
		var x := 1386 + i * 22
		_poly([x,391,x+23,391,x+18,431,x+12,455,x+8,455,x+3,434],Color("#79282a"))
		_poly([x+3,392,x+20,392,x+16,429,x+10,451,x+6,431],Color("#e64529"))
		_poly([x+4,393,x+9,393,x+9,433],Color("#ffb341"))

func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	_sky()
	_rail(2685,3325,768)
	_rail(1998,2446,568)
	_rail(1384,1832,842)
	_rail(90,346,518)
	for f in LAND.FLOORS:
		_floor(f,rng)
	_bar(0,900,750,275,Color("#0f192a"))
	_bar(2400,950,1000,225,Color("#0f192a"))
	_rack()
	for b in LAND.BOARDS:
		_board(b)
