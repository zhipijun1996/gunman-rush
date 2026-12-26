extends Node2D
## Distant planes only. Everything here lies behind the traversable yard.
var age := 0.0

func _band(y: float, bottom: float, a: Color, b: Color) -> void:
	draw_polygon(PackedVector2Array([Vector2(560,y),Vector2(1440,y),
		Vector2(1440,bottom),Vector2(560,bottom)]),PackedColorArray([a,a,b,b]))

func _shape(xy: Array, tint: Color) -> void:
	var points := PackedVector2Array()
	for i in range(0,xy.size(),2):
		points.append(Vector2(xy[i],xy[i+1]))
	draw_colored_polygon(points,tint)

func _mill(at: Vector2, scale_factor: float, offset: float, shade: Color, cloth: Color) -> void:
	var size := Vector2.ONE*scale_factor
	draw_set_transform(at,0,size)
	_shape([-31,153,-14,6,-20,6,-17,-7,-2,-23,14,-14,19,4,14,6,29,153],shade)
	_shape([2,13,12,7,24,143,3,143],Color("25476520"))
	for i in 3:
		draw_rect(Rect2(-6,25+31*i,4,9),cloth)
	draw_rect(Rect2(-27,72,54,4),shade)
	for i in 4:
		draw_set_transform(at,age*(0.21/scale_factor)+i*TAU/4+offset,size)
		draw_line(Vector2.ZERO,Vector2(0,-122),shade,3)
		_shape([-1,-118,21,-118,17,-63,8,-34,-1,-40],cloth)
		for y in [46,72,98,117]:
			draw_line(Vector2(0,-y),Vector2(6+y*.125,-y),shade,1.4)
		draw_line(Vector2(8,-34),Vector2(0,-22),shade,1)
		draw_line(Vector2(21,-118),Vector2(25,-104),cloth,2)
		draw_line(Vector2(21,-118),Vector2(17,-63),shade,1)
	draw_set_transform(at,0,size)
	draw_circle(Vector2.ZERO,10,shade)
	draw_circle(Vector2.ZERO,5,cloth)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	draw_rect(Rect2(0,-500,2000,1600),Color("44647a"))
	_band(105,310,Color("426988"),Color("c2d8bb"))
	_band(310,438,Color("c2d8bb"),Color("ffe2a1"))
	var sun := Vector2(1137,277)
	for i in range(8,0,-1):
		draw_circle(sun,45+19*i,Color("ffe59a0e"))
	draw_circle(sun,55,Color("fff1bd"))
	# Long streamers break up the disk without introducing bright moving points.
	_shape([705,251,794,244,856,221,895,223,915,219,972,240,1085,249],Color("dce3c142"))
	_shape([945,282,1040,271,1065,278,1186,284,1083,286],Color("c7d7bb"))
	_shape([1080,314,1202,303,1245,282,1295,286,1352,311],Color("cedbc0"))
	_shape([1185,228,1266,216,1320,186,1360,194,1417,171,1424,201],Color("e1eecc4a"))
	_shape([544,333,610,294,722,284,771,301,846,303,991,322,781,321],Color("e6efcb73"))
	for i in 11:
		var x := 560+fposmod(193*i+age*(5+i%4),880)
		var y := 193+i*14
		draw_line(Vector2(x,y),Vector2(x+19+(i*31)%87,y-2),Color("f8edbe61"),1.4)
	_shape([556,390,737,350,810,364,948,337,1003,350,1076,346,1147,374,1265,354,1446,310,
		1446,458,556,458],Color("b5bfaa"))
	_mill(Vector2(839,389),.33,1,Color("93b0a4"),Color("b7c7a9"))
	_mill(Vector2(1308,291),.94,.79,Color("799a97"),Color("9db6a2"))
	_mill(Vector2(678,351),.62,.33,Color("799896"),Color("a5bea6"))
	_shape([553,367,641,383,680,379,737,412,831,401,961,421,1068,394,1171,408,1318,365,
		1425,350,1443,519,550,519],Color("7fa6a0"))
	_shape([546,396,654,398,812,430,972,442,1142,429,1252,403,1348,403,1434,393,
		1441,509,550,509],Color("689291"))
	_shape([565,437,647,422,791,443,909,454,1016,444,1127,462,1305,438,1441,441,
		1441,525,565,525],Color("517c84"))
	_band(443,580,Color("81a99900"),Color("356274"))
	# Receding furrows and distant seed heads stay low-contrast behind shots.
	for i in 62:
		var x := float(574+(i*137)%850)
		var y := 477+(i*11)%86
		draw_line(Vector2(x,y),Vector2(x+11+i%48,y-1),Color("b3c98d31"),1+i%2)
	for i in 102:
		var x := 580+i*8+4*sin(i*3.7)
		var y := 500+sin(x*.028)*6+sin(x*.013)*11+sin(i*1.89)*8+7
		var tip := Vector2(x+5+3*sin(age*2-x*.013),y)
		draw_line(Vector2(x,y+15),tip,Color("9faf8132"),1.5)
		draw_line(tip,tip+Vector2(5,-5),Color("dfc78041"),2.5)
	_band(508,575,Color("395d6c00"),Color("223e53d0"))
