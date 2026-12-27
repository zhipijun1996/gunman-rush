extends "p15_bloom.gd"
## Read the same solid profiles as the geometry view. Mushroom gills stay
## inside the solid crown. The stems are part of the distant hollow.
var surfaces: Array[Rect2] = []
var turf: Array[Rect2] = []
var rocks: Array[PackedVector2Array] = []
var crowns: Array[PackedVector2Array] = []
var lights: Array[Vector2] = [Vector2(907,851)]

func read(s: OrdinaryRoomSession) -> void:
	for item: Dictionary in s.active_document.entities.values():
		if item.definition_id != "terrain.polygon": continue
		var points := PackedVector2Array()
		for p: Array in item.properties.points:
			points.append(FixedWorldProvider.point(p))
		if item.id in ["wide_cap","east_cap","west_cap","small_cap"]:
			crowns.append(points)
			lights.append(points[0].lerp(points[1],.5)+Vector2(0,38))
			if item.id=="wide_cap": turf.append(Rect2(points[0],Vector2(points[1].x-points[0].x,5)))
			continue
		rocks.append(points)
		if item.id in ["roof","west_wall","west_base","east_wall","west_shoulder","east_shoulder","east_edge"]: continue
		for i in points.size()-1:
			var a := points[i]
			var b := points[i+1]
			if a.y!=b.y or b.x<=a.x: continue
			var edge := Rect2(a,Vector2(b.x-a.x,6))
			surfaces.append(edge)
			if a.y==270: turf.append(edge)

func _draw() -> void:
	_stems()
	_grains()
	_roots()
	for rock in rocks:
		draw_colored_polygon(rock,SHALE)
	_earth()
	_ledge_detail()
	for cap in crowns: _umbrella(cap)
	for edge in surfaces: _surface(edge)

func _stems() -> void:
	halo(Vector2(1476,407),261,146,Color("61efd68c"))
	halo(Vector2(1664,357),105,196,Color("ffd79078"))
	halo(Vector2(256,638),193,107,Color("79dfcb70"))
	halo(Vector2(577,667),118,89,Color("59cfcd59"))
	halo(Vector2(978,926),133,97,Color("6dc6d46c"))
	vein(Vector2(1428,599),Vector2(1592,509),Vector2(1474,425),Vector2(1484,404),77,Color("528383"),.48)
	vein(Vector2(1426,584),Vector2(1554,497),Vector2(1458,423),Vector2(1470,398),20,Color("7fb09a"),.66)
	vein(Vector2(1667,628),Vector2(1815,547),Vector2(1785,503),Vector2(1813,481),52,Color("507282"),.36)
	vein(Vector2(382,742),Vector2(290,693),Vector2(247,672),Vector2(249,628),48,Color("527586"),.54)
	vein(Vector2(499,776),Vector2(562,736),Vector2(595,732),Vector2(578,679),49,Color("50797d"),.49)
	draw_polygon([Vector2(1607,221),Vector2(1681,236),Vector2(1803,553),Vector2(1626,565)],
		[Color("ffedb003"),Color("ffdc9807"),Color("ffeba432"),Color("fff6b84c")])

func _grains() -> void:
	# These two strands continue the cords at the bottom of the mill well.
	for x in [667,727]:
		draw_rect(Rect2(x-4,-60,8,137),Color("53616a"))
		draw_rect(Rect2(x-2,-60,4,137),Color("d5af74"))
	halo(Vector2(702,236),243,123,Color("ffe28391"))
	for j in 39:
		var x := 557+j*15
		var y := 246+5*cos(x*.04)+5*sin(x*.012)
		var tip := Vector2(x+13,y-3)
		draw_line(Vector2(x,270),tip,Color("8caa6b77"),2,true)
		draw_line(tip,tip+Vector2(7,-3),Color("f5d78e8a"),3,true)

func _roots() -> void:
	for root: Vector2 in [Vector2(529,127),Vector2(908,71),Vector2(1064,143),Vector2(1163,322),
		Vector2(955,389),Vector2(805,430),Vector2(628,421),Vector2(351,411),Vector2(133,470)]:
		var h := 89+49*sin(root.x*.71)
		var d := 61*cos(root.x*.046)
		var a := root+Vector2(-46+27*sin(root.x),h*.7)
		var b := root+Vector2(d,h*(.18+.16*cos(root.x*.4)))
		var end := root+Vector2(d*.73,h)
		vein(root,a,b,end,21,Color("3e4353"))
		vein(root+Vector2(-5,0),a-Vector2(5,0),b-Vector2(4,0),end,6,Color("998695"))
		var fork := root.bezier_interpolate(a,b,end,.55)
		vein(fork,fork+Vector2(9,25),fork+Vector2(-7,18),fork+Vector2(-32,48),6,Color("93859d"))
		draw_circle(end,2.2,Color("a9cfd7"),true,-1,true)

