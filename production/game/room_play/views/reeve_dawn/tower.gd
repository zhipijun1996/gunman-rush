extends "paint.gd"
## Limewashed village tower. The washing line knots to the left rail.
const FRAME := Color("836569")
const PEACH := Color("eeaa83")
const MILK := Color("fff2c4")
const EAVE := Color("ac7164")
const BODY := [Vector2(-61,21),Vector2(64,21),Vector2(104,414),Vector2(-112,414)]

func _draw() -> void:
	rng.seed = 134
	wash(BODY,[MILK,"e5c18f","89969a","d5bc9e"])
	wash([Vector2(9,21),BODY[1],BODY[2],Vector2(14,414)],
		["c49078","968184","829193","c4a591"])
	wash([Vector2(42,21),BODY[1],BODY[2],Vector2(59,414)],
		["917071","6e6b75","738c90","908280"])
	p([BODY[0],Vector2(-39,21),Vector2(-69,377),BODY[3]],"ffefbeab")
	l(BODY[0],BODY[3],MILK,3.)
	l(BODY[1],BODY[2],"766d73",2.)
	p([BODY[0],BODY[1],Vector2(66,51),Vector2(9,46),Vector2(-61,32)],"925d6549")
	p([Vector2(-79,182),Vector2(78,185),Vector2(82,233),Vector2(-83,197)],"935c6563")
	# Broken joints, concentrated under the eaves and around the arch.
	for cluster: Vector2 in [Vector2(-41,74),Vector2(41,55),Vector2(-44,132),Vector2(19,119),
			Vector2(-56,211),Vector2(-7,234),Vector2(51,246),Vector2(-23,292)]:
		for j in 8:
			var q := cluster+Vector2(r(-11,11),5.*rng.randi_range(-2,2))
			var body := Color("c3886f") if q.x<9 else FRAME
			l(q,q+Vector2(r(4,13),-.5),Color(body,r(.11,.32)),r(.85,3.7))
	for j in 200:
		var at := Vector2(r(-54,54),r(32,337))
		slash(at,at+Vector2(r(-1,7),r(-19,2)),r(.18,1.91),Color(MILK,r(.04,.17)))
	for hole in [Vector2(-19,59),Vector2(39,68),Vector2(-67,245),Vector2(50,239)]:
		_arch(hole,7.,22.)
	_arch(Vector2(-12,140),12.,43.)
	# Keep the shaft between the two banks light and free of tall doors.
	for cluster: Vector2 in [Vector2(-58,302),Vector2(36,329),Vector2(-17,358)]:
		for j in 7:
			var a := cluster+Vector2(r(-19,19),6.*rng.randi_range(-2,2))
			l(a,a+Vector2(r(6,19),-.53),Color(EAVE,.26),3.)
			l(a+Vector2.UP,a+Vector2(r(5,12),-1.),Color(MILK,.24),1.33)
	_gallery()
	_cap()

func _arch(at: Vector2,w: float,h: float) -> void:
	place(at.x,at.y)
	var gold := MILK if at.x<0. else PEACH
	dot(Vector2.ZERO,w,FRAME)
	box(-w,0,w*2,h,"746875")
	box(-w,0,w*.47,h,EAVE)
	draw_arc(Vector2.ZERO,w+1.8,PI,TAU,19,EAVE,2.9,true)
	draw_arc(Vector2.ZERO,w+4.,-2.1,0,11,gold,1.3,true)
	for i in 5:
		var v := Vector2.from_angle(PI+(i+.5)*PI*.2)
		l(v*w,v*(w+3.),"d4946b",1.)
	box(-.5,-w,1.5,h+w,PEACH)
	l(Vector2(-w,h*.31),Vector2(w,h*.31),PEACH,1.6)
	l(Vector2(w+1,0),Vector2(w+1,h),gold,1.8)
	patch([-w-4,h,w+3,h,w+4,h+5,-w+4,h+3],"95646793")
	l(Vector2(-w-4,h),Vector2(w+3,h),gold,2.1)
	# Two faded blue louvres on the upper storey.
	if w==7. and at.x<0:
		for side in [-1.,1.]:
			var x: float = side*(w+5)
			box(x-3,-3,6,h+3,"789392")
			for i in 4:
				l(Vector2(x-3.,1+5*i),Vector2(x+3.,5*i),"b9b995",1.)
	reset()

