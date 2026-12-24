extends "brush.gd"
## A pale ridge above the roofs, a pool of afternoon sun in each arcade below.
var rng := RandomNumberGenerator.new()

func _draw() -> void:
	rng.seed = 814
	_horizon()
	_courtyard()
	_tree()
	_house(345,100,Color("477376"))
	_house(1260,123,WINE)
	_house(2310,154,Color("536578"),false)
	_furniture()
	_stations()
	_laundry_posts()
	_stoops()
	_lookout()

func _horizon() -> void:
	wash(-650,-400,4100,1020,Color("559bad"),Color("fce8bc"))
	box(-650,620,4100,1320,Color("fce8bc"))
	glow(1103,328,298,Color("fff7cf99"))
	disc(1103,328,49,CREAM)
	for i in 40:
		var x := rng.randf_range(-100,3080)
		var y := rng.randf_range(0,590)
		var w := rng.randf_range(51,229)
		cut([x-w,y,x+w*.3,y-10,x+w*.65,y-22,x+w,y-4],Color("fff3d85c"))
	for j in 3:
		var ridge := PackedVector2Array()
		for i in range(-32,114):
			var x := i*32
			var y := 624+j*65+sin(i*.28+j*5)*(60-j*13)+sin(i*.72)*19
			ridge.append(Vector2(x,y))
		ridge.append(Vector2(3650,910))
		ridge.append(Vector2(-1024,910))
		draw_colored_polygon(ridge,[Color("ced4bf"),Color("b4c5ae"),Color("94ac96")][j])
		if j == 1:
			for i in range(-1,22):
				var x := i*159+rng.randf_range(-30,40)
				var y := rng.randf_range(635,766)
				var w := rng.randf_range(34,78)
				box(x-w,y,2*w,856-y,Color("d7cfaa"))
				cut([x-w-9,y+7,x-w*.6,y-w*.88,x+w*.19,y-w*.88,x+w+12,y+7],Color("a8b6a0"))
				for k in range(-1,2): box(x+k*w*.6-6,y+19,12,24,Color("f7e2b2"))
	for i in 130:
		var x := rng.randf_range(-150,3072)
		oval(x,836+sin(x*.013)*18,rng.randf_range(28,100),rng.randf_range(23,57),Color("768f7c"))
	for x in [98,582,1448,1952,2566,2800]:
		glow(x,736,182,Color("fff4bf54"))

func _tree() -> void:
	# The fork supporting the nest stays in register with the lift.
	var bark := Color("565460")
	cut([608,868,678,763,698,613,590,501,452,456,319,341,466,421,615,459,527,318,457,263,568,304,740,502,802,370,889,266,837,383,806,523,871,473,914,445,944,435,902,482,814,569,765,716,784,813,839,868],bark)
	cut([617,868,701,773,722,602,703,533,617,459,740,502,826,343,753,555,782,553,727,662,728,834],Color("716264"))
	cut([744,863,771,605,917,444,948,433,808,571,770,732,789,846],Color("a87b58"))
	cut([373,394,464,422,620,463,584,390,663,484,548,470],Color("ae835e"))
	for i in 10:
		var x := 689+8*i
		rod(x,800-i*2,x+12,706-i*3,2,Color("ead29a36"))
	for branch in [Vector2(279,360),Vector2(477,353),Vector2(565,224),Vector2(726,270),Vector2(843,209),Vector2(485,492),Vector2(675,397),Vector2(1229,479)]:
		if branch.x>1000:
			cut([1320,689,1270,553,1149,475,1244,496,1340,564,1386,740],bark)
		for j in 10:
			var p: Vector2 = branch+Vector2(rng.randf_range(-100,86),rng.randf_range(-44,43))
			var r := rng.randf_range(43,104)
			oval(p.x,p.y,r*1.3,r*.72,Color("446865"))
			oval(p.x+6,p.y-16,r*1.27,r*.65,Color("759773"))
			oval(p.x+31,p.y-32,r*.92,r*.46,Color("abc075"))
			oval(p.x+57,p.y-48,r*.57,r*.31,Color("edce7a"))
			for k in 7:
				var f := p+Vector2(rng.randf_range(-r,r),rng.randf_range(-r*.65,r*.7))
				rod(f.x,f.y,f.x+9,f.y-4,4,Color("ffe79a89"))
	cut([160,323,257,323,775,866,459,866],Color("fff2a314"))
	cut([174,311,216,311,730,860,631,860],Color("fff2a31a"))

