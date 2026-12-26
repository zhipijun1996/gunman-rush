extends "res://rooms/plains/p06/visual/paint.gd"
## A street seen through the lifting grille. Below the service window is
## a second, much smaller table for the people who change the sail cloth.
const INK := Color("19172e")
const CEDAR := Color("71373a")
const WARM := Color("ac5944")
const TILE := Color("27515e")
const COPPER := Color("d47d4f")
const HONEY := Color("ffce7f")
const STOVE := Vector2(97,100)
const LAMPS := [Vector2(269,239),Vector2(249,397)]

func _draw() -> void:
	rng.seed = 92321
	# Edge of the street seen when the grille opens. Its long pool of
	# yellow light also silhouettes the crank while the door is shut.
	glow(Vector2(63,334),197,"fff2be",.71)
	draw_polygon([Vector2(0,252),Vector2(138,252),Vector2(167,372),Vector2(0,372)],
		[Color("b4765e00"),Color("6c404a00"),Color("eca361cc"),Color("fff4bdde")])
	for i in 4:
		var x := 10+i*26
		var y := 305+9*sin(2.31*i)
		box(x,y,24,66,"a66d5a36")
		box(x+5,y+7,4,16,"fff1b08f")
		box(x+14,y+7,5,16,"fff1b099")
		p([Vector2(x-3,y),Vector2(x+12,y-16),Vector2(x+28,y)],"8a554d53")
	_glass()
	_flue()
	_slates()
	_gable()
	_trellis()
	_serving()
	_boxwood(Vector2(223,359),.73)
	_boxwood(Vector2(142,343),.43)
	_boxwood(Vector2(209,344),.48)
	_boxwood(Vector2(166,552),.33)
	_hangers()

func _stud(a: Vector2,radius: float) -> void:
	dot(a,radius+1,INK)
	dot(a,radius,COPPER)
	dot(a-Vector2(.5,.7),radius*.68,HONEY)
	dot(a-Vector2(.7,.9),radius*.31,LIGHT)

func _glass() -> void:
	box(110,231,116,141,INK)
	box(117,237,102,124,CEDAR)
	for i in 12:
		var s := Vector2(123,244+9.4*i)
		l(s,s+Vector2(90,0),pick(["884039","994736","84433b"]),7.4)
		beam(s,s+Vector2(r(28,82),0),.81,"be684a")
	var origin := Vector2(169,298)
	dot(origin,41,INK)
	box(128,298,82,48,INK)
	dot(origin,37,COPPER)
	box(132,298,74,40,COPPER)
	dot(origin,33,HONEY)
	box(136,298,66,39,HONEY)
	draw_polygon([Vector2(136,298),Vector2(202,298),Vector2(202,337),Vector2(136,337)],
		[HONEY,HONEY,Color("ffedac"),Color("ffedac")])
	for j in 5:
		var dir := Vector2.from_angle(PI+PI*(j+1)/6.)
		l(origin,origin+dir*35,CEDAR,2.4)
	dot(origin,12,CEDAR)
	dot(origin,9,"ffe79c")
	for i in 3:
		var q := origin+Vector2((i-1)*17,0)
		l(q,q+Vector2(0,39),CEDAR,3.4)
	box(133,297,72,4,CEDAR)
	box(132,312,72,3,CEDAR)
	glow(origin+Vector2(0,19),103,"ffa555",.44)
	for q: Vector2 in [Vector2(135,324),Vector2(151,330),Vector2(182,326),Vector2(193,319)]:
		box(q.x,q.y,8,336-q.y,"784747")
		box(q.x+2,q.y-3,4,4,"784747")
		box(q.x-1,q.y+6,11,2,"b96546")
		box(q.x+2,q.y+1,1.5,5,"f29962")
	# Projecting flower box with a sliver of light on the lid.
	box(119,334,97,11,INK)
	box(120,336,95,5,CEDAR)
	box(121,336,93,2.4,HONEY)
	for j in 6:
		box(121+j*15.5,344,14,21,WARM)
		box(122+j*15.5,344,2,20,COPPER)
	for y in [347,361]: box(124,y,88,2.3,CEDAR)
	for x in [109,213]:
		box(x-4,227,18,145,INK)
		box(x,227,10,139,WARM)
		box(x+1,228,3,138,CEDAR)
		box(x+8,230,2,125,COPPER)
		for y in [268,353]:
			box(x-5,y,20,10,INK)
			box(x-4,y+1,18,7,CEDAR)
			box(x-4,y+1,18,2,HONEY)
			_stud(Vector2(x+5,y+5),2.15)

