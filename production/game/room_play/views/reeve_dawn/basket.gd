extends "paint.gd"
## The full, fixed polygon. Heavy two-ply wicker below, sun-caught reed
## ends above. The first line of the rolled lip is the real standing face.
const ORIGIN := Vector2(485,893)
const RIG := [23.,133.,313.,423.]
const BASE := [Vector2(0,0),Vector2(442,0),Vector2(442,211),
	Vector2(397,247),Vector2(47,247),Vector2(0,211)]
const BARK := Color("542f40")
const WILLOW := Color("b66146")
const TWINE := Color("df9558")
const REED := Color("ffce74")
const TAR := Color("211e38")
const COPPER := Color("bb6547")
const STRAW := Color("ffe59a")
const CLASP := Color("324253")
const CREAM := Color("fff6c8")
var shell := PackedVector2Array(BASE)
var weave := preload("res://game/room_play/views/causeway_dawn/strokes.gd").new()

func _draw() -> void:
	rng.seed = 3368
	p(shell,TAR)
	patch([4,12,438,12,438,207,395,242,49,242,4,207],BARK)
	patch([7,16,435,16,435,202,392,229,51,229,7,202],"9a503e")
	_filling()
	_mat()
	_shade()
	_harness()
	_bottom()
	_edge()
	_rim()

func _filling() -> void:
	wash([Vector2(10,21),Vector2(431,21),Vector2(429,167),Vector2(13,167)],
		["bf6341","bb7656","c67747","edb750"])
	# Sunlight along the aligned straw. Some stalks break and fork.
	var x := 8.
	while x<427.:
		var at := Vector2(x+r(-2,2),18)
		var foot := Vector2(x*.915+19+r(-4,4),r(130,163))
		var width: float = r(4.6,11.)
		var hue := TWINE.lerp(REED,r(.23,1.))
		var shade := hue.lerp(BARK,.32)
		var side := Vector2(width*.58,0)
		wash([at-side,at+side,foot+side,foot-side],[shade,hue,shade,hue])
		for i in rng.randi_range(3,6):
			var offset := Vector2(r(-width*.4,width*.4),0)
			var start := at.lerp(foot,r(.02,.42))+offset
			var end := at.lerp(foot,r(.47,1.))+offset
			var tint := Color(STRAW,r(.31,.71)) if i%2 else Color(BARK,r(.14,.49))
			slash(start,end,r(.44,1.46),tint,r(-1.9,1.9))
		if chance(.31):
			var hip := at.lerp(foot,r(.42,.86))
			var bent := hip+Vector2(r(-21,19),-r(12,32))
			l(hip,bent,"9e593ccc",2.23)
			l(hip-Vector2.UP,bent,STRAW,1.04)
			beam(bent,bent+Vector2(r(-3,13),-8),1.4,REED)
		x += width*.83
	for i in 32:
		var q := Vector2(r(19,408),r(36,113))
		var lean := Vector2(r(-16,16),r(17,38))
		slash(q,q+lean,1.7,"8e483f77",1.51)
		slash(q-Vector2.LEFT,q+lean,1.15,"ffe396c5",1.46)
	# The two gathering turns compress the stalks into the body.
	for row in 2:
		var y := 90.+row*6.
		var path := PackedVector2Array()
		for j in 23:
			path.append(Vector2(9.+j*19.3,y+6.6*sin(j*PI/22.)+1.3*cos(j*.73)))
		line(path,BARK,5.3)
		line(path,TWINE,3.47)
		line(path,Color(STRAW,.75),1.11)

func _warp(i: int,j: int) -> Vector2:
	var u := i/24.
	var span := 425.-j*2.5
	return Vector2(221.+(u-.5)*span+1.8*cos(i*3.+.35*j),
		112.+j*10.+(12.-.37*j)*sin(u*PI)+1.29*sin(i*.83+j*.43))

