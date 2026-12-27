extends "res://rooms/plains/p06/visual/paint.gd"
## The roundhouse, its flues and its glass drum sit a street further back
## than the moving copper teeth. Their lower storeys vanish into steam.
const FLUES := [Vector3(1075,314,.48),Vector3(1119,226,.64),
	Vector3(1394,116,1.08),Vector3(1452,174,.76),Vector3(1610,273,.9)]
const SHIFT := Vector2(.118,.084)
const GRAY := Color("567380")
const JADE := Color("4a747d")
const HONEY := Color("ffd494")
const DOME := Vector2(1263,279)
const LEFT := Vector2(931,403)
const RIGHT := Vector2(1521,202)

static func cable(t: float) -> Vector2:
	return LEFT.lerp(RIGHT,t)+Vector2(0,182*t*(1.-t))

func _flood(x: float,y: float,w: float,h: float,a: Color,b: Color) -> void:
	draw_polygon([Vector2(x,y),Vector2(x+w,y),Vector2(x+w,y+h),Vector2(x,y+h)],[a,a,b,b])

func _draw() -> void:
	rng.seed = 22378
	for j in 27:
		var x := 865.+j*45
		var top := 518.-(x-865)*.176 + 45*sin(j*1.7)
		_factory(x,top,.52+sin(j)*.18,Color("766b803e"),false)
	for tower: Vector3 in FLUES:
		place(tower.x,tower.y,0,tower.z)
		_chimney()
	reset()
	for j in 10:
		var x := 946.+j*122
		var y := 434.-83.*sin(.47*j)+31*cos(j*4.1)
		_factory(x,y,.96+.25*cos(j*1.27),Color("557580a1"),true)
	_rotunda()
	# Bring the cable in front of the glass so each hanger stays connected.
	var rope := PackedVector2Array()
	for j in 36: rope.append(cable(j/35.))
	line(rope,"515a756e",1.75)
	line(PackedVector2Array(rope)*Transform2D(0,Vector2(0,3)),"ffdf9b80",.86)
	for q: Vector2 in [LEFT,RIGHT]:
		l(q-Vector2(0,9),q+Vector2(0,135),"6a6b76af",6)
		l(q+Vector2(-31,26),q+Vector2(31,-5),"88757da2",3)
		l(q-Vector2(0,14),q+Vector2(31,-5),"756677a8",2.7)
		l(q+Vector2(31,-5),q+Vector2(0,23),"746776b8",2.55)
		beam(q-Vector2(17,15),q+Vector2(50,-13),3,"e3af82ae")
		dot(q,6,"6e6870")
		dot(q,2,HONEY)
	# A second row of roofs masks the foot of the drum. Each tooth has
	# clerestory windows facing the high daylight on the left.
	for j in 8:
		_factory(1032.+j*133,557+40*cos(j*1.43),1.09,Color("5e8085ac"),true)
	glow(Vector2(1519,589),348,"ffd39b",.46)
	glow(Vector2(1825,686),329,"ffd274",.48)
	glow(Vector2(1152,594),313,"d8d0b3",.23)
	glow(Vector2(1320,449),386,"ffc490",.22)

func _factory(x: float,y: float,k: float,ink: Color,windows: bool) -> void:
	var w := 127.*k
	var h := 51.*k
	var a := Vector2(x,y)
	var b := a+Vector2(w,-h)
	p([a,b,Vector2(b.x,y)],ink)
	_flood(x,y,w,238*k,ink,Color(ink,0))
	l(a,b,Color(ink,minf(1,ink.a*1.3)),5*k)
	l(a-Vector2(0,1.5),b-Vector2(0,1.5),Color(HONEY,ink.a),1.75*k)
	var stack := a+Vector2(w*.21,-h*.11)
	if not windows:
		box(stack.x,stack.y-62*k,24*k,62*k,ink)
		box(stack.x-2,stack.y-62*k,24*k+4,4*k,ink)
		return
	box(stack.x,stack.y-23*k,8*k,20*k,ink)
	box(stack.x-1,stack.y-25*k,11*k,3*k,Color("8f7d79aa"))
	for j in 6:
		var s := a+Vector2(13+19*j,21)*k
		var tint := Color("ffe6ad9a").lerp(Color("f4a97064"),r(0,.81))
		draw_arc(s,5.4*k,PI,TAU,9,tint,9.8*k,true)
		_flood(s.x-10*k,s.y,20*k,71*k,tint,Color(tint,0))
		l(s-Vector2(0,11*k),s+Vector2(0,32*k),Color("6c7981a8"),2*k)
		box(s.x-10*k,s.y+7*k,20*k,2*k,ink)
	for side in [3,121]:
		_flood(x+k*side,y-3*k,4*k,97*k,ink,Color(ink,0))