func _house(x: float,w: float,roof: Color,door := true) -> void:
	var y := 762-w*.24
	var left := x-w
	var right := x+w
	box(left-2,y,2*w+4,868-y,BLUE)
	wash(left+3,y,2*w-6,862-y,Color("a2755e"),Color("f9cf89"))
	box(left+8,y+14,w*.31,842-y,Color("b0785d"))
	box(right-46,y+14,42,842-y,Color("ffdf99"))
	box(left+26,y-116,26,90,BEAM)
	box(left+20,y-124,39,13,OAK)
	box(left+21,y-124,37,3,HONEY)
	var e := y-19
	cut([left-21,y+8,x-w*.49,e-65,x-3,e-83,x+w*.69,e-66,right+18,y+8],INK)
	cut([left-18,y,x-w*.48,e-61,x-3,e-81,x+w*.67,e-63,right+15,y],roof)
	cut([x-3,e-81,x+w*.67,e-63,right+15,y,x+48,y],Color("ffbd6944"))
	for i in 6:
		var a := (i+1)/6.0
		var wid := w*(.49+.59*a)
		rod(x-wid+6,e-60+78*a,x+wid,e-60+78*a,3,Color("ffc69547"))
	rod(left-20,y+2,right+20,y+2,7,BEAM)
	rod(left-19,y,right+16,y,3,HONEY)
	for post in [left+5,x-38,x+38,right-5]:
		box(post-5,y+6,10,862-y,BEAM)
		box(post+1,y+6,3,862-y,OAK)
	for side in [-1,1]:
		var u: float = x+side*w*.68
		box(u-19,771,38,52,BEAM)
		box(u-16,775,32,43,HONEY)
		box(u-14,778,28,31,CREAM)
		box(u-2,774,4,46,OAK)
		box(u-15,794,30,3,OAK)
		box(u-22,822,44,6,BEAM)
		glow(u,797,42,Color("ffc86270"))
	if not door:
		wheel(x,767,31)
		return
	disc(x,804,32,BEAM)
	box(x-32,803,64,65,BEAM)
	disc(x,804,27,CREAM)
	box(x-27,804,54,64,CREAM)
	disc(x,804,24,INK)
	box(x-24,804,48,64,INK)
	wash(x-20,802,40,66,DARK,Color("fd9c55"))
	cut([x-25,801,x-4,811,x-4,861,x-25,868],OAK)
	disc(x-9,837,2,CREAM)
	box(x-33,864,66,4,CREAM)
	rod(x,737,x,752,3,DARK)
	chime(x,761,13)
	glow(x,758,34,Color("ffd7684c"))

func _courtyard() -> void:
	wash(-100,868,3100,317,Color("39415a"),Color("b47354"))
	wash(815,1146,385,652,Color("83504b"),INK)
	for x in [351,552,756,1008,1279,1549,1819,2050]:
		var r := 85 if x<900 else 114
		var y := 958 if x<900 else 1016
		disc(x,y,r,Color("5a4650"))
		box(x-r,y,r*2,1186-y,Color("5a4650"))
		disc(x,y,r-11,Color("dfab78"))
		wash(x-r+11,y,2*r-22,1186-y,Color("dfab78"),Color("b56e53"))
		for k in range(-2,3):
			box(x+k*24-4,y-66,8,1182-y,Color("754d4f35"))
		rod(x-r-9,y-54,x-r+49,y-67,7,BEAM)
		rod(x-r-9,y-54,x-r-9,1148,15,BEAM)
		rod(x-r-3,y-54,x-r-3,1148,4,OAK)
	for y in [1228,1403,1578]:
		disc(1010,y,77,Color("413448"))
		box(933,y,154,101,Color("413448"))
		for i in 5: box(954+i*28,y-49,6,144,Color("564153"))
		box(937,y+97,146,6,Color("a67056"))
	wash(0,884,2010,75,Color("19233da3"),Color("19233d00"))
	for x in [280,471,655,874,1146,1409,1675,1949]:
		var y := 912 if x<900 else 962
		rod(x,882,x,y,2,DARK)
		box(x-10,y,20,23,BEAM)
		box(x-7,y+3,14,16,HONEY)
		box(x-4,y+4,8,14,CREAM)
		glow(x,y+12,73,Color("ffc15891"))
	# Chimney, warm stone oven, dark mouth and baking shelf.
	box(352,884,68,102,Color("75484b"))
	disc(390,988,53,BEAM)
	box(337,988,106,52,BEAM)
	disc(390,988,45,OAK)
	disc(390,988,34,DARK)
	box(356,988,68,24,DARK)
	box(325,1012,128,9,INK)
	box(327,1011,124,3,HONEY)

