extends Node2D
## Still colour planes behind the carrier. No walkable edges in this layer.
const HAZE := Color("fff3cf")

func _wash(x: float, y: float, w: float, h: float, a: Color, b: Color) -> void:
	draw_polygon([Vector2(x,y),Vector2(x+w,y),Vector2(x+w,y+h),Vector2(x,y+h)],[a,a,b,b])

func _draw() -> void:
	draw_rect(Rect2(-650,-650,3200,2900),Color("1d3443"))
	_wash(0,0,1900,650,Color("8ecacc"),HAZE)
	_wash(0,650,1900,850,HAZE,Color("f5cb91"))
	var sun := Vector2(637,234)
	for i in range(16,0,-1):
		draw_circle(sun,55+17*i,Color("fff7c114"))
	draw_circle(sun,58,Color("fff8d5"),true,-1,true)
	for i in 10:
		var x := float((247*i+75)%1550)
		var y := float((119*i+132)%429)
		var c := Color("fff8de56")
		for j in 6:
			var center := Vector2(x+39*j,y-8*sin(j*.9))
			draw_set_transform(center,-.06,Vector2(3.7,.55))
			draw_circle(Vector2.ZERO,16+10*sin(j*.84),c)
		draw_set_transform(Vector2.ZERO)
	_ridge(586,94,144,Color("eddfb7"))
	_ridge(719,89,172,Color("c5d3ae"))
	_mills()
	_ridge(859,65,120,Color("a2c2a1"))
	_ridge(982,34,84,Color("88b09b"))
	_ridge(1100,28,63,Color("6d9990"))
	_wash(0,1000,1900,500,Color("ffc37e00"),Color("f7d196"))
	# Looking back down the throat through the last shafts of valley light.
	draw_polygon([Vector2(395,910),Vector2(614,905),Vector2(412,1500),Vector2(112,1500)],
		[Color("ffffe000"),Color("ffffe000"),Color("fff9c895"),Color("fff9c870")])
	for i in range(6,22):
		var root := Vector2(177+i*53,1234+22*cos(i*.64))
		_tuft(root,66+29*sin(i*3.5),Color("557e74"))
	for i in 8:
		var x := 140+i*56
		_tuft(Vector2(x,1500),71+23*cos(i*2.6),Color("507a7877"))

func _ridge(y: float, h: float, period: float, color: Color) -> void:
	var shape := PackedVector2Array([Vector2(0,1500)])
	for x in range(0,1901,20):
		shape.append(Vector2(x,y+h*sin(x/period+y*.045)+11*sin(x/57.0)))
	shape.append(Vector2(1900,1500))
	draw_colored_polygon(shape,color)

func _tuft(root: Vector2, h: float, color: Color) -> void:
	for j in 5:
		var length := h*(.56+sin(j*3.4+root.x)*.22+j*.09)
		var tip := root+Vector2(j*27-23,-length)
		draw_colored_polygon([root-Vector2(23,0),root.lerp(tip,.68)-Vector2(8,0),tip,root+Vector2(20,0)],color)

func _mills() -> void:
	for i in 16:
		var x := 1050+i*58
		var y := 500+int(cos(i*3.87)*95)-i*6
		var wall := Color("bed3bf")
		draw_rect(Rect2(x,y,61,491),wall)
		draw_rect(Rect2(x+8,y-48,19,55),wall)
		draw_colored_polygon([Vector2(x,y),Vector2(x+60,y-33),Vector2(x+60,y)],wall)
		for j in 3: draw_rect(Rect2(x+8+j*17,y+17,6,34),HAZE)
	for x: int in [1410,1575,1622,1332]:
		var y := 185 if x==1410 else (260 if x==1575 else 306)
		var chimney := Color("88a7a0")
		draw_colored_polygon([Vector2(x-14,y),Vector2(x+14,y),Vector2(x+26,578),Vector2(x-28,578)],chimney)
		draw_rect(Rect2(x-19,y,38,9),Color("648c8d"))
		for j in 3: draw_rect(Rect2(x-16,y+19+j*25,32,11),Color("dcb585"))
	for i in 7:
		var x := 1190+i*111
		var y := 500+int(cos(i*1.74)*92)
		var brick := Color("91b0a0") if i%2 else Color("84a69b")
		draw_colored_polygon([Vector2(x,y),Vector2(x+114,y-53),Vector2(x+114,945),Vector2(x,945)],brick)
		draw_line(Vector2(x,y),Vector2(x+114,y-53),Color("64918c"),6)
		for j in 4:
			for k in 2:
				var w := Vector2(x+18+j*24,y+30+k*79)
				draw_arc(w,6,PI,TAU,14,Color("f8e6b5"),11)
				draw_rect(Rect2(w.x-11,w.y,22,41),Color("f8e6b5"))
				draw_line(w-Vector2(0,10),w+Vector2(0,46),brick,3)
	_wash(1130,475,770,500,Color("fff0b400"),Color("ffe0a8"))