func _gallery() -> void:
	for side in [-1.,1.]:
		var a := Vector2(108*side,187)
		var b := Vector2(81*side,217)
		l(a,b,FRAME,5.6)
		l(a+Vector2.LEFT,b+Vector2.LEFT,PEACH,1.6)
	for i in 16:
		var x := -111.+14.8*i
		var y := 157.+4.4*cos(.014*x)
		l(Vector2(x,y),Vector2(x,181.),FRAME,3.1)
		l(Vector2(x-1,y),Vector2(x-1,181.),PEACH,1.)
		if i%4==0 or i==15:
			dot(Vector2(x,y-1),2.8,EAVE)
			dot(Vector2(x-.91,y-1.6),1.44,MILK)
	line([Vector2(-114,157),Vector2(-34,161),Vector2(36,161),Vector2(114,157)],FRAME,4.4)
	line([Vector2(-114,156),Vector2(-34,160),Vector2(36,160)],MILK,1.55)
	patch([-116,178,0,182,116,178,116,188,0,192,-116,188],FRAME)
	line([Vector2(-116,179),Vector2(0,183),Vector2(116,179)],PEACH,3.4)
	l(Vector2(-115,178),Vector2(-24,181),MILK,1.4)
	l(Vector2(-89,159),Vector2(-89,180),FRAME,5.)

func _cap() -> void:
	var peak := Vector2(-3,-109)
	var west := [Vector2(-92,15),Vector2(-65,-4),Vector2(-48,-39),Vector2(-29,-72),peak]
	var east := [Vector2(22,-84),Vector2(44,-47),Vector2(63,-7),Vector2(94,17)]
	p(west+east,"bf796d")
	p(west+[Vector2(-20,-62),Vector2(-29,-12),Vector2(-36,16)],PEACH)
	p([peak]+east+[Vector2(24,17),Vector2(20,-26),Vector2(8,-71)],"946972")
	p([peak]+east+[Vector2(62,20),Vector2(37,-7),Vector2(21,-54)],"806572")
	for i in 11:
		var u := (i+1)/11.
		var w := 75.*u*.97
		var y := -95+9.8*i
		for j in range(-i,i+1):
			if j%4==1 or chance(.28): continue
			var x := j*w/(i+1.)-4.3*(i%2)
			var q := Vector2(x,y-absf(x)*.076)
			slash(q,q+Vector2(7,2.1-x*.05),r(.5,1.75),Color(MILK,.23 if x<0 else .09))
	for curve in [west,[peak,Vector2(-19,-61),Vector2(-26,-12),Vector2(-41,15)],
			[peak,Vector2(4,-59),Vector2(9,-11),Vector2(17,20)]]:
		line(curve,EAVE,3.3)
		line(curve,MILK if curve==west else PEACH,1.7)
	patch([-92,14,-35,18,26,18,94,14,84,23,24,28,-36,28,-85,23],FRAME)
	line([Vector2(-91,14),Vector2(-36,18),Vector2(23,18),Vector2(94,14)],PEACH,3.)
	l(Vector2(-91,13),Vector2(-36,17),MILK,2.)
	l(peak,Vector2(-3,-157),FRAME,3.)
	l(peak+Vector2(-1,0),Vector2(-4,-157),MILK,1.)
	dot(peak,6.,FRAME)
	dot(peak-Vector2(1.6,1.2),4.,PEACH)
	dot(peak-Vector2(3,2),1.8,MILK)
	dot(Vector2(-3,-157),3.,EAVE)
