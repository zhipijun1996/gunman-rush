extends "ink.gd"
## Curved mineral beds lining the old spring, with thin, pale deposits
## where water has been running down the darker face for years.
const DRIFT := Vector2(.054,.046)

func _draw() -> void:
	rng.seed = 13078
	# A distinct sweep in each chamber, consistently lit from the same slit.
	_ledge([Vector2(97,823),Vector2(312,782),Vector2(423,994),Vector2(415,1087)],142,1)
	_ledge([Vector2(223,886),Vector2(472,983),Vector2(289,1124),Vector2(536,1216)],120,1)
	_ledge([Vector2(1212,810),Vector2(992,724),Vector2(1028,947),Vector2(881,1118)],152,-1)
	_ledge([Vector2(1231,938),Vector2(972,1009),Vector2(1212,1228),Vector2(821,1284)],108,-1)
	_ledge([Vector2(194,1090),Vector2(527,1272),Vector2(347,1391),Vector2(811,1451)],173,1)
	_ledge([Vector2(1197,1261),Vector2(1057,1516),Vector2(817,1355),Vector2(725,1696)],120,-1)
	_ledge([Vector2(266,1475),Vector2(618,1535),Vector2(689,1601),Vector2(825,1878)],157,1)
	_ledge([Vector2(1239,1450),Vector2(851,1581),Vector2(1093,1665),Vector2(900,1879)],166,-1)
	_ledge([Vector2(1208,1715),Vector2(1082,1812),Vector2(1111,1968),Vector2(820,2030)],108,-1)
	_ledge([Vector2(506,1643),Vector2(928,1861),Vector2(582,1981),Vector2(843,2142)],99,1)
	_ledge([Vector2(1278,1903),Vector2(842,1967),Vector2(1117,2109),Vector2(799,2254)],238,-1)
	marks.finish(self)
	flare(Vector2(550,948),Vector2(421,385),Color("ffda921f"))
	flare(Vector2(735,1389),Vector2(522,278),Color("8cdeb340"))
	flare(Vector2(885,1777),Vector2(435,355),Color("9addec3d"))
	flare(Vector2(878,2066),Vector2(293,212),Color("fcdcba38"))

func _ledge(path: PackedVector2Array, w: float, side: int) -> void:
	var depth := smoothstep(822.,1910.,path[0].y)
	var shadow := Color("205567").lerp(Color("322f61"),depth)
	var shimmer := Color("c6cf87").lerp(Color("90b8cb"),depth)
	var wet := Color("488080").lerp(Color("827c9f"),depth)
	var old := path[0]
	var width := Vector2(-side*w,0)
	var last := old+width
	for j in 48:
		var u := (j+1)/48.
		var at := path[0].bezier_interpolate(path[1],path[2],path[3],u)
		var n := (at-old).normalized().orthogonal()*side
		var edge := at-n*w*(1.-u)
		var a := Color(shadow,.29*(1.-u))
		var b := Color(shadow,.38*(1.-u))
		var lit := Color(wet,.72-.63*u)
		marks.face([last,old,at,edge],[b,lit,lit,a])
		flick(old-n,at+n*r(.1,2.),r(1.,2.5),Color(shimmer,.25*(1.-u)))
		for k in 7:
			var grain: float = r(0.,.87)
			var q := at.lerp(edge,grain)
			var end: Vector2 = q+(at-old)*r(.9,5.)-n*r(1,12)
			var tone := wet if k%3 else shadow
			if grain<.18: tone = shimmer
			flick(q,end,r(.42,3.7),Color(tone,r(.05,.19)*(1.-u)),r(-1.8,.1))
			if k%5==2:
				var size: float = r(10.,112.)*(1.-u*.58)
				var tip := q+Vector2(r(-6.,4.),size)
				flick(q,tip,r(.44,3.2),Color(tone,r(.037,.18)))
		old = at
		last = edge
