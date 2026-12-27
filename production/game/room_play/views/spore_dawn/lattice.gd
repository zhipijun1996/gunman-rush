extends "pigment.gd"
## Three old roots follow the rock around the field, around the hollow,
## and down the left side of the well. A soft violet on their backs
## echoes the branching gallery above the two ropes.
var shoots: Array[Vector3] = []

func _draw() -> void:
	rng.seed = 63468
	shoots.clear()
	_upper()
	_arch()
	_foot()
	flush()

func _upper() -> void:
	_branch(Vector2(412,120),Vector2(590,126),Vector2(470,224),Vector2(653,268),59,.58)
	_branch(Vector2(526,128),Vector2(545,147),Vector2(622,193),Vector2(656,118),21,7)
	_branch(Vector2(508,134),Vector2(576,137),Vector2(517,209),Vector2(600,215),14,1.2)
	_branch(Vector2(1146,110),Vector2(982,108),Vector2(1080,188),Vector2(966,205),49,1)
	_branch(Vector2(1056,125),Vector2(998,159),Vector2(939,142),Vector2(935,116),14,3)
	_branch(Vector2(1051,138),Vector2(1045,174),Vector2(1098,142),Vector2(1132,207),10,1)
	_rope(548,152,42)
	_rope(1078,156,25)

func _arch() -> void:
	_branch(Vector2(2067,533),Vector2(1854,214),Vector2(1712,192),Vector2(1377,130),91,26)
	_branch(Vector2(1814,188),Vector2(1643,149),Vector2(1576,256),Vector2(1468,249),27,1)
	_branch(Vector2(1580,106),Vector2(1513,175),Vector2(1356,226),Vector2(1270,109),29,14)
	_branch(Vector2(1992,399),Vector2(1879,273),Vector2(1852,337),Vector2(1767,295),32,1)
	_branch(Vector2(1320,125),Vector2(1260,142),Vector2(1251,224),Vector2(1199,211),12,1)
	_rope(1274,192,65)
	_rope(1335,175,39)
	_rope(1498,175,44)
	_rope(1849,309,50)
	_rope(1890,317,67)

func _foot() -> void:
	_branch(Vector2(-22,753),Vector2(161,617),Vector2(-19,483),Vector2(474,390),100,35)
	_branch(Vector2(133,448),Vector2(160,522),Vector2(183,536),Vector2(277,486),24,1.)
	_branch(Vector2(45,725),Vector2(161,621),Vector2(66,530),Vector2(165,554),27,1.)
	_branch(Vector2(151,415),Vector2(217,494),Vector2(325,528),Vector2(448,387),34,10)
	_branch(Vector2(397,398),Vector2(360,497),Vector2(456,473),Vector2(443,512),13,1.)
	_rope(167,487,63)
	_rope(383,460,34)
	_branch(Vector2(1150,313),Vector2(990,399),Vector2(1216,437),Vector2(1065,500),52,1.)
	_branch(Vector2(1102,309),Vector2(1039,410),Vector2(1003,318),Vector2(929,489),28,1.2)
	_branch(Vector2(1026,332),Vector2(964,336),Vector2(956,470),Vector2(786,463),16,1.)
	_branch(Vector2(872,370),Vector2(677,559),Vector2(700,350),Vector2(559,521),39,1.)
	_branch(Vector2(647,408),Vector2(666,485),Vector2(562,455),Vector2(490,421),26,9.)
	_rope(1096,393,55)
	_rope(973,407,48)
	_rope(662,439,55)
	_rope(538,439,72)
	_branch(Vector2(559,821),Vector2(756,860),Vector2(688,901),Vector2(734,977),45,3.)
	_branch(Vector2(654,778),Vector2(724,803),Vector2(696,921),Vector2(771,866),27,1.)
	_rope(695,871,59)

func _rope(x: int,y: int,drop: int) -> void:
	for j in 3:
		var u := x+j*9+int(r(-3,3))
		var h := drop*(.54+.46*sin(j*1.8+.54))
		if h<13: continue
		var head := Vector2(u,y-48)
		var tail := Vector2(u+h*.21,y+h)
		var thigh := Vector2(u+h*.33,y+h*.4)
		var calf := tail-Vector2(h*.23,h*.33)
		var ink := Color("34425a")
		curl(head,thigh,calf,tail,Vector2(2.3,1),ink,Color("55547a"),7)
		for i in range(8):
			var f := .29+i*.094
			var a := head.bezier_interpolate(thigh,calf,tail,f)
			var s := 1 if i%2 else -1
			var b := a+Vector2(s*r(6,12),r(7,14))
			var q := a.lerp(b,.45)+Vector2(-4,2)
			var d := a.lerp(b,.47)+Vector2(2,-3)
			batch.mark([a,q,b,d],Color("407579") if i%2 else Color("344762"))
			mark(a,b,1.25,Color("89ab9b"))
			if i==7 and j==1:
				var petal := Color("f7a98a") if y<280 else Color("a7d0bb")
				fleck(b,2.,3.2,petal)
				mark(b-Vector2(1.6,2),b+Vector2(-.8,2),1.5,Color("fff2c1"))
		shoots.append(Vector3(tail.x,tail.y,r(2,5)))

func _branch(a: Vector2, b: Vector2, c: Vector2, d: Vector2, start: float, tip: float) -> void:
	var tinted := a.y<344
	var bark := Color("635066").lerp(Color("2c415a"),.37 if tinted else .71)
	var shade := Color("39364e") if tinted else Color("2f3553")
	var edge := Color("e7ac93") if tinted else Color("88c8c0")
	var w := Vector2(start,tip)
	curl(a,b,c,d,w+Vector2(3,.4),shade,shade,22)
	curl(a,b,c,d,w,bark,bark.lightened(.07),22)
	for i in 12:
		var f := r(-.48,.48) as float
		var spine := a.bezier_derivative(b,c,d,.5).orthogonal().normalized()
		var end := (d-c).orthogonal().normalized()
		var start_n := (b-a).orthogonal().normalized()
		var width := w.lerp(Vector2(1,.4),.87)
		var hue := shade if i%3 else edge
		var tone := Color(hue,r(.14,.61))
		curl(a+start_n*f*start,b+spine*f*start,c+spine*f*start*.56,d+end*f*tip,
				width*r(.24,.83),tone,Color(hue,.13),17)
	for i in 25:
		var f := r(.1,.97) as float
		var at := a.bezier_interpolate(b,c,d,f)
		var tangent := a.bezier_derivative(b,c,d,f).normalized()
		var width := lerpf(start,tip,f)
		var offset := tangent.orthogonal()*r(-.42,.42)*width as Vector2
		streak(at+offset,at+offset+tangent*r(4,18),r(.6,1.6),Color(edge,r(.07,.39)))
	if tip<2.5:
		shoots.append(Vector3(d.x,d.y,r(1.8,3.6)))
