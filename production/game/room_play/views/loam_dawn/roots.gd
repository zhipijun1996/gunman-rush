extends "ink.gd"
## Sinuous tap roots growing from the banks, forking around the brightest
## curtains of falling water. Older branches carry the first violet gills.
const DRIFT := Vector2(.022,.016)
var hollows: Array[Vector3] = []

func _draw() -> void:
	rng.seed = 625
	hollows.clear()
	_root([Vector2(221,876),Vector2(522,805),Vector2(308,918),Vector2(341,1018)],28.)
	_root([Vector2(479,779),Vector2(450,841),Vector2(564,786),Vector2(597,833)],9.)
	_root([Vector2(1142,848),Vector2(905,782),Vector2(1101,981),Vector2(979,1083)],28.)
	_root([Vector2(990,781),Vector2(826,838),Vector2(855,913),Vector2(812,1120)],16.)
	_root([Vector2(207,1140),Vector2(463,1077),Vector2(526,1217),Vector2(369,1298)],27.)
	_root([Vector2(1195,1065),Vector2(951,1123),Vector2(1152,1204),Vector2(1021,1318)],21.)
	_root([Vector2(213,1275),Vector2(652,1397),Vector2(326,1434),Vector2(571,1504)],39.)
	_root([Vector2(1190,1288),Vector2(1074,1554),Vector2(873,1342),Vector2(1127,1639)],37.)
	_root([Vector2(558,1533),Vector2(877,1573),Vector2(677,1706),Vector2(712,1783)],27.)
	_root([Vector2(1197,1614),Vector2(874,1757),Vector2(1139,1866),Vector2(1013,1961)],38.)
	_root([Vector2(606,1829),Vector2(900,1991),Vector2(587,1951),Vector2(741,2102)],21.)
	_root([Vector2(1219,1874),Vector2(947,1907),Vector2(1125,2050),Vector2(808,2177)],19.)
	marks.finish(self)
	for q in hollows:
		var iris := Color("ffdd7f") if q.y<1432 else Color("efb2eb")
		flare(Vector2(q.x,q.y),Vector2(7.,10.)*q.z,Color(iris,.23))

func _root(path: PackedVector2Array, w: float) -> void:
	var cool := smoothstep(841.,1914.,path[0].y)
	var dark := Color("2c6070").lerp(Color("4e4a73"),cool)
	var bark := Color("629294").lerp(Color("71689b"),cool)
	var sun := Color("f1c18e").lerp(Color("bb9cc4"),cool)
	var flip := path[0].x>790.
	var sign_x := 1. if flip else -1.
	var slope := -1. if flip else 1.
	var front := dark if flip else bark
	var back := bark if flip else dark
	ribbon(path,w,.78,front,back,39)
	var a := path[0]
	for i in range(1,40):
		var u := i/39.
		var q := path[0].bezier_interpolate(path[1],path[2],path[3],u)
		var n := (a-q).normalized().orthogonal()*sign_x*w
		var start := a+n*(1.01-u)
		var end := q+n*(.94-u)
		marks.face([start,end,q+n*(.51-u*.51),a+n*(.61-u*.61)],
				[Color(sun,.58),Color(sun,.57),Color(sun,.06),Color(sun,.1)])
		flick(start,end,1.1-u*.84,Color(sun,.58))
		for j in 4:
			var tail: float = r(-1.,1.)
			var at := a.lerp(q,r(.02,.94))+n*(1.-u)*tail
			var tip: Vector2 = at+(q-a)*r(.64,3.6)+n*r(-.23,.34)*(1.-u)
			flick(at,tip,(1.-u)*r(.36,1.98),Color(sun if j%2 else dark,r(.12,.53)),r(-.9,.9))
		if i in [8,14,22,30] and (i<30 or w>27.) and (w>10 or i==8):
			var fork := slope if i%3 else -slope
			var k := w*(1.12-u)
			var v := Vector2(fork*k*2,k*2.7)
			var tip := q+v+Vector2(fork*k*1.52,k*.83)
			var mid := q+v
			var arm := PackedVector2Array([q,q+Vector2(fork*k*3,-k),mid,tip])
			ribbon(arm,k*.34,.24,bark,dark)
			var st := arm.duplicate()
			for j in 4: st[j] += Vector2(0,-k*(3-j)*.061)
			ribbon(st,k*.055,.08,Color(sun,.61),Color(sun,.2))
			if i!=22:
				_trail(arm[0].bezier_interpolate(arm[1],mid,tip,.49),clampf(k*.095,.36,1.24),cool)
		a = q

func _trail(origin: Vector2, k: float, cool: float) -> void:
	var stem := Color("38616c").lerp(Color("3c395d"),cool)
	var underside := Color("508278").lerp(Color("755483"),cool)
	var front := Color("85af83").lerp(Color("8ca5bf"),cool)
	var petal := Color("ffba71").lerp(Color("e3aad8"),cool)
	var glow_color := Color("fff0a9").lerp(Color("ffe5f5"),cool)
	var a := origin
	var length := rng.randi_range(5,11)
	for i in length:
		var u := i/float(length)
		var q := origin+Vector2(sin(u*4.8+origin.x)*u*9.,8.*i)*k
		flick(a,q,k*1.1,stem)
		for sign_x in [-1.,1.]:
			var start := q+Vector2(0,sign_x*2.)
			var tip := q+Vector2(sign_x*r(4.,16.)*(1.-u*.34),r(6.,17.))*k
			var spine := start.lerp(tip,.46)+Vector2(sign_x*2.4,0)*k
			marks.face([start,spine+Vector2(2.2*k,1),tip,spine-Vector2(3.4*k,1)],
					[stem,underside,front,underside])
		a = q
	var rim := a+Vector2.DOWN*11*k
	var side := Vector2(4.*k,0)
	marks.mark([a,rim+side,rim+Vector2.DOWN*3*k,rim-side],petal)
	marks.mark([rim-side,rim+side,rim+Vector2.DOWN*3*k],glow_color)
	hollows.append(Vector3(rim.x,rim.y,k))