func _mat() -> void:
	# Braid the reeds in pairs, reversing the over-strand at every turn.
	# The parabolic row ends follow the rounding of the bottom hoop.
	for j in 10:
		for i in 24:
			var a := _warp(i,j)
			var b := _warp(i+1,j)
			var c := _warp(i+1,j+1)
			var d := _warp(i,j+1)
			var over := (i+j)%2==0
			var dyed := j==2 or j==7 or (j==6 and i%6 in [2,3])
			var base := WILLOW if dyed else TWINE
			var hue := base.lerp(REED,r(.01,.28)).lerp(BARK,.07+.019*j+(.0 if over else .19))
			var light := hue.lerp(REED,.39)
			var low := hue.lerp(BARK,.47)
			var lobe := 1.3 if over else -1.08
			var top := a.lerp(b,.54)-Vector2(0,lobe)
			var bot := d.lerp(c,.54)-Vector2(0,lobe)
			var bright := hue if over else low
			var bend := light if over else hue
			weave.face([a,top,bot,d],[bright,bend,hue,low])
			weave.face([top,b,c,bot],[bend,bright,low,hue])
			weave.mark([d,bot,c,bot-Vector2(0,1.85)],Color(BARK,.57))
			if over:
				weave.mark([a,top,b,top+Vector2(0,1.7)],Color(STRAW,.67))
				weave.mark([a+Vector2(1.5,4),top+Vector2(0,2.94),b+Vector2(-1,4),
					top+Vector2(1,4.55)],Color(WILLOW,.42))
			if i%2==j%2:
				weave.mark([b-Vector2(2,0),b+Vector2(.9,0),c,c-Vector2(1.1,0)],Color(BARK,.36))
	weave.finish(self)
	for j in [0,9]:
		var path := PackedVector2Array()
		for i in 25:
			path.append(_warp(i,j))
		line(path,BARK,5.8)
		line(path,WILLOW,4.)
		line(path,REED if not j else TWINE,1.93)

func _shade() -> void:
	var cool := Color("282044")
	var black := Color(cool,.63)
	var clear := Color(cool,0)
	wash([Vector2(9,23),Vector2(433,23),Vector2(433,70),Vector2(9,46)],
		[black,black,clear,clear])
	wash([Vector2(8,21),Vector2(98,29),Vector2(122,215),Vector2(11,207)],
		[black,clear,clear,black])
	wash([Vector2(316,16),Vector2(435,16),Vector2(434,202),Vector2(241,200)],
		[clear,black,black,clear])
	wash([Vector2(9,104),Vector2(432,87),Vector2(431,206),Vector2(11,207)],
		[clear,clear,black,black])
	var honey := Color(STRAW,.23)
	var dim := Color(STRAW,0.)
	wash([Vector2(71,25),Vector2(176,25),Vector2(315,211),Vector2(203,211)],[dim,honey,dim,dim])
	wash([Vector2(176,25),Vector2(238,25),Vector2(387,207),Vector2(315,211)],[honey,dim,dim,dim])

func _harness() -> void:
	for x: float in RIG:
		var a := Vector2(x,19.)
		var b := Vector2(221.+(x-221.)*.839,223.)
		var n := (b-a).normalized().orthogonal()
		l(a+Vector2.RIGHT*7,b+Vector2.RIGHT*8,Color(TAR,.42),20.)
		l(a,b,TAR,18.4)
		l(a,b,BARK,14.4)
		l(a-n*5.,b-n*5.,WILLOW,3.02)
		l(a-n*6.,b-n*6.,TWINE,1.13)
		for j in 22:
			var q := a.lerp(b,j/22.)
			var v := q-n*6.-Vector2(0,3)
			var w := q+n*7.+Vector2(0,3)
			l(v,w,BARK,7.)
			l(v,w,WILLOW,4.72)
			l(v-Vector2.UP,w-Vector2.UP,Color(TAR,.4),2.42)
			slash(v-Vector2.DOWN,w-n*4.,1.6,TWINE,-.41)
		for f in [.094,.432,.87]:
			var q := a.lerp(b,f)
			l(q-n*11.,q+n*11.,TAR,12.8)
			l(q-n*9.,q+n*9.,CLASP,9.7)
			l(q-n*7.6,q-n*3.4,COPPER,9.7)
			l(q-n*7.,q-n*5.4,STRAW,8.)
			l(q-n*11.-Vector2.DOWN*4.,q+n*10.-Vector2.DOWN*4.,TWINE,1.1)

