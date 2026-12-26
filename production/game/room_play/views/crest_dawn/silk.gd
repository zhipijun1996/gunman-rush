extends "res://rooms/plains/p06/visual/paint.gd"
## A pair of woven tufts tied into the iron eye. The scarlet pennant
## frays into two free edges. Its root stays fixed even in a reverse gust.
const Weather = preload("weather.gd")
const Strokes = preload("../causeway_dawn/strokes.gd")
const CARDINAL := Color("a54950")
const ROSEWOOD := Color("893350")
const LACE := Color("ffdf9b")
const SHELL := Color("ff9561")
const COAL := Color("472c4a")
var air: Weather
var marks := Strokes.new()

func _draw() -> void:
	var eye := air.jambs[1].position+Vector2(-5,-7)
	_pennant(eye,149.,7.6,0.)
	_pennant(eye+Vector2(0,3),98.,2.3,1.32)
	marks.finish(self)

func _curve(origin: Vector2,size: float,lag: float,u: float) -> Vector2:
	var sample := origin+Vector2(-size*u,0)
	var wind := air.sample(sample)
	var wave := air.gust_clock*2.48-8.87*u+lag
	var crest := (10.*sin(wave)+3.8*sin(1.92*wave+u))*(.12+.88*u)
	var lift := (34.*wind-6.)*u+12.*sin(u*PI)+air.wind*11.*u
	var push := air.press(sample)*.09
	return origin+Vector2(-u*size*(.86+.08*wind-push)+2.7*u*cos(wave),crest-lift+lag*u*8.)

func _pennant(origin: Vector2,size: float,h: float,lag: float) -> void:
	var q := origin
	var prev_upper := origin
	var prev_lower := origin
	var hem := origin
	var old := CARDINAL
	var old_high := LACE
	var old_low := COAL
	var fade := .62 if air.sealed else .93
	for i in range(37):
		var u := i/36.
		var at := _curve(origin,size,lag,u)
		var n := Vector2(0,h)
		var phase := air.gust_clock*2.48-8.87*u+lag
		n *= (.91+.23*sin(phase))*(1.-u*.37)
		var current := Color(ROSEWOOD.lerp(SHELL,.5+.45*cos(phase)),fade)
		var high := Color(current.lerp(LACE,.51),fade)
		var low := Color(current.lerp(COAL,.72),fade)
		var top := at-n
		var bottom := at+n
		var middle := at+Vector2(0,h*.22*sin(phase-.51))
		var fray := smoothstep(.79,1.,u)
		var upper := middle.lerp(top,fray)
		var lower := middle.lerp(bottom,fray*.97)
		if i:
			marks.face([q,top,upper,prev_upper],[old,current,high,old_high])
			marks.face([hem,bottom,lower,prev_lower],[old_low,low,current,old])
			marks.face([q,top,top+Vector2(0,1.04),q+Vector2(0,1.04)],
				[Color(LACE,fade),Color(LACE,fade),current,old])
			if lag==0. and u<.79:
				var a := hem.lerp(prev_lower,.31)
				var b := bottom.lerp(lower,.31)
				marks.face([a,b,b+Vector2(0,.76),a+Vector2(0,.76)],[old_high,high,current,old])
				if i%7==0:
					var flank := Vector2(3.,1.4)
					marks.mark([upper-Vector2(0,3.6),upper+flank,upper+Vector2(0,2.8),upper-flank],high)
		q = top
		prev_upper = upper
		prev_lower = lower
		hem = bottom
		old = current
		old_high = high
		old_low = low
