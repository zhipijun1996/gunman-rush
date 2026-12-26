extends "res://rooms/plains/p06/visual/paint.gd"
## The ribs are the inner face of a much bigger wheelhouse. Each side
## splits at the spring and fans out around an open, unglazed light.
const SLATE := "476379"
const MOSS := "698788"
const PALE := "96af9e"
const LINEN := "d4bd92"
const HONEY := "ffda93"

func _draw() -> void:
	rng.seed = 72179
	texture_repeat = TEXTURE_REPEAT_ENABLED
	_west()
	_east()
	_belfry()
	_crown()

func _west() -> void:
	# Shaded outside wall. The rim of this window dies into floor shadow
	# on the far side of the machine, not at either of the brass pans.
	var foot := Vector2(194,2840)
	var start := Vector2(70,2140)
	var crown := Vector2(472,1458)
	var arch := [start,Vector2(70,1739),Vector2(137,1560),crown]
	var turn := [foot,Vector2(72,2691),Vector2(70,2445),start]
	var body := _sample(turn)
	body.append_array(_sample(arch).slice(1))
	body.append_array([Vector2(307,1374),Vector2(-205,1242),Vector2(-205,2982)])
	_body(body,Color("455873"),Color("60898b"))
	_rib(turn,31,13)
	_rib(arch,40,17)
	var rise := [Vector2(-42,2232),Vector2(111,1736),Vector2(254,1542),Vector2(535,1442)]
	_rib(rise,10,9)
	_scallop(Vector2(60,2037),1.,1.)
	_husk(Vector2(81,2321),.71)
	_spar([Vector2(-4,2165),Vector2(121,2599),Vector2(318,2778),Vector2(512,2812)],21)
	_spar([Vector2(70,2546),Vector2(92,2625),Vector2(162,2660),Vector2(310,2691)],8)

func _east() -> void:
	var crest := Vector2(472,1458)
	var spring := Vector2(996,1943)
	var arch := [crest,Vector2(881,1546),Vector2(954,1655),spring]
	var turn := [spring,Vector2(1039,2227),Vector2(1080,2418),Vector2(1328,2652)]
	var body := _sample(arch)
	body.append_array(_sample(turn).slice(1))
	body.append_array([Vector2(1570,2714),Vector2(1570,2442),Vector2(1225,2115),Vector2(1076,1891),
		Vector2(1158,1708),Vector2(1432,1506),Vector2(1432,1050),Vector2(845,1192)])
	_body(body,Color("4d647c"),Color("699394"))
	_rib(arch,43,15)
	_rib(turn,32,14)
	_spar([Vector2(1067,2091),Vector2(1036,1834),Vector2(1233,1671),Vector2(1593,1586)],25)
	_scallop(Vector2(1003,1957),-1.,1.1)
	_husk(Vector2(1054,1851),.82)
	# Ribs flare apart below the floor. Their return exposes the valley.
	var left := [Vector2(637,3167),Vector2(642,2695),Vector2(544,2548),Vector2(-94,2319)]
	var right := [Vector2(1321,2383),Vector2(1142,2474),Vector2(1084,2707),Vector2(1177,3160)]
	_spar(left,42)
	_spar(right,53)
	_spar([Vector2(699,3187),Vector2(700,2765),Vector2(637,2642),Vector2(441,2365)],16)
	_spar([Vector2(1313,2366),Vector2(995,2658),Vector2(1044,2908),Vector2(1207,3133)],13)

func _belfry() -> void:
	var left := [Vector2(523,898),Vector2(397,908),Vector2(246,1172),Vector2(91,1396)]
	var right := [Vector2(829,908),Vector2(1024,982),Vector2(828,1301),Vector2(1067,1515)]
	var brace := [Vector2(-56,658),Vector2(48,1121),Vector2(325,1288),Vector2(638,1499)]
	_spar(left,68)
	_spar(right,58)
	_spar(brace,45)
	_spar([Vector2(-62,682),Vector2(100,1105),Vector2(369,1278),Vector2(692,1480)],12)
	_spar([Vector2(1286,738),Vector2(1128,1252),Vector2(783,1286),Vector2(435,1467)],42)
	_spar([Vector2(1286,695),Vector2(1138,1182),Vector2(767,1270),Vector2(369,1448)],11)
	_husk(Vector2(475,1434),1.)
	_husk(Vector2(305,1144),1.12)

func _sample(curve: Array) -> PackedVector2Array:
	var path := PackedVector2Array()
	for j in 41: path.append(_pt(curve,j/40.))
	return path

