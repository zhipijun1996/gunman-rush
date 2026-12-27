extends "res://rooms/plains/p06/visual/paint.gd"
## The last organ stops from the hall below, seen through the bottom well.
## Each flute opens off-axis. A thin sleeve of brass comes up into the horn.
const DRIFT := Vector2(.04,.065)
const THROATS := [Vector3(163,1289,34),Vector3(273,1257,21),
	Vector3(418,1300,19),Vector3(551,1281,38)]
const FLINT := Color("274d60")
const HAZE := Color("75948d")

func _draw() -> void:
	rng.seed = 7549
	for throat: Vector3 in THROATS:
		var side := -1 if throat.x<340 else 1
		var k := throat.z/27.
		draw_set_transform(Vector2(throat.x,throat.y),0,Vector2(side,1)*k)
		_stop()
	reset()
	glow(Vector2(378,1453),259,"f9d59d",.28)
	glow(Vector2(316,1223),194,"6ba8a7",.18)

func _stop() -> void:
	var dark := Color("214358b7")
	var light := Color("467678c4")
	for i in 8:
		var x := -27+6.75*i
		var a := dark.lerp(light,exp(-pow((x+13.)*.083,2.)))
		var b := dark.lerp(light,exp(-pow((x+6.75+13.)*.083,2.)))
		draw_polygon([Vector2(x,-2),Vector2(x+6.75,-2),Vector2(x+6.75,450),Vector2(x,450)],
			[a,b,b,a])
	for x in [-26,-18,-13,11,26]:
		box(x,0,1.4,392,"94a58a55")
	for i in 11:
		var x: float = r(-21,18)
		var y: float = r(83,297)
		slash(Vector2(x,y),Vector2(x+r(-.9,.5),y+r(14,53)),r(.33,1.15),"9cac8147")
	for y in [6,92,218,354]:
		box(-29,y,58,10,FLINT)
		box(-29,y+1,57,2,"d6a97691")
		box(-29,y+4,57,3,"557877be")
		for x in [-21,-9,8,22]: dot(Vector2(x,y+5),1.46,"c2b383ac")
	# Curved bell wall from the elliptical mouth to the throat.
	var center := Vector2(-13,-64)
	var axis := Vector2.from_angle(.36)*44.
	var previous: Vector2
	var below: Vector2
	for j in 17:
		var u := j/16.
		var a := center+axis*(2*u-1)
		var b := Vector2(-27+54*u,7)
		var x := a.lerp(b,.6)
		x.x = lerpf(x.x,b.x,.45)
		var lit := Color("327275bf").lerp(Color("325b6ebe"),u)
		if j:
			draw_polygon([previous,a,x,below],[dark,lit,lit,dark])
			draw_polygon([below,x,b,b-Vector2(54./16.,0)],[dark,lit,lit,dark])
		if j in [0,4,16]: line([a,x,b],"9ea67ab4",1.62)
		previous = a
		below = x
	# Loose brass inlays pick up the light on the tapering bell.
	for i in 6:
		var x := i*8.-20.
		var root := Vector2(x,1)
		var tip := Vector2(x*1.3-6,-29+sin(i)*6+x*.34)
		beam(root+Vector2(0,-3),tip,2.6,"b29a6b9e")
		beam(root+Vector2(0,-9),tip+Vector2(-5,5),2.1,"dcc3849a")
		beam(root+Vector2(0,-11),tip+Vector2(6,8),2.3,"d8b17d85")
	var mouth := PackedVector2Array()
	var rim := PackedVector2Array()
	var trim := PackedVector2Array()
	for i in 41:
		var t := TAU*i/40.
		var step := Vector2(cos(t),sin(t))
		mouth.append(center+(step*Vector2(45,12)).rotated(.36))
		rim.append(center+(step*Vector2(43,10)).rotated(.36))
		trim.append(center+(step*Vector2(40,8)).rotated(.36))
	line(mouth,FLINT,3)
	p(mouth.slice(0,40),"274d5c")
	p(rim.slice(0,40),"254155")
	line(mouth,"af9d789e",2.1)
	line(rim,"dbc69168",1.2)
	line(trim,"536b71",1.3)
	for j in range(0,20,3):
		var a := mouth[j]
		l(a,rim[j],HAZE,1.4)
