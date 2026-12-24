extends "tower_paint.gd"

## The rear masonry fades through the crossing. Only the bell and the
## archivolts around the lamp come forward into the sun.
var axis: Vector2

func _draw() -> void:
	rng.seed = 378
	axis = Vector2(lamp.x-31,rects[8].end.y+75)
	_facade()
	_bell()
	_portal()

func _arch(x: float, y: float, w: float, bottom: float, a: Color, b: Color) -> void:
	var h := minf(w*1.31,bottom-y)
	var v := PackedVector2Array([Vector2(x-w,bottom)])
	var colors := PackedColorArray([a])
	for i in range(-18,19):
		var u := i*PI/36
		v.append(Vector2(x+w*sin(u),y+h*(1-cos(u)+.19*absf(sin(2*u)))))
		colors.append(a.lerp(b,.5+.5*sin(u)))
	v.append(Vector2(x+w,bottom))
	colors.append(b)
	tint(v,colors)

func _facade() -> void:
	var end := rects[6].position.y
	plate(1382,431,802,end-431,Color("95a3ad"),Color("574964"),true)
	for i in 5:
		var x := 1366+i*171
		plate(x,744,84,996,Color("e6c6ab"),Color("8592a0"),true)
		plate(x+9,744,24,996,Color("e7c8b7"),Color("a9939e"),true)
		for j in 19:
			var y := 850+j*48
			box(x+2,y,81,1,Color("544f6c5b"))
			box(x+6,y+1,51,1,Color("ffdbb779"))
			if j%3==2:
				box(x+9,y-48,19,47,Color("ffdfae36"))
		_arch(x+112,949,44,1739,Color("606880"),Color("8d8b9b"))
		_arch(x+112,966,38,1739,Color("9794a0"),Color("7c8191"))
		for j in 2:
			_arch(x+94+j*35,1042,13,1739,Color("657188"),Color("68798d"))
			_arch(x+94+j*35,1053,9,1739,Color("f8d8ae"),Color("bbb0ad"))
	# Corbelled ledges carry the two rows of narrow lancets.
	plate(1318,589,78,248,Color("ae9297"),Color("726f8a"),true)
	_buttress(Vector2(1131,847),Vector2(1239,1160),220)
	_buttress(Vector2(1238,1615),Vector2(1302,1740),206)
	plate(1302,1665,143,75,Color("b9a6a1"),Color("756e85"),true)
	for i in 4:
		var x := 1305+32*i
		plate(x,1650,32,90,Color("beafa7"),Color("736b81"),true)
		_arch(x+17,1660,10,1740,Color("88839a"),Color("70697f"))
	# Exposed little spires frame a window behind the hanging block.
	for i in 3:
		var x := 1131+65*i
		var y := 662-87*i
		var b := 857+91*i
		plate(x,y,84,b-y,Color("efd3b3"),Color("8792a0"),true)
		var peak := Vector2(x+36,y-135)
		tint([Vector2(x-12,y),peak,Vector2(x+98,y),Vector2(x+37,y+3)],[Color("dfc4a9"),Color("7c8193"),Color("616683"),Color("9d9ca8")])
		stroke(peak-Vector2(0,27),peak,Color("9c8384"),2)
		for k in 3: _arch(x+14+k*24,y+18,8,b,Color("a297a1"),Color("7b8094"))
		plate(x-6,y,91,12,Color("ffe3bb"),Color("ab8689"))
	for i in 2:
		var x := 1238+66*i
		var y := 1110-240*i
		plate(x,y,76,1637-y,Color("f7d2ac"),Color("8f8d9b"),true)
		for k in 2:
			_arch(x+19+k*28,y+41,11,1618,Color("80859b"),Color("958698"))
			_arch(x+20+k*28,y+60,7,1618,Color("caafa8"),Color("a3979c"))
		for j in [y,1278,1605]:
			plate(x-9,j,94,20,Color("efd0ae"),Color("827787"))
			box(x-5,j,89,2,Color("fbdebc"))
	flecks(Rect2(1260,874,498,803),574,Vector2(21,-7))
	plate(1381,875,744,153,Color("4f4b707b"),Color("32385900"))
	wash(Vector2(1230,1280),468,703,Color("ffdea56e"))
	_arch(axis.x,852,335,1740,Color("56415c"),Color("766077"))
	_arch(axis.x,876,319,1740,Color("d5947d"),Color("634d68"))
	_arch(axis.x,896,306,1740,Color("485579"),Color("373958"))
	wash(Vector2(rects[7].position.x-30,947),112,168,Color("ffdca09e"))
	for i in 13:
		var x := axis.x-266+44*i
		_arch(x,980+absf(i-6)*48,17,1740,Color("9e94a0"),Color("807e95"))