func _chimney() -> void:
	var left := Vector2(-15,0)
	var right := Vector2(15,0)
	var top := Color("456778dc")
	var end := Color("41687c00")
	draw_polygon([left,right,Vector2(27,465),Vector2(-27,465)],[top,top,end,end])
	draw_polygon([left,Vector2(-5,0),Vector2(-7,377),Vector2(-24,377)],
		[Color("fab588ce"),Color("d79677be"),end,end])
	l(Vector2(-15,12),Vector2(-21,231),"ffd18dab",1.8)
	for y in [0,11,31,66,99]:
		var w: float = 16.+.027*y
		box(-w-2,y,2*w+4,6,"56677ad7")
		box(-w-2,y,2*w+4,1.3,"d9997ac4")
		if y>30: continue
		box(-w,y+6,2*w,2,"a473699e")
	for y in [71,104]:
		box(-16,y+1,33,11,"c98367bc")
		box(-15,y+2,11,9,"eaaa77d1")
	for j in 5:
		box(-13+j*6.4,14,2,15,"426681")

func _dome_point(u: float, v: float) -> Vector2:
	# A thin lantern on top of a flared, ribbed copper dome.
	var extent := sin(v*PI*.5)*84.+21.+v*v*15.
	return Vector2(u*extent,v*119.-119.+(1.-u*u)*v*6.)

func _rotunda() -> void:
	place(DOME.x,DOME.y)
	var dark := Color("43677bd8")
	var patina := Color("579193")
	var shadow := Color("455d74")
	var copper := Color("c48767")
	var sky := Color("ffe0a8")
	box(-19,-161,38,48,dark)
	for j in 5:
		box(-16+j*7,-158,4,31,HONEY)
	box(-24,-125,48,8,copper)
	box(-24,-124,48,2,sky)
	p([Vector2(-25,-161),Vector2(0,-209),Vector2(25,-161)],shadow)
	p([Vector2(-25,-161),Vector2(0,-209),Vector2(-4,-161)],patina)
	l(Vector2(-26,-161),Vector2(0,-209),HONEY,2.)
	l(Vector2(0,-201),Vector2(0,-221),copper,2.)
	dot(Vector2(0,-217),4.6,sky)
	box(-27,-162,54,5,copper)
	box(-27,-162,54,1.8,sky)
	for i in 14:
		var u := sin((i/14.-.5)*PI)
		var v := sin(((i+1)/14.-.5)*PI)
		var front := patina.lerp(shadow,smoothstep(-.73,.72,u))
		var lit := front.lerp(Color("eab181"),.57*exp(-13.*(u+.55)*(u+.55)))
		for j in 8:
			var f := j*.125
			var a := _dome_point(u,f)
			var b := _dome_point(v,f)
			var c := _dome_point(v,f+.125)
			var d := _dome_point(u,f+.125)
			var roof := lit.lerp(front,.097*j)
			draw_polygon([a,b,c,d],[roof,roof,front,roof])
			l(a,d,shadow,2.9)
			l(a-Vector2(1,0),d-Vector2(1,0),Color("ffdda3a3"),1.43)
			if j in [2,5]: l(a,b,Color("658988"),1.7)
			if j in [1,3,5,7]:
				var mid := a.lerp(d,.55)
				l(mid,b.lerp(c,.55),Color("182e452b"),1.2)
				l(mid+Vector2(0,1),b.lerp(c,.55)+Vector2(0,1),Color("ffd89948"),.86)
			if j in [4,5,6]:
				var mid := a.lerp(b,.5)
				l(mid,c.lerp(d,.5),Color("ffc785ac"),2.1)
	for j in 4:
		box(-127+j*3,j*5,254-6*j,5,[shadow,copper,sky,shadow][j])
	_flood(-111,19,222,283,Color("4e6e80"),Color("4d687500"))
	for side in [-1,1]:
		for j in 3:
			var x: float = side*(62+j*19)
			_flood(x-8,36,14,164,Color("fec286b5"),Color("ffb17700"))
			l(Vector2(x,36),Vector2(x,126),Color("50687e"),1.86)
			_flood(x+7,24,3,161,dark,Color(dark,0))
			dot(Vector2(x,32),5.7,"e8af80")
		var a := Vector2(side*115,17)
		l(a,a+Vector2(0,99),dark,8)
		l(a-Vector2(5,0),a+Vector2(-5,99),HONEY,1.65)
		var b := Vector2(side*177,105)
		var arch := PackedVector2Array()
		for j in 18:
			arch.append(a.bezier_interpolate(a+Vector2(8*side,69),b+Vector2(-23*side,-34),b,j/17.))
		line(arch,dark,8)
		line(arch,Color("e4b582ae"),2.6)
	var eye := Vector2(0,82)
	dot(eye,61,shadow)
	dot(eye,55,copper)
	dot(eye,50,Color("f7bd79"))
	ring(eye,43,dark,2.6)
	for j in 16:
		var n := Vector2.from_angle(j*PI/8.)
		l(eye+n*10,eye+n*51,dark,3.6 if j%4 else 6.1)
		dot(eye+n*56,1.6,sky)
		if j%2==0: l(eye+n*20,eye+n*38,HONEY,1.4)
	ring(eye,29,dark,4.4)
	dot(eye,17,dark)
	dot(eye,10,HONEY)
	glow(Vector2(-63,-72),135,"ffd495",.24)
	glow(eye,119,"ffbc80",.35)
	glow(eye-Vector2(24,32),67,"ffcc85",.31)
	reset()