func _bottom() -> void:
	patch([7,197,61,205,223,212,391,205,434,198,434,209,393,243,49,243,7,210],"342039")
	patch([8,201,68,211,225,219,389,211,434,201,386,222,228,231,50,221],"754045")
	for x in range(53,386,9):
		var q := Vector2(x,220.+8.*sin(PI*(x-53.)/333.))
		l(q,q+Vector2(6.2,12),BARK,5.)
		l(q,q+Vector2(5.5,8),WILLOW,1.26)
	for side in [1.,-1.]:
		draw_set_transform(Vector2(221,0),0,Vector2(side,1))
		patch([0,211,167,205,211,198,145,222,0,222],"5c343f")
		line([Vector2(0,214),Vector2(172,207),Vector2(208,201)],WILLOW,2.94)
		l(Vector2(157,239),Vector2(209,204),CLASP,6.)
		l(Vector2(157,237),Vector2(206,204),COPPER,1.54)
		patch([97,208,128,203,112,238,90,244],TAR)
		patch([101,209,124,205,109,238,95,240],CLASP)
		l(Vector2(99,218),Vector2(119,212),WILLOW,3.38)
		dot(Vector2(106,227),5.6,TAR)
		dot(Vector2(106,227),3.8,COPPER)
		dot(Vector2(105,226),1.71,REED)
	reset()
	l(Vector2(54,242),Vector2(390,242),CLASP,2.71)
	l(Vector2(164,240),Vector2(252,240),"776675",1.26)

func _edge() -> void:
	for side in [-1.,1.]:
		draw_set_transform(Vector2(221,0),0,Vector2(side,1))
		patch([208,18,218,18,218,208,195,222,205,189],TAR)
		l(Vector2(215,20),Vector2(214,207),WILLOW,3.4)
		for j in 28:
			var q := Vector2(209,22+j*6.41)
			l(q,q+Vector2(7.41,4.6),WILLOW,4.71)
			l(q,q+Vector2(6.4,3.),TWINE,1.3)
	reset()

func _rim() -> void:
	box(0,0,442,23,TAR)
	box(2,4,438,15,WILLOW)
	wash([Vector2(2,4),Vector2(440,4),Vector2(440,17),Vector2(2,17)],
		[REED,STRAW,BARK,WILLOW])
	for i in range(3,433,9):
		var q := Vector2(i,4)
		var shade := Color(BARK,.62+.15*sin(i))
		l(q,q+Vector2(6.55,13.),shade,2.37)
		l(q+Vector2(2,0),q+Vector2(5.98,7.8),STRAW,2.)
		slash(q+Vector2(5.5,1.),q+Vector2(9,9.1),1.86,REED)
	l(Vector2(3,18),Vector2(439,18),TWINE,1.7)
	for x: float in RIG:
		var at := Vector2(x,12.)
		place(x,12.)
		patch([-13,-11,13,-11,12,9,6,17,-7,17,-12,9],TAR)
		patch([-10,-9,10,-9,10,6,5,14,-5,14,-10,6],CLASP)
		l(Vector2(-10,-7),Vector2(-10,6),TWINE,1.79)
		reset()
		dot(at,8.47,TAR)
		ring(at,6.52,COPPER,2.72)
		draw_arc(at,6.63,2.7,5.62,11,STRAW,1.83,true)
		dot(at,3.8,COPPER)
		dot(at-Vector2(.8,1.2),2.93,STRAW)
	for x in [3,77,184,263,365,439]:
		box(x-2,3,5,16,BARK)
		box(x-1,3,2.13,15,TWINE)
	box(0,0,442,3.6,REED)
	box(0,0,442,1.82,CREAM)
	l(Vector2(124,2),Vector2(235,2),CREAM,1.72)