# Each row is a section of the turned casting. Highlights bend inward as
# the shoulder rounds over and the flared skirt reflects the fields.
func _section(u: float, row: Vector3) -> Vector2:
	return axis+Vector2(u*row.x,row.y+row.z*u*u)

func _casting(a: Vector3,b: Vector3,palette: Array, gain: float) -> void:
	for i in range(72):
		var f := i/72.0
		var t := (i+1)/72.0
		var p := f*(palette.size()-1)
		var q := t*(palette.size()-1)
		var c := Color(palette[int(p)]).lerp(Color(palette[ceili(p)]),fposmod(p,1.))
		var d := Color(palette[int(q)]).lerp(Color(palette[ceili(q)]),fposmod(q,1.))
		var e := Color(c.r*gain,c.g*gain,c.b*gain)
		var g := Color(d.r*gain,d.g*gain,d.b*gain)
		tint([_section(f*2-1,a),_section(t*2-1,a),_section(t*2-1,b),_section(f*2-1,b)],[c,d,g,e])

func _molding(row: Vector3,w: float) -> void:
	var points := PackedVector2Array()
	for j in range(-36,37): points.append(_section(j/36.0,row))
	draw_polyline(points,Color("672f3fbd"),w+3,true)
	draw_polyline(points,Color("bc7150"),w,true)
	draw_polyline(Transform2D(0,Vector2(0,-w*.31))*points,Color("ffc279"),maxf(1,w*.34),true)
	draw_polyline(Transform2D(0,Vector2(0,-w*.43))*points.slice(0,22),Color("fff3b4"),maxf(1,w*.17),true)

func _bell() -> void:
	var loop := axis+Vector2(0,21)
	arc(loop,84,Color("693946"),37)
	arc(loop,84,Color("c37350"),31)
	arc(loop,91,Color("ffce84"),8,2.8,5.1)
	arc(loop,97,GLINT,2,2.8,4.7)
	arc(loop,73,Color("93574e"),4,2.8,5.95)
	for i in 28:
		var a := 2.9+i*.11
		var d := Vector2.from_angle(a)
		stroke(loop+d*73,loop+d*94,Color("85545950"))
		arc(loop+d*84,2,Color("f8c189"),1)
	plate(axis.x-26,875,52,19,Color("d7986a"),Color("6c4150"),true)
	plate(axis.x-32,890,64,6,Color("ffc479"),Color("96504e"))
	var cast := ["884253","e78d55","ffd891","f3a15a","da754b","ba5c4d","854453","693c53","994953"]
	var enamel := ["554657","849799","5f8890","486478","3b566b","3f465f","4e4058","403951","72505b"]
	var crest := Vector3(69,0,4)
	var neck := Vector3(202,57,18)
	var band := Vector3(232,108,32)
	var waist := Vector3(256,218,38)
	var skirt := Vector3(286,281,38)
	var hem := Vector3(352,371,23)
	var rim := Vector3(369,412,9)
	_casting(crest,Vector3(137,13,9),cast,1.19)
	_casting(Vector3(137,13,9),neck,cast,1.29)
	_casting(neck,band,cast,.96)
	_casting(band,waist,enamel,.74)
	_casting(waist,skirt,cast,1.21)
	_casting(skirt,hem,cast,.84)
	_casting(hem,rim,cast,1.13)
	_casting(rim,Vector3(367,449,-18),["6e3842","974f4b","82404b","63354b","452a47"],.68)
	for i in 22:
		var u := rng.randf_range(-.95,.8)
		var q := u+rng.randf_range(.01,.15)
		face([_section(u,neck),_section(q,neck),_section(q*.96,band),_section(u*.96,band)],Color("ffdc921b"))
	# Amber furrows — repeated, gently arcing banks of lighter seed heads.
	for i in 6:
		var reflected := PackedVector2Array()
		for j in range(-34,35):
			var t := (i+.7+sin(j*.21+i*.4)*.53)/7
			reflected.append(_section(j/34.0,skirt.lerp(hem,t)))
		draw_polyline(reflected,Color("a3465150"),6,true)
		draw_polyline(Transform2D(0,Vector2(0,-4))*reflected,Color("ffb37831"),3,true)
	for i in 1460:
		var t := rng.randf_range(.1,.96)
		var u := rng.randf_range(-.975,.94)
		var p := _section(u,skirt.lerp(hem,t))
		var v := Vector2(rng.randf_range(2,16),rng.randf_range(-6,-.8)+u*3)
		var c := Color("ffcd8562") if i%2 else Color("ed787262")
		face([p,p+v,p+Vector2(4,1.7)],c)
	# Reflected blades of light on the rounded shoulder.
	for u in [-.73,-.69,-.59,-.56,-.34,.31]:
		var col := Color("ffedb483") if u<-.54 else Color("ffcd9129")
		face([_section(u,crest),_section(u+.024,crest),_section(u+.15,neck),_section(u+.02,band),_section(u-.05,band),_section(u+.021,neck)],col)
		face([_section(u+.076,waist),_section(u+.15,waist),_section(u,hem),_section(u-.032,rim)],col)
	for i in range(1,14):
		var a := PI*(i-7)/15
		var p := _section(sin(a),band.lerp(waist,.5))
		var w := cos(a)*17
		chip(p.x,p.y+4,w+4,43,Color("342839"))
		chip(p.x,p.y,w+2,41,Color("d88b55"))
		chip(p.x,p.y,w,36,Color("6b3e45"))
		chip(p.x,p.y,w*.75,32,Color("ea9853"))
		face([p-Vector2(w*.75,0),p-Vector2(0,32),p+Vector2(0,31)],GLINT)
		draw_circle(p,3.5,Color("fff3b9"))
	flecks(Rect2(axis+Vector2(-169,54),Vector2(326,54)),154,Vector2(19,-3))
	flecks(Rect2(axis+Vector2(-205,244),Vector2(421,33)),135,Vector2(14,-3))
	_molding(crest,9)
	_molding(Vector3(128,12,8),4)
	_molding(band,13)
	_molding(band.lerp(waist,.11),3)
	_molding(band.lerp(waist,.89),3)
	_molding(waist,13)
	_molding(skirt,5)
	_molding(hem,8)
	_molding(rim,16)
	wash(axis+Vector2(-134,67),204,178,Color("ffd674c2"))
	wash(axis+Vector2(-188,351),235,130,Color("ffa55d98"))