func _pt(curve: Array,t: float) -> Vector2:
	return curve[0].bezier_interpolate(curve[1],curve[2],curve[3],t)

func _normal(curve: Array,t: float) -> Vector2:
	return (_pt(curve,t+.001)-_pt(curve,t-.001)).normalized().orthogonal()

func _body(poly: PackedVector2Array,top: Color,bottom: Color) -> void:
	var values := PackedColorArray()
	var uv := PackedVector2Array()
	for q in poly:
		values.append(Color(top.lerp(bottom,smoothstep(1440,2565,q.y)),.83))
		uv.append(q/575.)
	draw_polygon(poly,values)
	draw_colored_polygon(poly,Color("faf5dc29"),uv,ART.basalt)

func _rib(curve: Array,w: float,count: int) -> void:
	var path := _sample(curve)
	var delta := Vector2(12,15)
	var shade := Color("40546a")
	for i in count:
		var a := i/float(count)
		var b := (i+1)/float(count)
		var at := _pt(curve,a)
		var next := _pt(curve,b)
		var u := _normal(curve,a)
		var v := _normal(curve,b)
		var h: float = w*r(.88,.95)
		var cut := at+u*h
		var end := next+v*h
		var light := .56+u.x*.27
		var face: Color = mix(SLATE,PALE,light+r(-.18,.12))
		var warm: Color = mix(PALE,LINEN,light*.82)
		draw_polygon([at,cut,end,next],[face,warm,warm,face])
		line([at,cut,end],SLATE,2.2)
		l(at+u*4,next+v*4,"81a294",3.5)
		beam(cut-u*2,end-v*2,2.7,mix(MOSS,HONEY,light))
		beam(cut,cut-u*h*.63,1.56,"ffdda487")
		for k in 8:
			var t: float = r(.07,.95)
			var q: Vector2 = at.lerp(next,t)+u*r(2,h)
			slash(q,q-u*r(3,17),r(.6,2.8),pick(["3c60745e","dcbd8629","ffdbad45"]))
		var xo := -u*13+delta*.41
		var yo := -v*13+delta*.41
		draw_polygon([at,next,next+yo,at+xo],[shade,shade,face,face])
		l(at,at+xo,SLATE,2.3)
		l(at+xo,next+yo,"f8c784",1.6)
	line(path,SLATE,5)
	line(path,"dba974",1.75)

func _spar(curve: Array,w: float) -> void:
	var path := _sample(curve)
	var shade := PackedVector2Array()
	var t := 0.
	for at in path:
		shade.append(at+_normal(curve,t)*w*.47)
		t += 1./40.
	line(path,"485a70",w)
	line(path,"728788",w*.84)
	line(path,"82938b",w*.51)
	line(shade,"41546b",maxf(1.8,w*.19))
	line(shade,"dbc192",maxf(1.,w*.04))
	for j in range(1,12):
		t = j/12.
		var q := _pt(curve,t)
		var n := _normal(curve,t)
		var along := -n.orthogonal()
		l(q+n*.48*w,q-n*.5*w,"506580",2)
		beam(q+n*.32*w+along*2,q-n*.47*w+along*4,2,"feb5827d")
		if w<16: continue
		for stroke in 5:
			var toe: Vector2 = q+along*r(5,38)+n*w*r(-.4,.4)
			slash(toe,toe+along*r(4,18),r(.35,1.9),pick(["35547452","ffe8ae49","d6a86648"]))
		if j%4==2:
			l(q+n*.51*w,q-n*.5*w,"4c576a",14)
			l(q+n*.46*w,q-n*.48*w,"947c73",8)
			l(q+n*.46*w-along*4,q-n*.48*w-along*4,"ffd493",1.3)
			for s in [-1,1]:
				var rivet: Vector2 = q+n*w*.3*s
				dot(rivet,3.2,"465c71")
				dot(rivet-Vector2.ONE,1.75,"e9bd7f")

func _scallop(at: Vector2,side: float,k: float) -> void:
	draw_set_transform(at,0,Vector2(side*k,k))
	for j in 4:
		var foot := Vector2(j*4,-3)
		var tip := Vector2(104-j*20,-126-j*43)
		var arc := [foot,Vector2(13,0),tip+Vector2(-23,131),tip]
		var path := _sample(arc)
		line(path,"44586b",7)
		line(path,"ceaa78",3)
		beam(tip,path[24],4,"f0ce8d")
		beam(tip,path[31],2,"6f7e81")
		var curve := [tip,tip+Vector2(-15,79),foot+Vector2(25,-13),foot]
		line(_sample(curve),"716e6b",3)
	reset()