func _table(x: float,y: float,w: float) -> void:
	for leg in [x+6,x+w-12]: box(leg,y,7,26,DARK)
	box(x,y,w,7,BEAM)
	box(x,y,w,3,CREAM)
	box(x+8,y,w*.46,14,WINE)
	box(x+9,y+9,w*.46,2,HONEY)
	for i in 3:
		var u := x+w*(.46+i*.19)
		oval(u,y-4,8,4,BLUE)
		box(u-9,y-8,18,3,CREAM)

func _furniture() -> void:
	_table(636,1014,78)
	_table(1440,1120,266)
	_table(838,841,84)
	# Brass contact pads flank the empty dining seat.
	for x in [604,636]:
		box(x-3,991,6,49,INK)
		box(x-2,992,4,15,HONEY)
		disc(x,1000,5,SEA)
		disc(x,1000,3,MINT)
	box(598,1014,44,9,INK)
	box(598,1014,44,4,HONEY)
	box(604,1011,32,4,MINT)
	for x in [844,872,902]:
		rod(x,773,x,792,2,BEAM)
		chime(x,801,8)
	box(833,769,88,6,BEAM)
	box(911,774,5,67,BEAM)
	cut([821,768,843,743,907,743,929,768],WINE)
	cut([844,743,907,743,923,764,838,764],RED)
	rod(822,768,929,768,3,HONEY)
	# A covered cart and a workbench await their owners.
	for x in [1790,1854]: wheel(x,852,14)
	box(1768,814,109,26,BEAM)
	box(1766,813,113,5,HONEY)
	for x in [1776,1869]: box(x,771,5,48,BLUE)
	cut([1755,786,1776,744,1858,744,1889,786],SEA)
	for i in 5:
		var x := 1759+i*26
		cut([x,786,x+20-i*8,744,x+31-i*8,744,x+15,786],CREAM)
	for i in 4: disc(1788+23*i,805,9,OAK)
	box(2406,765,62,103,BEAM)
	box(2411,770,52,93,BLUE)
	for i in 3:
		box(2409,797+i*28,56,3,OAK)
		wheel(2425,785+i*28,10,i*.19)
		wheel(2445,791+i*28,6)
	_table(2265,842,97)

func _stations() -> void:
	box(121,796,8,72,BEAM)
	cut([94,802,140,802,156,813,140,823,94,823],INK)
	cut([97,805,139,805,151,813,139,820,97,820],HONEY)
	for i in 2: box(106,808+i*6,23-i*3,2,BEAM)
	box(226,767,8,101,BEAM)
	box(203,756,54,9,DARK)
	cut([195,758,230,731,265,758],SEA)
	rod(196,756,264,756,3,HONEY)
	chime(230,782,19)
	box(218,822,24,46,INK)
	disc(230,823,14,INK)
	disc(230,823,10,HONEY)
	disc(230,823,7,SEA)
	if session.state.has("travel_P08"):
		disc(230,823,5,MINT)
		glow(230,823,40,Color("80ffd267"))