func _flue() -> void:
	place(STOVE.x,STOVE.y)
	box(-17,-1,34,103,INK)
	for i in 10:
		box(-15,i*10,30,9.7,CEDAR)
		var x := -9. if i%2 else 2.
		box(-15,i*10,29,1.2,WARM)
		box(-15,i*10,2,10,COPPER)
		box(x,i*10,1.3,10,"48253a")
		slash(Vector2(x+4,i*10+1),Vector2(x+8,i*10+6),1.24,"a35a44")
	for y in [1,12]:
		box(-21,y,42,8,INK)
		box(-19,y+1,38,4,WARM)
		box(-18,y+1,36,1.51,HONEY)
	reset()

func _corner(side: int,t: float) -> Vector2:
	return Vector2(144+side*(42+73*pow(t,2.06)),144+109*t-10*pow(t,5))

func _slates() -> void:
	var left := _corner(-1,0)
	var right := _corner(1,0)
	box(left.x,left.y,right.x-left.x,100,TILE)
	for side in [-1,1]:
		var edge := PackedVector2Array()
		for j in 22: edge.append(_corner(side,j/21.))
		line(edge,INK,6.3)
	for j in range(8,-1,-1):
		var a := _corner(-1,j/9.)
		var b := _corner(1,j/9.)
		var d := _corner(-1,(j+1)/9.)
		var c := _corner(1,(j+1)/9.)
		var count := 6+j
		for i in count:
			var x0 := i/float(count)
			var x1 := (i+1)/float(count)
			var start := d.lerp(c,x0)
			var end := d.lerp(c,x1)
			var m := start.lerp(end,.53)+Vector2(0,r(.9,2.4))
			var low := TILE.lerp(Color("4b817e"),r(.15,.82))
			var high := Color("193245").lerp(TILE,r(0,.57))
			draw_polygon([a.lerp(b,x0),a.lerp(b,x1),end,m,start],[high,high,low,low,low])
			line([a.lerp(b,x0),start,m,end],"15243b",1.3)
			if chance(.75): l(start+Vector2(1,-1),m+Vector2(1,-1),"84a28a97",.94)
	for side in [-1,1]:
		var edge := PackedVector2Array()
		for j in 22: edge.append(_corner(side,j/21.))
		line(edge,COPPER,4.1)
		line(edge,HONEY,1.42)
		for g in [.1,.85]: _stud(_corner(side,g),3.33)
	for y in [142,244]:
		var x := 93 if y<200 else 27
		var w := 288-2*x
		box(x,y,w,11,INK)
		box(x+2,y+2,w-4,4,CEDAR)
		box(x+2,y+1,w-4,2,HONEY)
		for side in [x,x+w]: _stud(Vector2(side,y+3),4.1)
	# A deep heather shadow beneath the projecting rafters.
	draw_polygon([Vector2(54,254),Vector2(212,254),Vector2(194,285),Vector2(60,277)],
		[Color("33172cab"),Color("33172cab"),Color("341c3300"),Color("341c3300")])

func _gable() -> void:
	var apex := Vector2(166,140)
	var center := Vector2(166,209)
	p([Vector2(87,243),apex,Vector2(242,243)],INK)
	p([Vector2(101,238),apex+Vector2(0,17),Vector2(230,238)],CEDAR)
	for side in [-1,1]:
		var edge := PackedVector2Array()
		for i in 16:
			var t := i/15.
			edge.append(apex+Vector2(side*(52*t+21*t*t),102*t))
		line(edge,INK,13)
		line(edge,COPPER,8)
		line(edge,HONEY,2.41)
		for j in [7,15]: _stud(edge[j],3.8)
	_stud(apex,6)
	l(apex-Vector2(0,1),apex-Vector2(0,19),INK,2.6)
	_stud(apex-Vector2(0,18),3.4)
	dot(center,34,INK)
	dot(center,30,WARM)
	dot(center,27,TILE)
	ring(center,28.3,HONEY,1.7)
	# Ceramic cup painted onto the round tea-shop sign.
	place(center.x,center.y)
	ring(Vector2(10,1),5,HONEY,2.7)
	p([Vector2(-14,-3),Vector2(11,-3),Vector2(8,7),Vector2(4,10),Vector2(-6,10),Vector2(-11,6)],HONEY)
	oval(Vector2(-1,-3),13,2.3,"ffeda4")
	oval(Vector2(-1,-2),9,1.18,COPPER)
	oval(Vector2(0,12),16,1.6,HONEY)
	for dx in [-5,1,6]:
		line([Vector2(dx,-8),Vector2(dx-2,-11),Vector2(dx,-16)],HONEY,1.61)
	reset()

