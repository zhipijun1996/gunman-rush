extends "p14_ink.gd"
## Cool air in the hollow. The curve of the bank continues under the basket.
const BARK := Color("38585a")
const LILAC := Color("ada6df")
const CORD := Color("e9be75")

func _draw() -> void:
	wash(Rect2(0,667,1750,193),Color("49797700"),Color("629c94"))
	wash(Rect2(0,860,1750,550),Color("629c94"),Color("497778"))
	wash(Rect2(0,1410,1750,840),Color("497778"),Color("404f71"))
	patch([273,814,461,782,654,789,531,866,457,924,374,1091,289,1439,274,1471],Color("336166a3"))
	patch([909,763,1173,864,1195,1740,1082,1223,1088,994,1024,883],Color("315e658a"))
	draw_polygon([Vector2(430,740),Vector2(908,712),Vector2(1128,1489),Vector2(654,1482)],
		[Color("f7d39813"),Color("e0ffbc38"),Color("d2f4a900"),Color("c7cd8200")])
	# A sweeping scallop of sediment stops behind the high, guarded lip.
	patch([270,1502,464,1418,648,1364,783,1350,967,1283,1150,1121,1150,1640,1030,1484,889,1427,759,1411,550,1424],Color("5a8a7d"))
	patch([285,1494,492,1418,659,1370,815,1349,603,1398],Color("80a883"))
	patch([669,1800,793,1688,882,1561,1039,1478,1150,1451,1150,1686,990,1750,893,1945,747,1999],Color("538787"))
	patch([1150,1530,1117,1594,1039,1646,910,1669,1037,1602],Color("709b90"))
	patch([630,1695,726,1741,839,1816,906,1917,920,2088,635,2171],Color("314c60"))
	patch([1150,1692,992,1843,935,1950,886,2148,1170,2186],Color("374964"))
	for pin: Vector2 in [Vector2(846,2187),Vector2(1030,1887),Vector2(751,1709)]:
		for j in 12:
			draw_circle(pin,30+13*j,Color("abb2ff0a"))
	_boughs()
	_guides()

func _boughs() -> void:
	# The exposed roots are broad near their banks, fine on the undercut.
	_root([Vector2(102,879),Vector2(420,909),Vector2(352,790),Vector2(605,792)],39,Color("b7976f"))
	_root([Vector2(347,873),Vector2(493,846),Vector2(303,983),Vector2(356,1054)],16,Color("ad966f"))
	_root([Vector2(369,876),Vector2(539,815),Vector2(328,949),Vector2(452,982)],9,Color("918e72"))
	_root([Vector2(1176,849),Vector2(768,709),Vector2(1093,925),Vector2(999,1028)],37,Color("a7946d"))
	_root([Vector2(983,898),Vector2(1001,974),Vector2(1076,933),Vector2(1066,1024)],10,Color("af9c73"))
	_root([Vector2(372,1291),Vector2(326,1535),Vector2(604,1254),Vector2(794,1397)],29,Color("999687"))
	_root([Vector2(376,1374),Vector2(494,1380),Vector2(449,1415),Vector2(645,1416)],9,Color("aba4ae"))
	_root([Vector2(1189,1324),Vector2(1195,1529),Vector2(967,1379),Vector2(1016,1617)],38,Color("a297a9"))
	_root([Vector2(1077,1463),Vector2(967,1519),Vector2(1184,1545),Vector2(1052,1637)],13,LILAC)
	_root([Vector2(576,1606),Vector2(895,1518),Vector2(707,1685),Vector2(767,1820)],30,LILAC)
	_root([Vector2(762,1617),Vector2(766,1658),Vector2(846,1688),Vector2(839,1766)],11,LILAC)
	_root([Vector2(1196,1709),Vector2(976,1881),Vector2(1043,1784),Vector2(923,2028)],31,LILAC)
	_root([Vector2(1047,1810),Vector2(936,1956),Vector2(1099,1910),Vector2(1092,1980)],14,LILAC)
	_root([Vector2(568,1923),Vector2(753,1932),Vector2(770,1955),Vector2(747,2071)],19,LILAC)

func _root(path: Array[Vector2], size: float, bounce: Color) -> void:
	var a := path[0]
	var rim := PackedVector2Array()
	for j in 24:
		var t := (j+1)/24.0
		var b := path[0].bezier_interpolate(path[1],path[2],path[3],t)
		var w := size*(1.025-t)
		var shift := (b-a).normalized().orthogonal()*w*.32
		if path[0].x < path[3].x: shift = -shift
		draw_line(a,b,BARK,w,true)
		draw_circle(a,w*.5,BARK)
		rim.append(a+shift)
		a = b
	for i in range(1,rim.size()):
		draw_line(rim[i-1],rim[i],bounce,size*.23*(1-i/24.0),true)

func _guides() -> void:
	# The two suspended strands disappear behind each solid lip.
	var strand := PackedVector2Array([Vector2(703,1112),Vector2(747,1175),Vector2(747,1325),Vector2(763,1392),
		Vector2(922,1471),Vector2(990,1564),Vector2(977,1657),Vector2(805,1791),Vector2(752,1884),Vector2(847,2004),Vector2(847,2210)])
	for side in [-1,1]:
		var rope := strand.duplicate()
		for i in rope.size():
			rope[i].x += side*(125 if i==0 else 47 if i<4 else 30)
		draw_polyline(rope,Color("485961"),7,true)
		draw_polyline(rope,Color("d5af74"),3.5,true)
		for j in [1,3,5,8,9]:
			draw_circle(rope[j],6,Color("526364"))
			draw_circle(rope[j],3,CORD)