func _husk(at: Vector2,k: float) -> void:
	place(at.x,at.y,.13,k)
	for i in 2:
		var s := 1 if i==0 else -1
		var rim := PackedVector2Array()
		for j in 22:
			var t := j/21.
			rim.append(Vector2(0,-87).bezier_interpolate(Vector2(12*s,-37),Vector2(56*s,-13),Vector2.ZERO+Vector2(0,59),t))
		p(rim,"3f576d")
		line(rim,"cfa470",4.5)
		for j in range(4,18,3):
			beam(rim[j]*.76,Vector2(0,-39+j*5),4.3,"849084")
	p([Vector2(0,-110),Vector2(10,-14),Vector2(0,90),Vector2(-9,-13)],"526576")
	p([Vector2(0,-110),Vector2(6,-14),Vector2(0,90)],"dcaa72")
	dot(Vector2.ZERO,13,"415970")
	dot(Vector2.ZERO,10,"b28a69")
	dot(Vector2.ZERO,6,"7e7d76")
	dot(Vector2(-3,-3),3,"fdd599")
	reset()

func _crown() -> void:
	var centre := Vector2(688,513)
	# A timber axle seen through the mortise at a slight angle. Fan ribs
	# barely touch the inner ring. The window keeps a clear throat overhead.
	_spar([Vector2(-170,186),Vector2(151,180),Vector2(205,348),Vector2(314,706)],65.)
	_spar([Vector2(-61,287),Vector2(18,486),Vector2(168,676),Vector2(336,741)],27.)
	_spar([Vector2(-149,1025),Vector2(170,877),Vector2(168,686),Vector2(308,671)],15.)
	_spar([Vector2(115,114),Vector2(216,138),Vector2(327,382),Vector2(267,496)],13.)
	_spar([Vector2(1228,1034),Vector2(1170,688),Vector2(931,838),Vector2(809,898)],38.)
	for j in 48:
		var lo := TAU*j/48.
		var hi := TAU*(j+1)/48.
		var u := Vector2.from_angle(lo)
		var v := Vector2.from_angle(hi)
		var at := centre+u*403
		var next := centre+v*403
		var a := at+u*36
		var b := next+v*36
		var near := at+Vector2(-8,11)
		var far := next+Vector2(-8,11)
		var lit := clampf(.49+u.y*.52-u.x*.24,0.,1.)
		var surface: Color = mix("496074","b1ab87",lit+r(-.19,.18))
		var edge: Color = mix("758789","e2b880",lit)
		var deep: Color = mix("3e536c","77757c",lit)
		draw_polygon([at,next,b,a],[surface,edge,edge,surface])
		draw_polygon([at,next,far,near],[deep,deep,surface,surface])
		l(at,near,SLATE,1.8)
		l(at,a,"4e5e72",2.7)
		l(a,b,"b58a67",2.3)
		l(at,next,SLATE,3.1)
		l(at+u*5,next+v*5,"c09570",1.7)
		l(at+u*29,next+v*29,"4b5d6f",4.)
		l(near,far,mix(MOSS,HONEY,lit),2.)
		var m := at.lerp(next,.51)
		var n := (u+v).normalized()
		beam(m+n*21,m+n*8,6.2,"5b6073")
		beam(m+n*21,m+n*15,3.8,LINEN)
		for i in 12:
			var q: Vector2 = at.lerp(next,r(.01,.89))+u*r(2,34)
			beam(q,q+(next-at)*r(.04,.28),r(.56,2.9),pick(["62748478","5c546063","d1a46b82","eed59d67"]))
		if j%4 == 2:
			place(m.x,m.y,lo+PI*.5)
			p([Vector2(-25,7),Vector2(-16,-39),Vector2(-9,-49),Vector2(9,-49),
				Vector2(16,-39),Vector2(25,7),Vector2(0,21)],"47576d")
			line([Vector2(-19,5),Vector2(0,15),Vector2(19,5)],"daad74",3.4)
			line([Vector2(-19,-4),Vector2(0,6),Vector2(19,-4)],"987457",1.9)
			dot(Vector2(0,-24),12,"947862")
			dot(Vector2(0,-24),8,"5e6370")
			dot(Vector2(0,-24),5.5,"f2c582")
			reset()
	_husk(Vector2(240,635),1.1)
