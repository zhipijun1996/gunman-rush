extends Node2D
## Cut stone and reflected light. All playable lips come from the physics outlines.
const STREAM := "res://space1/stream.gd"
const STONE := Color("12232f")
const DEEP := Color("0c1b28")
var host
var solids: Array[PackedVector2Array] = []

func setup(room) -> void:
	host = room
	solids.assign(room.polys)
	for box in room.plan.ground:
		var a := Vector2(box[0], box[1])
		var b := a + Vector2(box[2], box[3])
		solids.append(PackedVector2Array([a, Vector2(b.x,a.y), b, Vector2(a.x,b.y)]))
	if ResourceLoader.exists(STREAM):
		var stream = load(STREAM).new()
		add_child(stream)
		stream.setup(room)

func _path(coords: Array) -> PackedVector2Array:
	var path := PackedVector2Array()
	for i in range(0, coords.size(), 2):
		path.append(Vector2(coords[i], coords[i+1]))
	return path

func _tone(col: Color, coords: Array) -> void:
	draw_colored_polygon(_path(coords), col)

func _wash(coords: Array, a: Vector2, b: Vector2, c: Color, d: Color) -> void:
	var p := _path(coords)
	var colors := PackedColorArray()
	for v in p:
		colors.append(c.lerp(d, clampf((v-a).dot(b-a)/(b-a).length_squared(),0,1)))
	draw_polygon(p,colors)

func _draw() -> void:
	_wash([0,0,2950,0,2950,1700,0,1700], Vector2(0,400), Vector2(0,1650), "617f88", "293f50")
	_west()
	_skylight()
	_east()
	_floor_light()
	for hull in solids:
		draw_colored_polygon(hull, STONE)
	_facets()
	for hull in solids:
		_feet(hull)
	for ledge in host.plan.ledges:
		_walkway(ledge[0], ledge[1], ledge[2])
	for anchor in host.plan.hooks:
		_hook(Vector2(anchor[0],anchor[1]))
	if not host.collected:
		_prize(host.prize)
	_sills()

func _west() -> void:
	# A shallow backlit gorge opens towards the left boundary.
	_wash([0,300,810,300,735,1080,0,1320], Vector2(0,690), Vector2(678,830), "f7ecc5", "729398")
	_tone("bed2b4",[0,800,93,785,132,756,149,695,168,684,190,584,314,501,372,615,505,669,537,934,0,1044])
	_tone("94b3aa",[0,942,182,883,233,851,280,718,308,696,355,573,481,479,597,483,720,690,701,1099,53,1156])
	_wash([0,995,237,923,385,837,450,772,472,768,570,635,643,579,763,422,927,361,889,993,0,1335], Vector2(540,556),Vector2(260,1243),"55717b","324d5c")
	_tone("496472",[0,1102,185,1057,255,1001,407,946,580,799,611,793,717,703,667,976,149,1354,0,1334])
	_tone("314858",[0,1188,116,1163,280,1107,351,1070,473,1043,572,986,735,876,714,1503,0,1504])
	_wash([0,575,131,591,540,730,680,822,495,895,0,654],Vector2(0,540),Vector2(653,833),"fff5cb80","d7e9b514")
	_wash([0,685,502,876,375,924,0,780],Vector2(0,645),Vector2(478,891),"ffffdf59","f4f9d909")
	_wash([0,925,167,820,347,812,609,885,430,1037,194,1181,0,1237],Vector2(68,864),Vector2(346,1160),"dde3ac50","9cb5a307")

	# Cold bounce under the west sill. The closed flank has no glowing rim.
	_wash([0,950,132,950,180,1012,124,1140,202,1289,0,1325],Vector2(11,1100),Vector2(159,1089),"192d3c","23384900")
	_wash([0,962,126,950,78,1014,53,1125,95,1210,113,1307,0,1311],Vector2(14,1100),Vector2(104,1100),"192b39","283d4b88")
	_tone("203645",[0,961,102,950,50,1001,23,1077,32,1138,70,1274,135,1314,0,1320])