func _earth() -> void:
	# The upper-left survey arc and the bank meet at both ends.
	patch([-10,146,500,126,500,218,279,244,92,359,-10,469],SHALE)
	patch([5,392,85,262,199,230,418,202,282,248,145,289,77,335],Color("253444"))
	patch([27,196,208,160,476,167,360,189,196,180,80,212],Color("233748"))
	patch([1624,60,1775,124,1913,261,1935,344,1890,297,1836,224,1787,163],Color("21354a"))
	patch([0,452,152,302,281,230,500,201,500,270,1190,270,1190,329,1099,343,930,373,602,389,421,375,216,398,98,467,0,638],Color("463c45"))
	patch([72,436,164,306,345,241,486,224,552,302,722,326,613,342,390,313,250,351],Color("66514d"))
	patch([382,326,535,284,925,302,1186,290,1186,321,1038,343,923,355,774,334,565,375],Color("745848"))
	patch([501,275,619,293,746,291,825,323,928,289,1150,302,1190,292,1190,275],Color("95704b"))
	patch([240,420,382,388,521,407,762,413,895,387,1000,382,801,432,598,437,425,418],Color("333544"))
	patch([0,474,103,386,130,386,46,499,20,594,0,642],Color("324051"))
	patch([506,84,718,85,700,112,611,137,554,121],Color("40595f"))
	patch([904,6,1122,0,1412,108,1502,147,1240,117,1037,136,900,85],Color("31485c"))
	patch([1035,30,1439,93,1632,157,1460,136,1345,102,1171,118],Color("25364a"))
	patch([1716,238,1821,294,1932,399,1950,494,1915,459,1879,377,1814,341],Color("35435e"))

func _ledge_detail() -> void:
	patch([2,718,571,751,674,792,674,825,0,825],Color("21354b"))
	patch([66,736,321,722,474,794,264,770,220,785],Color("35465b"))
	patch([686,798,852,801,794,825,748,832],Color("3d5168"))
	patch([882,951,1025,943,1025,1002,968,983,933,984],Color("384a63"))
	patch([1026,673,1185,680,1185,596,1251,591,1283,486,1309,501,1309,565,1562,558,1452,616,1289,662,1149,765,1026,794],Color("2b4058"))
	patch([1074,690,1193,680,1378,583,1492,560,1440,596,1266,654,1141,751],Color("3b5166"))
	patch([1280,736,1453,629,1628,567,1922,560,1949,663,1725,609,1554,652,1434,735],Color("273c52"))
	patch([1464,650,1653,560,1793,575,1618,593],Color("334a63"))
	patch([1592,716,1727,656,1902,684,1950,708,1950,823,1756,762],Color("21354b"))
	for anchor: Vector2 in [Vector2(550,141),Vector2(972,148),Vector2(1134,149),Vector2(1190,148),
		Vector2(341,432),Vector2(470,436),Vector2(713,435),Vector2(887,413),Vector2(1140,341)]:
		for i in 7:
			var h := 22+13*sin(i*1.48+anchor.x)
			var d := 9*cos(i*.55+anchor.y)
			draw_set_transform(anchor+Vector2(i*5-11,-9))
			patch([-3,-7,5,-4,5+d,h*.38,d,h,d-3,h*.51],Color("519078").darkened(.08*(i%3)))
	draw_set_transform(Vector2.ZERO)
	for i in 7:
		var pos := Vector2(1025,709+29*i)
		var w := 9+7*cos(i*3.5)
		draw_set_transform(pos,-.16,Vector2(1,.45))
		draw_circle(Vector2.ZERO,w,Color("70b1af"),true,-1,true)
		draw_circle(Vector2(-2,-3),w*.65,Color("a8e3c8"))
	draw_set_transform(Vector2.ZERO)

func _surface(edge: Rect2) -> void:
	var y := edge.position.y
	var width := edge.size.x
	var grass := y==270
	var tint := Color("91bd56") if grass else Color("4e8281")
	var bright := HONEY if grass else (Color("bdf7dc") if y==928 else Color("98d4c4"))
	var count := ceili(width/51.0)
	for i in count:
		var w := width/count
		var h := 22+9*sin(y+i*2.78)
		draw_set_transform(edge.position+Vector2(i*w,0))
		patch([0,2,w,2,w,15,w*.64,h,9,h-6],Color("97634d") if grass else Color("3c596a"))
		patch([0,1,w,1,w*.83,10,w*.34,16,1,11],tint.darkened(.18))
	draw_set_transform(Vector2.ZERO)
	draw_rect(edge,tint)
	draw_rect(Rect2(edge.position,Vector2(width,3)),bright)

func _umbrella(cap: PackedVector2Array) -> void:
	var floor_a := cap[0]
	var floor_b := cap[1]
	var wide := floor_a.y==345
	draw_colored_polygon(cap,Color("4f9893") if wide else Color("577f94"))
	var left := cap[-1]
	var right := cap[2]
	var center := left.lerp(right,.5)
	var height := 28.0 if wide else 17.0
	var count := 19 if wide else 11
	lamellae(center,(right.x-left.x)*.47,height,count,1 if wide else .85)
	var span := floor_b.x-floor_a.x
	for i in count:
		var pin := floor_a+Vector2((.5+i)*span/count,8)
		var h := 6+4*cos(i*2.62)
		draw_set_transform(pin+Vector2(0,h),.05,Vector2(1.6,1))
		draw_circle(Vector2.ZERO,h*.45,Color("a0ceb3"),true,-1,true)
		draw_circle(Vector2(-1,-1),h*.21,Color("b5e4c6"),true,-1,true)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(floor_a,Vector2(span,8)),Color("99ba62") if wide else Color("76bfae"))
	draw_rect(Rect2(floor_a,Vector2(span,3)),HONEY if wide else Color("cdfcdb"))
