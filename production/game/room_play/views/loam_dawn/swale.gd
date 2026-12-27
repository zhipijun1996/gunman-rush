extends "ink.gd"
## The first water beyond the fields. Its far reaches share the valley
## colour, while the near bank disappears under the eaves and the road.
const DRIFT := Vector2(.15,.083)

func _draw() -> void:
	rng.seed = 128
	var old: Vector2
	var width: Vector2
	for i in 180:
		var t := i/109.
		var here := Vector2(1115.-263.*t+113.*sin(8.*t)+96.*smoothstep(.91,1.42,t),410.+207.*t+17.*t*t)
		var w := Vector2(.2+77.*pow(t,1.35),0)
		var sea := Color("6ba3ac").lerp(Color("ffc995"),.67*(1.-t))
		var gleam := Color("fff3b7").lerp(sea,.68)
		var alpha := smoothstep(.0,.15,t)*(1.-smoothstep(1.18,1.50,t))
		sea.a = alpha
		gleam.a = alpha
		if i>0:
			marks.face([old-width,old+width,here+w,here-w],[gleam,sea,sea,gleam])
			flick(old-width,here-w,r(.8,2.1),Color("fff3b7",alpha))
			flick(old+width,here+w,1.72,Color("627f8d",alpha))
			for k in 5:
				var a := here+Vector2(r(-w.x,w.x),r(-1.,1.))
				flick(a,a+Vector2(r(2.,21.),r(-.45,.45)),r(.42,1.34),Color("fff2b8",.47*alpha))
				var left := a.x<here.x
				var edge := (here-w if left else here+w)+Vector2(r(-2.,2.),r(-1.,2.))
				var tip := edge+Vector2(r(4.,27.)*(-1. if left else 1.),r(-6.,.5))
				flick(edge,tip,r(.45,1.38),Color("ffe7aa",alpha*.45) if k%2 else Color("ba7566",alpha*.35))
		old = here
		width = w
	marks.finish(self)
	flare(Vector2(1132,421),Vector2(287,175),Color("ffe2a786"))
