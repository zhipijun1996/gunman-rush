extends "ink.gd"
## Iron-grey impressions of the fans in older strata. Only the folded ribs
## remain in the shale, broken in the same direction as the wall.
func _draw() -> void:
	rng.seed = 2710
	_fan(Vector2(159,1417),-.8,94.)
	_fan(Vector2(78,1449),-.47,47.)
	_fan(Vector2(488,1823),.28,136.)
	_fan(Vector2(543,1894),1.03,57.)
	_fan(Vector2(1267,1525),-.32,106.)
	_fan(Vector2(1367,1474),-1.,85.)
	_fan(Vector2(1225,1961),.78,57.)
	_fan(Vector2(1281,1938),1.03,113.)
	marks.finish(self)

func _fan(at: Vector2,spin: float,radius: float) -> void:
	var flat := Vector2(1.,.74)
	var lit := Color("41677864")
	var sand := Color("6a687d31")
	var ink := Color("060f23bc")
	for j in 21:
		if j==9 or j==15: continue
		var u := j/20.
		var axis := Vector2.from_angle(spin-2.78+u*2.35)*flat
		var curve := axis.orthogonal()*radius
		var size := radius*sin(.27+2.54*u)*rng.randf_range(.89,1.)
		var old := at
		var n := curve*.039
		for k in range(1,12):
			var t := k/11.
			var q := at+axis*t*size+curve*.06*t*t
			var shade := Color(ink,.3+.06*sin(j*.77))
			marks.face([old-n*(t-.09),old+n*(t-.09),q+n*t,q-n*t],
					[shade,sand,lit,shade])
			flick(old-n*t,q-n*t,1.46,Color(ink,.64))
			if k%3==0:
				flick(q-n*t,q+n*t,.91,Color(sand,.21))
			old = q
		for k in 5:
			var edge := old+Vector2(r(-7,6),r(-9.,7))
			flick(edge,edge+Vector2(-r(4.,18.),r(3.,12.)),r(.41,2.5),Color(ink,.43))
	for k in 41:
		var spot := at+Vector2(r(-.82,.84),r(-.58,.18))*radius
		flick(spot,spot+Vector2(-.35,.41)*radius,r(.42,4.),Color(ink,.5))
