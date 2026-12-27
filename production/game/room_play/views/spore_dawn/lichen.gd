extends "pigment.gd"
## A darker, buried echo of the living fronds. The fossil fans catch
## barely enough colour to show their shape when passing close to the wall.
func _draw() -> void:
	rng.seed = 14537
	_seabed()
	_rhizomes()
	_border()
	flush()

func _seabed() -> void:
	var blue := Color("486d83")
	for spec: Vector4 in [Vector4(241,186,1.03,-.58),Vector4(181,221,.37,-1.27),
			Vector4(613,386,.44,.34),Vector4(1442,114,.68,.81),Vector4(1483,71,.28,.19),
			Vector4(1733,752,1.28,.68),Vector4(1650,761,.61,-.57),Vector4(1301,904,.79,-.98),
			Vector4(327,911,1.04,-.13),Vector4(417,929,.44,.49)]:
		var at := Vector2(spec.x,spec.y)
		var span := spec.z
		var sheen := blue.lerp(Color("8e7db1"),.45+.33*sin(spec.y*.12))
		for j in 27:
			var f := (j-13)/13.
			var tilt := spec.w+f*.94-PI*.5
			var width := (1.-.28*f*f)*span*rng.randf_range(74,93)
			var v := Vector2.from_angle(tilt)
			var knee := at+v.rotated(-.2)*width*.53
			var end := at+v*width
			var shade := Color(sheen,r(.05,.17))
			curl(at,knee,knee,end,Vector2(.94,span*5.4),Color(sheen,.035),shade,6)
			if j%2: continue
			for i in range(4,12):
				var u := i/12.
				var p := at.bezier_interpolate(knee,knee,end,u)
				var cut := v.orthogonal()*u*span*4.
				mark(p-cut,p+cut,span*1.9,Color(sheen,r(.08,.24)))
			fleck(end,span*1.6,span*1.6,Color(sheen,r(.07,.29)))
	light(Vector2(964,978),Vector2(113,86),Color("415fa438"))
	light(Vector2(687,832),Vector2(152,81),Color("50869628"))

func _rhizomes() -> void:
	for x in [622,678,781,881,926,1045,1125]:
		var root := Vector2(x,280)
		for i in 4:
			_thin(root+Vector2(r(-16,20),1),Vector2(r(-57,31),r(29,96) if x<947 else r(19,34)),Color("b98366"),.22)
	for end: Vector3 in [Vector3(1028,682,1),Vector3(1026,806,1),Vector3(1028,872,1),
			Vector3(81,685,-1),Vector3(674,894,-1),Vector3(664,819,-1),Vector3(1181,601,1)]:
		var a := Vector2(end.x,end.y)
		for i in 3:
			_thin(a+Vector2(0,r(-9,8)),Vector2(end.z*r(23,96),r(11,71)),Color("5fadae"),.18)
	for pos: Vector2 in [Vector2(920,953),Vector2(1294,564),Vector2(1548,566),Vector2(1648,554),
			Vector2(1068,683),Vector2(313,724),Vector2(120,716),Vector2(548,746),Vector2(736,796)]:
		for i in 3:
			_thin(pos+Vector2(r(-24,21),5),Vector2(r(-19,34),r(17,39)),Color("76b1b6"),.2)

func _thin(a: Vector2, v: Vector2, color: Color, strength: float) -> void:
	var b := a+v*.27+Vector2(r(-9,12),r(-5,9))
	var c := a+v*.74+Vector2(r(-14,16),r(-12,10))
	var d := a+v
	var pigment := Color(color,strength)
	curl(a,b,c,d,Vector2(4.1,.47),Color("12102a9e"),Color("18273b24"),10)
	curl(a,b,c,d,Vector2(1.7,.38),pigment,Color(color,.06),10)
	for i in range(1,5):
		var at := a.bezier_interpolate(b,c,d,i*.18)
		var end := at+v*.31+Vector2(r(-11,14),r(-6,15))
		streak(at,end,r(.35,1),Color(pigment,r(.03,strength)),r(-3,4))
		if chance(.32):
			var radius := rng.randf_range(.47,2.1)
			fleck(at,radius,radius*.68,Color(pigment,r(.08,.34)))

func _border() -> void:
	for bed: Vector3 in [Vector3(530,78,.53),Vector3(583,270,.86),Vector3(790,270,.59),Vector3(1115,270,.57)]:
		flush()
		draw_set_transform(Vector2(bed.x,bed.y),-.09,Vector2.ONE*bed.z)
		sprite("props/meadow",Rect2(885,60,342,444),Rect2(-41,5,62,82),Color("c9ddf0"))
		reset()
	for bed: Vector3 in [Vector3(93,706,1.02),Vector3(144,706,.48),Vector3(302,706,.42),
			Vector3(451,706,.8),Vector3(483,706,.34),Vector3(527,738,.39),Vector3(606,738,.53),
			Vector3(690,786,.61),Vector3(799,786,.34),Vector3(854,786,.26),Vector3(1014,928,.44),
			Vector3(970,928,.21),Vector3(1096,668,.28),Vector3(1159,668,.57),Vector3(1240,577,.59),
			Vector3(1298,458,.26),Vector3(1321,546,.54),Vector3(1372,546,.41),Vector3(1497,546,.28),
			Vector3(1634,546,.55),Vector3(1714,546,.3),Vector3(1838,546,.65),Vector3(1919,546,.91)]:
		_fern(Vector2(bed.x,bed.y+1),bed.z)
	flush()

func _fern(foot: Vector2, size: float) -> void:
	for i in 13:
		var f := i/6.-1.
		var reach := size*rng.randf_range(18,38)
		var end := foot+Vector2((f+.28*cos(foot.x))*reach,-reach*(.82-.64*f*f))
		var mid := foot.lerp(end,.52)-Vector2(1,reach*.36)
		var shadow := Color("182938")
		var mint := Color("449095").lerp(Color("7d939b"),.36+.35*sin(foot.x+i*1.7))
		curl(foot,mid,mid,end,Vector2(1.4,.38),shadow,mint,5)
		for j in range(1,6):
			var t := j*.15
			var side := 1 if j%2 else -1
			var at := foot.bezier_interpolate(mid,mid,end,t)
			var tangent := foot.bezier_derivative(mid,mid,end,t).normalized()
			var normal := tangent.orthogonal()
			var tip := at+(tangent+normal*side)*size*(10-j)
			var knee := at.lerp(tip,.52)
			var w := normal*size*3.21
			two(at,knee-w,tip,knee+w,shadow,mint.lerp(shadow,t*.36))
			mark(tip,at,.72*size,Color("85ced199"))
		if i%3==0:
			fleck(end,1.67*size,2.35*size,Color("c88ca4"))
			fleck(end-Vector2(0,.93),size,1.53*size,Color("f8d3ae"))
	for i in 17:
		var at := foot+Vector2(r(-18,17),r(1,4))*size
		var toe := at+Vector2(r(-14,4),r(7,27))*size
		streak(at,toe,r(.7,4.8),pick([Color("254255"),Color("476379"),Color("365473")]),-1.1)