func _skylight() -> void:
	# The shaft lights only the crest. A second, cooler ridge screens the fork.
	_wash([724,0,1881,0,1770,825,1624,1640,842,1330,795,913,699,645],Vector2(1079,100),Vector2(1490,1072),"9fbcb6","384f5e")
	_tone("65818a",[754,238,1034,347,1064,428,1012,566,1007,658,873,812,763,1001,715,844,725,661])
	_tone("536f7b",[718,870,887,729,983,697,1161,563,1238,545,1411,396,1420,329,1512,318,1509,855])
	_tone("425f6d",[1287,556,1345,472,1392,430,1435,292,1533,342,1752,841,1516,971,1468,718,1398,610])
	_tone("334b5b",[1080,1036,1327,699,1485,636,1617,495,1726,1054,1536,1235])
	_wash([1044,0,1437,0,1355,632,1257,742,1070,833,902,863],Vector2(1163,27),Vector2(1097,765),"f2f7d7","99d5cb36")
	_wash([1125,0,1352,0,1208,606,1059,784,1022,778],Vector2(1152,116),Vector2(1110,784),"fff9dbcb","c5edd97e")
	_tone("f9f5d52c",[1375,0,1395,0,1271,585,1225,654])
	_tone("f3efd72b",[1090,142,1108,0,1062,434,930,813,955,659])

func _east() -> void:
	# Dry, warmer branch above the low reflected light.
	_wash([1580,478,2042,237,2605,176,2832,512,2575,695,1798,829,1618,770],Vector2(1640,670),Vector2(2533,426),"394e56","c1a86e")
	_tone("354953",[1602,511,2494,224,2655,354,2350,352,2159,412,2097,481,1997,515,1955,569,1732,630])
	_tone("4a5756",[1610,696,1720,654,1875,607,1961,602,2163,484,2360,419,2316,531,1956,759,1753,851])
	# The upper passage is in the overhang's shadow until the crest catches sun.
	_wash([1784,816,2056,641,2151,566,2441,429,2559,413,2521,523,1800,859],Vector2(1990,713),Vector2(2411,504),"45545a","f5de9e")
	_tone("203542",[1595,566,1976,421,2132,491,2092,537,1923,633,1895,744,1782,822,1617,768])
	_tone("182b39",[1691,567,1862,489,2065,411,2031,596,1850,769,1776,850,1695,833,1712,682])
	_wash([1616,759,1678,742,1751,739,1807,730,1863,758,1787,783,1624,777],Vector2(1638,754),Vector2(1773,744),"987651ad","35414b00")
	_wash([1544,853,1658,813,1821,826,2198,648,2422,580,2609,320,2950,381,2950,1238,1705,1238],Vector2(1819,932),Vector2(2813,722),"59747d","f6eccc")
	_tone("b8c9ac",[2180,939,2404,775,2520,636,2636,564,2688,439,2770,436,2868,614,2950,669,2950,982])
	_tone("92aea4",[1861,998,2138,864,2264,837,2425,721,2511,704,2612,608,2631,663,2695,712,2832,750,2950,856,2950,1043])
	_tone("789598",[1817,996,2034,899,2157,898,2288,828,2440,796,2519,831,2650,789,2756,870,2950,876,2950,1006])
	_tone("5b7983",[1592,1167,1638,986,1828,927,1968,949,2100,955,2250,907,2466,896,2573,935,2950,923,2950,1099])
	_wash([1535,1164,1715,957,2170,804,2950,505,2950,950,2381,975,1683,1061,1578,1179],Vector2(1678,999),Vector2(2920,690),"bacda421","fff8ced9")
	_wash([1780,984,2633,638,2950,508,2950,626,2260,858,2011,948],Vector2(1980,950),Vector2(2930,590),"fff8c40c","fff8ccc3")
	_tone("fff4c436",[2322,885,2950,656,2950,717,2664,780])
	_tone("bedbcc52",[1711,979,1928,977,2400,912,2950,897,2950,962,1646,1054])

	_wash([2456,948,2711,897,2817,881,2950,886,2950,970,2456,973], Vector2(2721,958),Vector2(2695,884),"83b2a8","a3c9b600")
	_wash([2738,942,2811,923,2950,928,2950,950,2763,955],Vector2(2869,950),Vector2(2801,925),"5e8787","91b8a839")

	# Light reflected back from the fruit bank picks out the shallow landing.
	_wash([1514,1019,1629,918,1956,855,2282,830,2236,932,1943,994,1683,1027],Vector2(1553,1000),Vector2(1994,951),"b8d8b814","fef3c687")
	_wash([1607,1002,1746,957,2011,947,2220,912,2136,955,1936,1015,1634,1023],Vector2(1636,1003),Vector2(1927,967),"b7e6d247","d3e3c476")