func _laundry_posts() -> void:
	for x in [1395,1680,1918,2208,2490,2680]:
		box(x-4,707,8,161,BEAM)
		box(x,710,3,158,OAK)
		disc(x,707,6,HONEY)

func _stoops() -> void:
	# The inn has a brass key on its gable. Mira hangs a cluster of little bells.
	for x in [345,1260]:
		for side in [-1,1]:
			var u: float = x+side*(69 if x==345 else 85)
			box(u-21,827,42,11,BEAM)
			box(u-18,830,36,5,OAK)
			for i in 9:
				var at := Vector2(u+i*5-20,822+sin(i*1.38)*4)
				var top := at-Vector2(2,6+cos(i)*5)
				draw_line(at+Vector2(0,5),top,Color("628159"),6,true)
				draw_circle(top,3.5,Color("ef9a68") if i%3==0 else CREAM)
				draw_circle(top,1.5,HONEY)
			cut([u-17,838,u-6,838,u-11,854],SEA)
			cut([u+6,838,u+15,838,u+17,848],SEA)
		var e := 680 if x==345 else 672
		disc(x,e,27,INK)
		disc(x,e,24,HONEY)
		disc(x,e,22,BLUE)
		if x==345:
			draw_arc(Vector2(x,e-7),7,0,TAU,18,HONEY,4,true)
			box(x-2,e-1,4,17,HONEY)
			box(x,e+11,9,4,HONEY)
		else:
			chime(x,e-2,16)
		for k in 4:
			var v := Vector2(x,e)+Vector2.from_angle(k*PI*.5)*24
			draw_circle(v,2.2,CREAM)
	# The middle bays have a high rail with the day's used pots draining on hooks.
	for p in [Vector2(503,944),Vector2(1284,1017),Vector2(1580,995),Vector2(1836,987)]:
		var x: float = p.x
		var y: float = p.y
		box(x-48,y,96,6,BEAM)
		box(x-48,y,96,2,HONEY)
		for j in 4:
			var u := x-35+j*23
			var h := 16+sin(j*3.4)*8
			rod(u,y+2,u,y+h,3,BEAM)
			disc(u,y+h+8,10,BEAM)
			disc(u,y+h+8,8,OAK if j%2 else BLUE)
			draw_arc(Vector2(u,y+h+8),8,0,PI*.75,8,HONEY,2,true)
	for x in [1161,1233,1537,1600,1825,1901]:
		box(x-24,1120,48,23,BEAM)
		box(x-21,1123,42,17,OAK)
		rod(x-19,1138,x+18,1125,3,BEAM)
		oval(x,1144,27,2,DARK)
	for x in [301,468,1864,1947]:
		var y := 1040 if x<700 else 1146
		box(x-18,y-41,36,41,BEAM)
		box(x-13,y-40,18,38,OAK)
		oval(x,y-41,18,4,HONEY)
		for j in 2: box(x-19,y-34+j*24,38,4,BLUE)
	# A lantern tucked under the stonework keeps the lower switchbacks in sight.
	for i in 3:
		var y := 1233+i*178
		var x := 1090 if i%2 else 932
		rod(x,y-59,x,y-13,3,DARK)
		box(x-10,y-13,20,26,BEAM)
		box(x-8,y-10,16,20,HONEY)
		box(x-5,y-9,10,17,CREAM)
		glow(x,y,87,Color("ffb94b90"))

func _lookout() -> void:
	# The gallery recedes behind the crown. Only the narrow sill is walkable.
	for x in [856,947,1060,1117]:
		box(x-7,-30,14,92,BEAM)
		box(x-2,-30,6,92,OAK)
		if x>1000:
			rod(x,62,x,130,3,BEAM)
			chime(x,133,14)
	for x in [875,924]:
		rod(x,91,x-53,151,9,BEAM)
		rod(x,91,x-53,151,3,OAK)
	box(837,73,12,121,BEAM)
	box(848,91,84,3,OAK)
	box(853,41,51,6,BEAM)
	for x in [858,894]: box(x,45,5,27,BEAM)
	box(851,24,54,13,OAK)
	box(850,23,57,3,HONEY)
	glow(998,0,136,Color("fff1b687"))
