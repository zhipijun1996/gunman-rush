extends "brush.gd"
## Two quiet saddles catch the last haze. Strokes follow the forks in
## the ridge and the prevailing wind, with their brightest ends at the crown.
const SHIFT := Vector2(.31,.153)

func _draw() -> void:
	rng.seed = 740
	_ridge(0)
	_ridge(1)
	haze(Vector2(681,427),Vector2(371,211),Color("ffe9ae6c"))

func _height(x: float, i: int) -> float:
	var a := 324.+83.*smoothstep(155.,613.,x)+22.*sin(x*.013)
	if i==1: a = 364.+86.*smoothstep(150.,560.,x)-26.*sin(.010*x-.6)
	a -= (111.-34*i)*smoothstep(740.,1240.,x)
	return a+1.3*sin(x*.067)+.8*sin(x*.13)+5.2*cos(x*.027)

func _ridge(i: int) -> void:
	var fog := Color("ffdfad")
	var base := Color("8d7999") if i==0 else Color("43768b")
	var low := Color("f9cda7") if i==0 else Color("bdb1a0")
	var old: Vector2
	var last: Color
	var down := Vector2(0,173)
	for j in range(-30,220):
		var x := j*8.
		var q := Vector2(x,_height(x,i))
		var c := base.lerp(fog,clampf(.13+.66*exp(-pow((SUN.x-q.x)/235.,2))-.08*i,0.,.93))
		if j>-30:
			strokes.face([old,q,q+down,old+down],[last,c,low,low])
			var top := Vector2(0,-5)
			strokes.face([old+top,q+top,q,old],[Color(last,0.),Color(c,0.),c,last])
		old = q
		last = c
	strokes.finish(self)
	for j in range(-26,186):
		var x := j*9.
		var q := Vector2(x,_height(x,i))
		var delta := Vector2(1.,(_height(x+12,i)-q.y)/12.)
		var lit := exp(-pow((q.x-664.)/438.,2))
		shaft(q-delta*11,q+delta*r(12,29),1.31,Color("ffeca7",.17+.29*lit),.77)
		for k in 27:
			var v: Vector2 = delta*r(12,62)+Vector2(0,r(-5,3))
			var gap := pow(r(0.,1.),1.6)*104.
			var spot := q+Vector2(r(-7,8),gap)
			var color := Color("fff0af") if k%3 else base
			var opacity: float = r(.017,.095)+(.11 if gap<9 else .0)
			shaft(spot,spot+v,r(.44,2.5),Color(color,opacity),r(-2.,2.))
	strokes.finish(self)