func _trellis() -> void:
	# Only short braces above head height. Keep the grille and its
	# approach open behind the wheel's line of motion.
	for q: Vector2 in [Vector2(76,260),Vector2(115,289)]:
		_stud(q,4)
	l(Vector2(72,254),Vector2(114,286),INK,7.1)
	l(Vector2(72,254),Vector2(114,286),COPPER,3.2)
	for x in [224,241]:
		box(x,254,4,118,CEDAR)
		box(x,256,1.6,113,COPPER)
	for y in [266,352]:
		box(219,y,29,4,INK)
		box(220,y,27,1.5,HONEY)
	for j in 5:
		var q := Vector2(224,265+17*j)
		l(q,q+Vector2(18,16),WARM,1.5)
		l(q+Vector2(17,0),q+Vector2(0,16),CEDAR,1.5)

func _serving() -> void:
	# The lower table is in the covered recess, in the shade of the
	# balcony. Its lit rim is broken by the kettle and two small cups.
	box(150,419,17,146,"422a35")
	box(156,423,6,134,"7c4738")
	box(161,425,2,131,"b86b46")
	l(Vector2(160,491),Vector2(214,404),"633341",7.8)
	l(Vector2(160,491),Vector2(214,404),"ac5d41",2.1)
	for p0: Vector2 in [Vector2(159,485),Vector2(202,424)]: _stud(p0,3)
	for x in [171,210]:
		box(x,540,7,26,"522e37")
		box(x+1,540,2.1,24,"ac6047")
	box(161,536,68,8,"603638")
	box(163,537,64,2,"d5844d")
	l(Vector2(172,547),Vector2(216,551),"713a37",3)
	for x in [170,213]:
		box(x,531,10,5,"632c36")
		box(x-1,529,12,3,"c68d60")
		box(x,529,8,1.4,"fff3b4")
	var base := Vector2(193,525)
	draw_arc(base,13,PI,TAU,20,INK,3,true)
	ring(base-Vector2(10,0),6,INK,2.3)
	oval(base,14,11,INK)
	oval(base,12,9,"367172")
	oval(base-Vector2(4,2),5,4,"4c9280")
	p([base+Vector2(8,-1),base+Vector2(20,-9),base+Vector2(21,-6),base+Vector2(11,4)],TILE)
	l(base+Vector2(17,-9),base+Vector2(22,-9),HONEY,2)
	oval(base-Vector2(0,8),10,2.8,COPPER)
	_stud(base-Vector2(0,11),1.8)
	l(base+Vector2(-11,0),base+Vector2(11,0),HONEY,1.4)

func _boxwood(root: Vector2,k: float) -> void:
	place(root.x,root.y,0,k)
	for j in 48:
		var a := Vector2(r(-18,20),r(-21,0))
		var end := a+Vector2(r(-12,7),r(-22,8))
		slash(a,end,r(2,5),pick(["194052","1b4248","216264","518467"]),r(-4,4))
		beam(a,end,r(.53,1.35),"96a476")
	for i in 7:
		var b := Vector2(r(-20,21),r(-24,0))
		dot(b,5.1,CEDAR)
		dot(b-Vector2(.5,.5),4.2,"de6666")
		dot(b-Vector2(-1,1),2.8,"ff9f72")
		dot(b-Vector2(0,2),1.58,"ffe293")
	reset()

func _hangers() -> void:
	for anchor: Vector2 in LAMPS:
		var arm := anchor+Vector2(-31,0)
		if anchor.y<300:
			l(anchor,Vector2(229,233),INK,6)
			l(anchor,Vector2(229,233),WARM,3)
			l(anchor-Vector2(0,2),Vector2(230,231),HONEY,1.3)
		else:
			l(anchor,anchor+Vector2(22,-13),INK,6)
			l(anchor,anchor+Vector2(22,-13),WARM,3.4)
			l(anchor,arm,INK,5.7)
			l(anchor,arm,COPPER,2.1)
		_stud(anchor,3.1)
