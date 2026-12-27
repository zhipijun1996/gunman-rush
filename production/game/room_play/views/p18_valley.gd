extends Node2D
## A still bank of haze between the work shed and the last mills.
const MILLS := [Vector3(76,319,26), Vector3(204,318,37), Vector3(254,350,19),
	Vector3(737,218,27),Vector3(830,229,46), Vector3(943,246,25)]

func _draw() -> void:
	draw_rect(Rect2(-700,-700,2500,2300),Color("618891"))
	_wash(-100,312,Color("579197"),Color("ffdf9d"))
	_wash(312,730,Color("ffdf9d"),Color("638891"))
	var sun := Vector2(139,270)
	for i in 15:
		draw_circle(sun,162-i*9,Color(1,.82,.42,.041))
	draw_circle(sun,34,Color("fff5bd"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 518
	for i in 45:
		var p := Vector2(rng.randf_range(-100,1050),rng.randf_range(45,368))
		var w := rng.randf_range(30,182)
		var h := rng.randf_range(2,10)
		draw_colored_polygon([p,p+Vector2(w*.46,-h),p+Vector2(w*.68,-h*.28),p+Vector2(w,0),
			p+Vector2(w*.42,h*.18)],Color(1,.95,.77,rng.randf_range(.22,.51)))
	for i in 6:
		var p := Vector2(171+i*13,265+sin(i*.9)*9-i*3)
		draw_polyline([p+Vector2(-4,-1),p+Vector2(0,1),p+Vector2(5,-3)], Color("947c62"),1.1)
	_ridge(338,70,.012,3.3,Color("cdaf82"),rng)
	_ridge(373,64,.012,4.18,Color("a89f81"),rng)
	for mill: Vector3 in MILLS:
		var center := Vector2(mill.x,mill.y)
		var foot := center + Vector2.DOWN*mill.z*7.6
		var side := Vector2.RIGHT*mill.z*.14
		var tint := Color("96937b")
		draw_colored_polygon([center-side*.5,center+side*.5,foot+side*3,foot-side*3],tint)
		draw_line(center-side*.44,foot-side*2.96,Color("dbc18b"),2)
		for k in 3:
			draw_line(center+Vector2.DOWN*(.34+.32*k)*mill.z-side,center+Vector2.DOWN*(.34+.32*k)*mill.z+side,tint,2)
	_ridge(387,74,.010,3.19,Color("778e81"),rng)
	_ridge(426,59,.011,2.92,Color("527883"),rng)
	_ridge(493,61,.009,3.22,Color("416374"),rng)
	_ridge(567,47,.014,-1.27,Color("365566"),rng)
	# High broken rafters frame a strip of daylight above the four slats.
	for right: bool in [false,true]:
		draw_set_transform(Vector2(650 if right else 250,0),0,Vector2(1 if right else -1,1))
		_eaves(352 if right else 233)
	draw_set_transform(Vector2.ZERO)
	for x: int in [301,549]:
		draw_line(Vector2(x,258),Vector2(x,618),Color("2a4855"),13)
		draw_line(Vector2(x-5,258),Vector2(x-5,618),Color("9f926e"),1.4)
		for y: int in [289,381,437]:
			draw_rect(Rect2(x-9,y,18,6),Color("495c5b"))
	for side: int in [-1,1]:
		var peak := Vector2(425,197)
		var end := Vector2(425+side*174,292)
		draw_line(peak,end,Color("324858"),12)
		draw_line(peak-Vector2(0,6),end-Vector2(0,6),Color("a5855c"),3)
		draw_line(end+Vector2(-side*99,-54),end+Vector2(-side*49,24),Color("2d4b57"),6)
		for k in 5:
			var p := end+Vector2(-side*(8+8*k),-4*k)
			var length := 18+absf(2-k)*9
			draw_line(p,p+Vector2(0,length+10),Color("40545a"),1)
			draw_line(p+Vector2(0,13),p+Vector2(0,length+10),Color("9e8058"),3)
			draw_line(p+Vector2(0,13),p+Vector2(0,length+8),Color("ecd391"),1)
	# A single recessed truss behind the tuning frame.
	draw_polyline([Vector2(301,411),Vector2(425,335),Vector2(549,411)],Color("354f5b"),7)
	draw_polyline([Vector2(301,420),Vector2(425,344),Vector2(549,420)],Color("738075"),1.5)

func _wash(y: float,end: float,top: Color,bottom: Color) -> void:
	draw_polygon([Vector2(-300,y),Vector2(1375,y),Vector2(1375,end),Vector2(-300,end)],
		[top,top,bottom,bottom])

func _ridge(base: float,amplitude: float,freq: float,phase: float,tint: Color,rng: RandomNumberGenerator) -> void:
	var points := PackedVector2Array()
	for x in range(-100,1232,18):
		var y := base+sin(x*freq+phase)*amplitude+cos(x*.026+phase)*14+rng.randf_range(-6,6)
		points.append(Vector2(x,y))
	points.append_array([Vector2(1232,940),Vector2(-100,940)])
	draw_colored_polygon(points,tint)

func _eaves(width: float) -> void:
	draw_colored_polygon([Vector2(0,-150),Vector2(width+100,-150),Vector2(width+100,114),
		Vector2(198,114),Vector2(0,32)],Color("29404e"))
	draw_line(Vector2(0,32),Vector2(203,116),Color("957952"),3)
	draw_line(Vector2(width,33),Vector2(width,731),Color("243d4e"),32)
	draw_line(Vector2(width-11,44),Vector2(width-11,713),Color("846947"),2)
	draw_line(Vector2(width,216),Vector2(56,56),Color("354d51"),14)
	draw_line(Vector2(width,240),Vector2(89,82),Color("705f4f"),4)
	for i in 7:
		var x := 27+17*i
		var length := 116+31*cos(i*.8)
		draw_line(Vector2(x,17),Vector2(x,length),Color("3e5053"),1.4)
		draw_rect(Rect2(x-3,length,7,31),Color("80694d"))
		draw_rect(Rect2(x-2,length,2,31),Color("d5ab66"))

static func sails(canvas: Node2D, clock: float) -> void:
	for mill: Vector3 in MILLS:
		var p := Vector2(mill.x,mill.y)
		var tint := Color("968e75")
		for i in 4:
			var stem := Vector2.from_angle(clock*12/mill.z+mill.x+i*PI*.5)*mill.z
			var edge := stem.orthogonal()*.17
			canvas.draw_line(p,p+stem,tint,1.6)
			canvas.draw_colored_polygon([p+stem*.31,p+stem,p+stem+edge,p+stem*.32+edge*.61],tint)
			canvas.draw_line(p+stem*.31,p+stem,Color("e5c58e"),1)
		canvas.draw_circle(p,3,tint)
