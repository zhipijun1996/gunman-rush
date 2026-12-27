extends "brush.gd"
## The hoist keeps the final dozen uprights parked above the real gate span.
## When d221 is unavailable the same grate is lowered into the guide.
var raised := false
const ORIGIN := Vector2(977,462)
const RIB := Color("355066")
const INK := Color("15192d")
const FIRE := Color("e6925d")
const OXIDE := Color("90514b")

func _draw() -> void:
	rng.seed = 517
	_rail()
	_arch()
	_hoist()

func _rail() -> void:
	# The old quay rail is all in half light. It ends back from the first drop.
	var steel := Color("4c586bae")
	var warm := Color("f3ae79b7")
	for i in 8:
		var x := 986.+68.*i
		var q := Vector2(x,477)
		box(x-3,475,6,49,steel)
		box(x-3,477,1,33,warm)
		box(x-5,474,10,4,steel)
		oval(q+Vector2(0,-3),5,1,warm)
		box(x-6,511,12,12,steel)
		if i==7: break
		for j in 2:
			var start := q+Vector2(0,j*15+3)
			var rope := PackedVector2Array()
			for k in 11:
				rope.append(start+Vector2(6.8*k,(7-j*3)*sin(k*.1*PI)))
			line(rope,steel,2.3)
			line(rope,warm,.69)
	haze(Vector2(1151,510),Vector2(318,107),Color("ffe2a368"))

func _at(i: float, radius: float) -> Vector2:
	return ORIGIN+Vector2.from_angle(-PI*.5+i*1.252)*radius

func _arch() -> void:
	var span := PackedVector2Array([Vector2(719,-30),Vector2(1570,-30),Vector2(1570,325)])
	for j in range(56,-1,-1): span.append(_at(j/56.,467))
	p(span,"11182e")
	p([Vector2(715,-32),Vector2(977,-32),_at(0.,441),Vector2(715,-14)],"18263c")
	l(_at(0.,455),Vector2(731,-26),RIB,12.)
	for j in 3:
		var q := _at(0.,441).lerp(Vector2(724,-13),(j+1.)*.2)
		dot(q-Vector2(0,3),4,INK)
		dot(q-Vector2(0,3),2.2,FIRE)
	l(_at(0.,441),Vector2(724,-13),INK,9.)
	l(_at(0.,441),Vector2(724,-13),FIRE,2.)
	for k in 6:
		var x := 1124.+67.*k
		var rise := -5.+(x-1111.)*(x-1111.)*.00165
		box(x,rise-221,49,229,"182a3f")
		box(x,rise-221,6,229,"355067")
		box(x+37,rise-221,2,229,"273e55")
		l(Vector2(x+6,rise-77),Vector2(x+39,rise-124),RIB,5.)
		l(Vector2(x+6,rise-75),Vector2(x+39,rise-122),INK,2.)
	# Copper mains disappear into the ring at different heights.
	for i in 5:
		var x := 1304.+37.*i
		var h := 33.+i*36
		box(x,0,22,h,INK)
		box(x+2,0,17,h,"335168")
		box(x+12,0,6,h,"233648")
		box(x+5,0,2,h,"65909a")
		box(x+4,0,1,h,"fdc178")
		box(x-3,h-9,26,8,"192338")
		box(x-3,h-9,26,2,"975350")
		box(x-2,h-9,7,1.6,"ee9456")
	for row in [[462.,INK,47.],[457.,RIB,29.],[452.,INK,5.],[444.,OXIDE,6.],
		[442.,FIRE,2.1],[504.,INK,9.],[509.,Color("345573"),5.]]:
		draw_arc(ORIGIN,row[0],-PI*.5,-PI*.5+1.252,88,row[1],row[2],true)
	for j in 11:
		var a := (j+.03)/11.
		var b := (j+.96)/11.
		var q := _at(a,456.)
		var t := _at(a,504.)
		l(q,t,INK,9.7)
		l(q,t,RIB,4.1)
		l(_at(a,480),_at(b,505),RIB,5)
		l(_at(a,477),_at(b,502),OXIDE,1.2)
		var at := _at(a,446.)
		dot(at,6,INK)
		dot(at,3.7,OXIDE)
		dot(at+Vector2(-1,1),1.65,"ffcb7e")
		dot(t,3,INK)
		dot(t+Vector2(-.5,.6),1.47,FIRE)
	for k in 2:
		var cable := PackedVector2Array()
		for j in 41:
			var f := j/40.
			cable.append(_at(.68+.04*k,443).lerp(Vector2(1520,311+k*12),f)+Vector2(0,(83+24*k)*sin(f*PI)))
		line(cable,INK,2.8)
		line(cable,"81524a",.8)

func _hoist() -> void:
	# An open bay leaves room to see the factory through it. The closed
	# grille sits at the far edge of the jamb, behind the traveller.
	for i in 3:
		var x := 1404.+41.*i
		var y := 157.+34.*i
		box(x-10,y,37,315-y,INK)
		box(x-6,y+4,29,308-y,"24344f")
		box(x-6,y+4,5,308-y,RIB)
		box(x-6,y+3,1.6,308-y,"8cb0ac")
		box(x+4,y+4,4,302-y,"152138")
		box(x+9,y+4,2,300-y,"425775")
		for h in [y,y+25,279.]:
			box(x-11,h,39,8,INK)
			box(x-9,h+1,33,4,"425a71")
			box(x-8,h+1,6,2,"dc9060")
			dot(Vector2(x+17,h+3),1.49,FIRE)
	if not raised:
		box(1469,319,59,205,"312738")
		for i in 11:
			var y := 322.+i*18.
			box(1471,y,50,15,"4c4857")
			box(1471,y,50,2,"81555a")
			box(1471,y+2,15,1.2,"cd875a")
		box(1465,319,7,205,"243451")
		box(1466,319,2,205,"d58156")
		l(Vector2(1473,410),Vector2(1514,355),INK,14.)
		l(Vector2(1473,410),Vector2(1514,355),"c96348",8.)
		l(Vector2(1473,410),Vector2(1514,465),INK,14.)
		l(Vector2(1473,410),Vector2(1514,465),"c96348",8.)
		glow(Vector2(1476,411),49,"ff7148",.26)
	box(1385,293,164,32,INK)
	box(1385,296,164,14,"31506a")
	for x in range(1389,1536,19):
		box(x,298,13,11,"18253b")
		box(x+1,298,2,11,RIB)
		l(Vector2(x,308),Vector2(x+11,299),"55475b",2.)
	box(1385,312,164,7,OXIDE)
	box(1385,316,164,2,FIRE)
	box(1385,319,164,3,"ffcd87")
	for x in [1389,1458,1490]:
		box(x,292,9,32,INK)
		box(x+2,293,5,29,RIB)
		dot(Vector2(x+4,317),2,FIRE)
	# Return down the side of the frame so the player can read the throat.
	glow(Vector2(1409,321),56,"ffa666",.22)
