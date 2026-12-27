extends "paint.gd"
## A braked timber sheave on a buried A-frame. Static, even when the arms
## of the distant village mill sweep behind its spokes.
const ORIGIN := Vector2(708,604)
const ASH := Color("816165")
const WOOD := Color("ae7d6a")
const COIL := Color("c79870")
const SUN := Color("f1c78d")
const PATINA := Color("647874")
const CLAMP := Color("6b5a62")
const BORE := Color("81565e")
const FORK := Vector2(90,93)
const SIDE := Vector2(200,300)
const INSIDE := Vector2(90,300)

func _draw() -> void:
	rng.seed = 713
	for side in [-1.,1.]:
		_frame(side)
	for side in [-1.,1.]:
		draw_set_transform(Vector2.ZERO,0,Vector2(side,1))
		_rope(Vector2(90,-1),FORK,1.)
		_rope(FORK,INSIDE,.88)
		_rope(FORK,SIDE,.95)
		_fork(side)
	reset()
	_rim()
	_lock()

func _frame(side: float) -> void:
	var run := Vector2(side*164.,169.)
	var n := (run.normalized().orthogonal()*side).normalized()
	var top := run*.04
	var base := run*.97
	stroke(top,run,12.,14.4,ASH)
	stroke(top-n*3.,run-n*3.,8.,9.4,"a57461")
	stroke(top-n*8.,run-n*8.,2.1,3.8,"d39267")
	for i in 15:
		var a: Vector2 = run*r(.36,.81)+n*r(-7,7)
		slash(a,a+run*r(.048,.19),r(.34,1.24),"69465586",-1.1)
	l(base-n*15.,base+n*15.,CLAMP,20.)
	l(base-n*15.,base+n*15.,PATINA,11.)
	l(base-n*9.,base-n*4.,COIL,10.)
	for t in [.53,.62,.89]:
		var at: Vector2 = run*t
		l(at-n*14.,at+n*14.,ASH,6.9)
		l(at-n*12.,at+n*11.,COIL,3.43)
		dot(at,2.25,BORE)
		dot(at-Vector2(.65,.75),1.38,SUN)

func _rope(a: Vector2,b: Vector2,f: float) -> void:
	var dir := (b-a).normalized()
	var n := dir.orthogonal()
	var light := 1.9*n*f
	l(a,b,CLAMP,10.8*f)
	l(a,b,WOOD,8.4*f)
	l(a-light,b-light,COIL,4.3*f)
	l(a-1.5*light,b-1.5*light,SUN,1.27*f)
	var count := ceili(a.distance_to(b)/6.6)
	for i in count:
		var tip := a.lerp(b,(i+.5)/count)
		l(tip-n*3.7*f-dir*1.5,tip+n*3.9*f+dir*1.7,Color(BORE,.84),1.21)
		slash(tip-n*3.4*f,tip+n*1.7*f+dir*2.8,.9*f,SUN,.26)

func _fork(side: float) -> void:
	l(FORK-Vector2(0,13),FORK,CLAMP,14.)
	l(FORK-Vector2(0,10),FORK,COIL,11.)
	for axis in [Vector2.DOWN,(SIDE-FORK).normalized()]:
		l(FORK,FORK+axis*19.,CLAMP,12.8)
		l(FORK,FORK+axis*18.,WOOD,8.4)
		for j in [12.,16.]:
			var pin: Vector2 = FORK+axis*j
			l(pin-axis.orthogonal()*5.3,pin+axis.orthogonal()*5.3,COIL,2.06)
	draw_set_transform(FORK*Vector2(side,1.),0,Vector2(side,1.))
	patch([-9,-10,6,-10,10,-5,11,4,5,10,-5,9,-10,4],CLAMP)
	for j in 4:
		var a := Vector2(-8.,-7.+3.8*j)
		l(a,a+Vector2(17.,3.5),WOOD,3.97)
		l(a,a+Vector2(13.,2.5),COIL,1.54)
	l(Vector2(-4.,9.),Vector2(4.,-9.),ASH,5.3)
	l(Vector2(-5.,9.),Vector2(3.,-9.),COIL,2.1)
	l(Vector2(-1.,0.),Vector2(2.,-8.),SUN,1.3)

func _rim() -> void:
	var o := Vector2.ZERO
	var start := .24
	for j in 8:
		place(0,0,j*PI*.25+start)
		patch([11,-7,28,-5,64,-4,76,-10,81,-9,81,11,73,11,64,6,28,6,12,9],ASH)
		patch([14,-5,31,-3,64,-2,75,-8,77,1,28,2,14,6],WOOD)
		l(Vector2(23,-3),Vector2(71,-3),COIL,1.72)
		l(Vector2(30,2),Vector2(68,2),BORE,.88)
		box(57,-5,5,11,ASH)
		box(58,-4,1.7,7,COIL)
	reset()
	ring(o,78.,ASH,21.)
	ring(o,79.,WOOD,15.)
	ring(o,82.,COIL,6.4)
	ring(o,76.,BORE,1.42)
	draw_arc(o,90.,PI,TAU,64,CLAMP,10.1,true)
	draw_arc(o,90.,PI,TAU,64,COIL,6.26,true)
	draw_arc(o,91.7,PI,TAU,64,SUN,1.75,true)
	for j in 46:
		var a := PI*(1.+(j+.5)/46.)
		var v := Vector2.from_angle(a)
		l(v*87.-v.orthogonal()*2.,v*93.+v.orthogonal(),WOOD,1.54)
	for j in 8:
		var a := j*PI*.25+start
		var center := o+Vector2.from_angle(a)*77.
		draw_arc(o,80.,a+.04,a+.69,18,Color(SUN,.34),1.47,true)
		draw_arc(o,74.,a+.13,a+.61,18,Color(COIL,.45),1.24,true)
		place(0,0,a)
		box(68,-5,20,10,ASH)
		box(70,-3,17,6,PATINA)
		reset()
		dot(center,3.1,BORE)
		dot(center-Vector2(.53,.93),1.95,SUN)
	draw_arc(o,84.,PI-.25,TAU-.77,51,Color(SUN,.89),1.5,true)
	for j in 49:
		var a: float = r(0,TAU)
		draw_arc(o,r(72,83),a,a+r(.014,.17),5,Color(ASH,.34),r(.31,1.37),true)

func _lock() -> void:
	var o := Vector2.ZERO
	# Peened clevis, no glowing centre or loose animated crank.
	dot(o,20.,ASH)
	dot(o,17.6,WOOD)
	ring(o,14.9,COIL,1.77)
	dot(o,11.8,BORE)
	for j in 6:
		var q := Vector2.from_angle(j*TAU/6.)*15.
		dot(q,1.71,ASH)
		dot(q-Vector2(.4,.69),.82,SUN)
	patch([-9,-3,-2,-9,6,-7,10,2,3,9,-6,7],PATINA)
	patch([-9,-3,-2,-9,6,-7,3,-4,-2,-5],COIL)
	l(Vector2(-4,-1),Vector2(5,3),ASH,2.07)