func _floor_light() -> void:
	_tone("314755",[372,1397,599,1217,768,1091,1231,1276,1477,1132,1508,1176,1684,1100,1739,1764,470,1701])
	_tone("263c4b",[580,1467,727,1408,781,1357,889,1332,1187,1304,1274,1422,1337,1523,1555,1399,1760,1494,1741,1700,658,1700])
	_wash([1301,1554,1459,1442,1467,1251,1599,1152,1662,1012,1773,987,1713,1658,1418,1656],Vector2(1482,1551),Vector2(1763,1036),"355363","88a5a1")
	_wash([574,1489,697,1402,882,1387,1166,1518,1476,1593,1114,1679,660,1719],Vector2(881,1658),Vector2(928,1377),"79a5a6","36536300")
	_tone("47717c",[429,1424,619,1474,781,1534,867,1555,1040,1602,1249,1618,1465,1569,1652,1534,1941,1664,479,1703])
	_wash([660,1700,633,1485,768,1511,951,1571,1142,1648,1192,1700],Vector2(882,1700),Vector2(898,1495),"cce1ba","75aaae17")
	_tone("87b3b966",[1014,1643,1434,1613,1591,1560,1674,1570,1737,1656,1006,1676])
	_wash([1634,1492,1701,1400,2134,1425,2111,1695,1647,1669],Vector2(1680,1493),Vector2(2048,1621),"394952","b28b58")
	_tone("746b58",[1693,1454,1955,1432,2118,1597,2091,1685,1776,1672,1806,1530])
	_wash([1710,1635,1790,1590,1893,1576,1973,1490,2081,1549,2076,1708,1711,1659],Vector2(1730,1588),Vector2(2023,1641),"a48656","f1d492")
	_tone("ffe7a790",[1686,1646,1824,1624,2009,1610,2072,1582,2094,1666,1691,1665])

func _cut(col: Color, coords: Array) -> void:
	var shard := _path(coords)
	for hull in solids:
		for part in Geometry2D.intersect_polygons(hull, shard):
			if not Geometry2D.triangulate_polygon(part).is_empty():
				draw_colored_polygon(part, col)

func _facets() -> void:
	# Thin lit planes wrap into the silhouettes. Clipping keeps the lips exact.
	_cut("1e3340",[0,228,178,138,297,271,501,309,891,179,1045,312,1111,497,0,646])
	_cut("2e4651",[0,383,149,328,329,359,484,414,590,410,791,351,853,375,1015,422,1037,357,1094,236,1077,512,0,597])
	_cut("203741",[325,476,338,431,647,322,852,352,548,483,496,555,372,566])
	_cut("243b49",[1454,376,1595,489,1733,481,1869,445,2090,341,2128,286,2411,162,2708,171,2950,254,2950,571,1460,769])
	_cut("1a303e",[1664,546,2170,204,2478,198,2699,257,2552,305,2250,293,1788,550])
	_cut("35505a",[1912,512,2227,276,2503,259,2567,288,2698,397,2950,504,2950,616,2132,505])
	_cut("223644",[0,1209,390,1138,642,1457,711,1537,742,1719,114,1584])
	_cut("35505b",[0,860,203,915,42,1052,8,1007])
	_cut("2f4855",[40,1256,448,1131,810,1539,660,1631,654,1542,416,1459,344,1371,222,1339,72,1339])
	_cut("1e3442",[500,1070,908,613,1212,675,1380,825,1477,903,1513,1239,1361,1090,1306,1014,1164,991,974,1093,772,1108,658,1150,495,1084])
	_cut("2b4552",[538,1077,866,741,1096,642,1201,739,1166,838,1078,918,912,932,780,1040,709,1053,625,1127])
	_cut("38525a",[642,851,1105,628,1173,719,1084,803,851,919,725,936,710,1006,661,1056])
	_cut(DEEP,[733,1360,934,1182,1079,1158,1124,1082,1283,1056,1321,1091,1320,1268,1190,1410,1165,1525])
	_cut("1f3541",[1259,1502,1293,1425,1417,1268,1442,1123,1516,1044,1494,1471])
	_cut("28404b",[1598,732,1916,670,2271,420,2582,423,2462,530,2332,544,2191,599,2153,672,2051,683,1929,776,1787,811,1680,820,1621,801])
	_cut("314856",[1677,949,3002,837,3002,1039,2792,1013,2523,1039,2411,1023,2149,1108,1994,1115,1907,1076,1672,1101])
	_cut("223845",[1602,1017,1768,1104,1927,1059,2021,1071,2187,1046,2401,988,2578,996,2423,1021,2220,1123,1968,1161,1856,1140,1748,1181,1648,1388])
	_cut("1b2e3c",[2950,1070,2803,1064,2603,1162,2357,1233,2217,1276,2012,1419,2293,1294,2608,1232,2780,1160,2950,1148])
	_cut(DEEP,[1950,1720,2215,1511,2311,1505,2537,1367,2812,1265,2950,1264,2950,1700])

	# The waterfall cuts down the inside face of a single block over the hollow.
	_cut("1b3140",[1680,1041,1726,1073,1750,1195,1883,1246,1927,1336,1983,1379,2043,1500,1700,1496,1680,1438])
	_cut("263f4b",[1678,1070,1715,1177,1724,1308,1764,1373,1752,1422,1767,1448,1680,1443])
	_cut("0e1e2c",[1760,1433,1931,1344,2101,1381,2241,1540,2470,1486,2263,1674,2075,1702,2043,1523])
	_cut("1c303c",[1796,1407,1916,1302,2143,1212,2333,1210,2187,1240,1994,1324,1942,1388,1902,1395,1843,1437])
	_cut("192f3f",[620,1225,928,1208,1084,1270,1121,1361,1017,1318,911,1337])
	_cut("142431",[538,1069,611,1085,704,1107,851,1102,960,1123,832,1137,718,1174,637,1156,561,1101])