func _buttress(p: Vector2, foot: Vector2, width: float) -> void:
	var lip := p+Vector2(width,0)
	var heel := Vector2(lip.x,foot.y)
	tint([p,lip,heel,foot],[Color("eac8b4"),Color("8e8392"),Color("837f91"),Color("a89295")])
	for i in 4:
		var a := p+Vector2(25*i,0)
		var b := foot+Vector2(24*i,0)
		stroke(a,b,Color("816f7e"),6)
		stroke(a+Vector2(3,0),b+Vector2(3,0),Color("f1cca9"),2)
	for j in 6:
		var a := p.lerp(foot,j/6.0)
		box(a.x,a.y,lip.x-a.x,2,Color("714e654f"))
		box(a.x,a.y+2,lip.x-a.x,1,Color("ffdfae85"))
	plate(p.x-5,p.y,width+5,12,Color("f6d6af"),Color("7e7283"))
	box(p.x-6,p.y,width+6,2,Color("ffe4b8"))

func _portal() -> void:
	var x := lamp.x
	var y := rects[6].position.y
	for ring in [[280,405,"403750","2e3650"],[261,389,"d6906e","5c465d"],[250,375,"fdd090","b56950"],[241,361,"795361","4b3a58"],[230,343,"5b7382","393952"],[183,315,"39415a","28283d"],[166,299,"ea9e5a","974f49"],[157,287,"754455","563047"],[145,274,"f8b668","b1624c"],[137,263,"6b3849","321f38"],[124,251,"28243d","1c1a33"]]:
		_arch(x,y-ring[1],ring[0],y,Color(ring[2]),Color(ring[3]))
	for side in [-1,1]:
		var px: float = x+side*209
		plate(px-17,y-137,34,137,Color("9a8181"),Color("384560"),true)
		for j in [y-155,y-145,y-34,y-23]:
			plate(px-22,j,44,11,Color("e6a264"),Color("734156"))
			box(px-21,j,43,1,GLINT)
		for j in 7:
			var a := (j+1)*PI/17
			var p := Vector2(x+side*sin(a)*205,y-342+267*(1-cos(a)+.19*sin(2*a)))
			chip(p.x,p.y,5,10,Color("d48b5f"))
	for i in 5:
		var w := 103+12*i
		var j := y-35+7*i
		plate(x-w,j,w*2,7,Color("aa6550"),Color("4e3043"))
		box(x-w,j,w*2,1,GLINT)
	stroke(lamp-Vector2(0,88),lamp,OXIDE,4)
	stroke(lamp-Vector2(1,88),lamp-Vector2(1,0),BRASS,1)
	for j in range(4):
		draw_circle(lamp-Vector2(0,32+12*j),3,BRASS)
	chip(x,lamp.y,20,38,OXIDE)
	chip(x,lamp.y,17,35,BRASS)
	chip(x,lamp.y,13,29,SUN)
	chip(x,lamp.y-2,6,26,Color.WHITE)
	wash(lamp,169,212,Color("ff914679"))
	wash(Vector2(x,y-25),164,73,Color("ff995566"))

