extends "res://rooms/plains/p06/visual/paint.gd"
## The inner race and its copper shoes repeat the mill's underside seen
## on the way up. The curved rails sit behind the open, revolving shaft.
const Weather = preload("weather.gd")
const PATINA := Color("476a77")
const SLATE := Color("415065")
const BRASS := Color("cf9667")
const FLAX := Color("ffe2a1")
const WOOD := Color("846064")

func _draw() -> void:
	rng.seed = 226570
	_supports()
	place(Weather.AXLE.x,Weather.AXLE.y)
	var radius := Weather.RADIUS+14.
	draw_arc(Vector2.ZERO,radius-.5,0,TAU,168,SLATE,9.,true)
	for i in 28:
		var a := Vector2.from_angle((i+.004)*TAU/28)
		var b := Vector2.from_angle((i+.996)*TAU/28)
		var body := PATINA.lerp(WOOD,.37+.29*a.x)
		draw_polygon([a*(radius-6),a*(radius+5),b*(radius+5),b*(radius-6)],[SLATE,body,body,SLATE])
		l(a*(radius-6),b*(radius-6),SLATE,1.2)
		l(a*(radius+4),b*(radius+4),FLAX if a.x>.1 else BRASS,2)
		beam(b*(radius+3),a*(radius+3),1.2,WOOD)
		for k in 6:
			var q: Vector2 = a.lerp(b,r(.1,.91))*r(radius-4.,radius+3.)
			slash(q,q+a.orthogonal()*r(-6.,6.),.78,pick(["ffe3bd5e","20265154"]))
		if i%2:
			var j := Vector2.from_angle(i*TAU/28)
			_brace(j*radius,j)
		else:
			l(a*(radius-5),a*(radius+6),BRASS,2)
			dot(a*radius,1.35,FLAX)
	draw_arc(Vector2.ZERO,radius-10,0,TAU,160,BRASS,1.1,true)
	draw_arc(Vector2.ZERO,radius-11,0,TAU,160,SLATE,1.3,true)
	reset()

func _brace(at: Vector2,normal: Vector2) -> void:
	var along := normal.orthogonal()
	var a := at+normal*11.
	var b := at-normal*11.
	p([a,a+along*6,at+along*11,b+along*5,b-along*5,at-along*11,a-along*6],SLATE)
	p([a-normal*2,at+along*9,b+normal*2,at-along*9],WOOD)
	l(a-normal*2,at-along*9,BRASS,2.)
	l(a-normal*2,at+along*8,FLAX,1.4)
	dot(at,6.,BRASS)
	dot(at,4.6,SLATE)
	dot(at,3.,FLAX)
	dot(at-Vector2(.84,-.84),2.3,BRASS)

func _supports() -> void:
	var a := Weather.AXLE
	for side in [-1.,1.]:
		var n := Vector2(side,0)
		var b := a+n*76+Vector2(0,294)
		l(a+n*6,b,SLATE,15)
		l(a+n*6,b,PATINA,11)
		l(a+n*6+Vector2(4,0),b+Vector2(4,0),BRASS,3)
		l(a+n*6+Vector2(6,0),b+Vector2(6,0),FLAX,1.1)
		l(a+n*8,b+n*29,SLATE,2)
		for i in 5:
			var p0 := a.lerp(b,.12+i*.173)
			var p1 := a.lerp(b,.293+i*.173)
			var other := Vector2(2*a.x-p1.x,p1.y)
			l(p0,other,SLATE,3.)
			l(p0+Vector2(2,0),other+Vector2(2,0),BRASS,1.1)
			dot(p0,4,SLATE)
			dot(p0+Vector2(.5,-.75),2.15,BRASS)
	dot(a,44.,SLATE)
	ring(a,41.,BRASS,3.)
	ring(a,39.,FLAX,1.)