func _feet(hull: PackedVector2Array) -> void:
	var signum := -1.0 if Geometry2D.is_polygon_clockwise(hull) else 1.0
	for i in hull.size():
		var a := hull[i-1]
		var b := hull[i]
		var normal := (b-a).normalized().orthogonal()*signum
		if normal.y > -0.68:
			if absf(normal.x)>0.999 and a.x>0 and a.x<2950:
				draw_line(a-normal*2,b-normal*2,Color("82aaa95f"),4,true)
			continue
		if a.y<1 or a.y == 1700: continue
		var m := a.lerp(b,0.5)
		var c := Color("aac9bd")
		if m.y < 919 and m.x > 1500:
			c = Color("dbc99b") if m.x > 2100 else Color("738e90")
			if a.y == b.y and a.x < 1700:
				# Only the cut stone under the roots catches reflected light.
				var lip := a.lerp(b,0.26)
				draw_line(a-normal*2,lip-normal*2,Color("a4b8ac"),5,true)
				a = lip
				c = Color("5c7478")
		if m.y > 1620 and m.x > 1095:
			a.x = 1680
			c = Color("f3d996")
		if m.y >= 950 and m.y < 1620 and m.x > 1682:
			draw_line(a-normal*10,b-normal*10,Color("4f757d"),18,true)
			draw_line(a-normal*4,b-normal*4,Color("8ebbb2"),7,true)
			continue
		# At a joined wall, start the highlight after the last buried vertex.
		if a.x == 0 and a.y == b.y:
			for other in solids:
				for v in other:
					if v.y == b.y and v.x > a.x and v.x < b.x:
						a.x = v.x
		draw_line(a-normal*7,b-normal*7,Color(c,0.2),10,true)
		draw_line(a-normal*2,b-normal*2,c,5,true)

func _walkway(x: float,y: float,w: float) -> void:
	var end := x+w
	_tone("162b38",[x,y,end,y,end-25,y+14,x+114,y+19,x+77,y+28,x,y+29])
	draw_line(Vector2(x,y+2),Vector2(end,y+2),Color("c4ddd1"),5,true)

func _hook(p: Vector2) -> void:
	var y := 0.0
	for hull in solids:
		for i in hull.size():
			var hit = Geometry2D.segment_intersects_segment(p,Vector2(p.x,0),hull[i-1],hull[i])
			if hit != null: y = maxf(y,hit.y)
	var a := Vector2(p.x,y-5)
	draw_line(a,p,Color("1c3241"),9,true)
	draw_line(a+Vector2(-2,0),p-Vector2(2,0),Color("435362"),2,true)
	_tone("1e3040",[a.x-17,a.y,a.x+17,a.y,a.x+9,a.y+17,a.x-9,a.y+17])
	draw_circle(p,29,Color("162b3b"),true,-1,true)
	draw_circle(p,21,Color("ffdb92"),false,8,true)
	draw_arc(p,21,PI,1.68*PI,20,Color("fff4c1"),8,true)

func _prize(p: Vector2) -> void:
	for i in range(6,0,-1):
		draw_circle(p,13+i*6,Color("ffcc5315"),true,-1,true)
	var x := p.x
	var y := p.y
	_tone("a85d2d",[x-15,y,x,y-24,x+15,y,x,y+24])
	_tone("ffbd46",[x-12,y,x,y-20,x+12,y,x,y+20])
	_tone("fffad4",[x-12,y,x,y-20,x+8,y,x,y+14])
	_tone("ffdc84",[x-12,y,x,y+14,x,y+20])

func _sills() -> void:
	for port in [[0,580,0,919],[1080,0,1420,0],[2950,556,2950,944],[706,1700,1094,1700]]:
		var a := Vector2(port[0],port[1])
		var b := Vector2(port[2],port[3])
		draw_line(a,b,Color("fffad586"),6)
		for v in [a,b]:
			draw_line(v,v.lerp((a+b)*0.5,0.18),Color("ffedb2"),10)
