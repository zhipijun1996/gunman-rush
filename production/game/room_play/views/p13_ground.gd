extends "p14_ink.gd"
## All walkable caps come from the live polygon, including the two door sills.
const BASALT := Color("172d3a")
var rocks := {}
var caps: Array[Rect2] = []

func read(s: OrdinaryRoomSession) -> void:
	for item: Dictionary in s.active_document.entities.values():
		if item.definition_id != "terrain.polygon": continue
		var points := PackedVector2Array()
		for p: Array in item.properties.points:
			points.append(FixedWorldProvider.point(p))
		rocks[item.id] = points
		if item.id in ["west_wall","east_wall","roof","basket"]: continue
		for j in points.size()-1:
			var a := points[j]
			var b := points[j+1]
			if b.x>a.x and b.y==a.y: caps.append(Rect2(a,Vector2(b.x-a.x,8)))

func _draw() -> void:
	for key in ["roof","west_wall","east_wall"]:
		draw_colored_polygon(rocks[key],BASALT)
	_walls()
	for key in rocks:
		if key in ["roof","west_wall","east_wall","basket"]: continue
		var shell: PackedVector2Array = rocks[key]
		draw_colored_polygon(shell,Color("294750"))
		for j in range(1,shell.size()-1):
			var a := shell[j]
			var b := shell[j+1]
			if b.x<a.x:
				var tint := Color("87614a") if b.y<900 else Color("406163")
				draw_line(a+Vector2.UP*4,b+Vector2.UP*4,tint,6,true)
	_strata()
	for cap in caps: _surface(cap)
	_basket()

func _surface(cap: Rect2) -> void:
	var width := cap.size.x
	var y := cap.position.y
	var depth := smoothstep(910,2040,y)
	var count := ceili(width/68.0)
	for i in count:
		var w := width/count
		var h := 33+10*cos(y+i*4.62)
		draw_set_transform(cap.position+Vector2(w*i,0))
		patch([0,4,w,4,w,26,w*.53,h,4,34],Color("6d5145").lerp(Color("393f51"),depth))
		patch([0,5,w*.7,5,w*.82,19,w*.35,30,5,23,2,34],Color("926750").lerp(Color("54616d"),depth))
		patch([0,6,w,6,w,18,w*.81,16,w*.46,23,0,15],Color("6b8a49").lerp(Color("3b6972"),depth))
	draw_set_transform(Vector2.ZERO)
	draw_rect(cap,Color("a3b954").lerp(Color("7da99b"),depth))
	draw_rect(Rect2(cap.position,Vector2(width,3)),HONEY.lerp(Color("dddfbe"),depth))
	for i in range(12,int(width)-14,31):
		var at := cap.position+Vector2(i,6)
		if cos(i*.35+y)<.02: continue
		draw_set_transform(at)
		patch([-4,0,4,0,7,9,4,20,1,26,2,12],Color("799e53").lerp(Color("48918c"),depth))
	draw_set_transform(Vector2.ZERO)

func _walls() -> void:
	patch([-20,539,129,513,207,394,161,486,120,529,62,538],Color("275055"))
	patch([1400,0,1500,150,1690,225,1400,225],Color("295055"))
	for x in [16,134,145,165,1420,1518,1550,1636,1686,1698]:
		draw_set_transform(Vector2(x,225 if x>1400 else 550))
		var h := 71+34*sin(x)
		patch([-13,-12,11,-11,-1,h*.48,-22,h,-9,h*.39],Color("346255"))
		patch([-24,-8,-10,-7,-13,h*.33,-40,h*.66,-22,h*.26],Color("578556"))
	draw_set_transform(Vector2.ZERO)
	for block: Vector3 in [Vector3(275,950,4),Vector3(650,1700,3),Vector3(1150,625,9)]:
		var side := -1 if block.x<900 else 1
		for i in int(block.z):
			var y := block.y+176*i
			var span := 131+64*cos(y*.085)
			draw_set_transform(Vector2(block.x,y),0,Vector2(side,1))
			patch([0,0,span*.65,-5,span,102,span*.76,177,0,176],Color("203949"))
			patch([0,0,span*.45,35,span*.48,107,64,142,0,176],Color("2c4b53"))
			patch([0,0,36,32,28,55,12,122,0,133],Color("375559"))
			patch([6,6,span*.62,15,span*.32,19],Color("6d7068"))
			draw_rect(Rect2(0,0,4,176),Color("648080"))
	draw_set_transform(Vector2.ZERO)

func _strata() -> void:
	# Fractures continue round the step corners rather than across the gap.
	var ochre := Color("4e4540")
	patch([0,784,369,778,269,856,245,942,152,912,0,927],ochre)
	patch([0,806,155,795,132,852,68,849,0,913],Color("695044"))
	patch([105,897,152,839,268,797,220,876],Color("5c4c42"))
	patch([183,893,314,810,393,813,273,869],Color("70584a"))
	patch([922,783,1013,739,1071,653,1102,584,1224,556,1286,607,1150,625,1117,806,1011,765],Color("365555"))
	patch([1207,456,1641,466,1577,549,1366,514,1169,567],ochre)
	patch([1216,459,1429,468,1356,512,1243,527],Color("695044"))
	patch([1480,502,1766,475,1766,580,1620,597],Color("395651"))
	patch([278,1510,792,1516,615,1583,476,1577,381,1647,278,1622],Color("375455"))
	patch([278,1550,462,1561,322,1623],Color("476360"))
	for pin: Vector2 in [Vector2(484,806),Vector2(870,796),Vector2(1080,840),Vector2(304,1164),
		Vector2(1086,1162),Vector2(509,1352),Vector2(1034,1368),Vector2(813,1548),
		Vector2(1057,1745),Vector2(788,1931)]:
		var tint := Color("719747").lerp(Color("72999b"),smoothstep(820,1820,pin.y))
		for i in 6:
			var length := 28+20*sin(i*1.25+pin.x)
			var bend := 8*cos(pin.x+i*.46)
			draw_set_transform(pin+Vector2(i*6-18,-9))
			patch([-4,-4,4,0,5+bend,length*.64,bend,length,bend-4,length*.73],tint.darkened(.08*(i%3)))
	draw_set_transform(Vector2.ZERO)

func _basket() -> void:
	var box: PackedVector2Array = rocks.basket
	draw_colored_polygon(box,Color("462f31"))
	draw_set_transform(box[0])
	patch([6,7,436,7,436,206,393,238,51,238,6,206],Color("8c563b"))
	patch([17,20,427,20,410,181,389,210,52,210,20,178],Color("cca054"))
	for i in 18:
		var x := 25+21*i
		var h := 123+18*cos(i*5.24)
		patch([x,15,x+18,20,x+23,h,x+5,h+19],Color("e5ad51") if i%2 else Color("f7c864"))
	for j in 5:
		for i in 11:
			var x := 13+i*38
			var y := 120+j*18
			patch([x,y+3,x+36,y,x+42,y+14,x,y+18],Color("a06740") if (i+j)%2 else Color("bc8145"))
			draw_line(Vector2(x,y+3),Vector2(x+35,y+1),Color("dca55c"),2,true)
	for x in [16,112,330,426]:
		var base := Vector2(x,29)
		var foot := Vector2(221+(x-221)*.86,219)
		draw_line(base,foot,Color("704436"),20,true)
		draw_line(base-Vector2(6,0),foot-Vector2(6,0),Color("a5673c"),4,true)
		for i in range(1,11):
			var knot := base.lerp(foot,i*.09)
			draw_line(knot-Vector2(8,3),knot+Vector2(7,3),Color("875635"),5,true)
	patch([8,203,433,203,393,235,51,235],Color("5c4040"))
	draw_rect(Rect2(0,0,442,31),Color("784132"))
	draw_rect(Rect2(0,5,442,12),Color("e69546"))
	draw_rect(Rect2(0,0,442,5),MILK)
	for x in [13,111,330,428]:
		bolt(Vector2(x,18),8,Color("643735"),HONEY)
	draw_set_transform(Vector2.ZERO)
