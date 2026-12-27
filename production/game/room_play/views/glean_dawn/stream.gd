extends "brush.gd"
## The west wind bends the first white turn above each chimney. The plume
## gathers width, rolls once and dissolves before the next puff overtakes it.
const Works := preload("furnaces.gd")

func _draw() -> void:
	for stack: Vector3 in Works.STACKS:
		var q := Vector2(stack.x,stack.y)+travel*CITY_DRIFT
		if not view.intersects(Rect2(q+Vector2(-52,-183)*stack.z,Vector2(309,236)*stack.z)): continue
		var breath := time*.37+stack.x
		var force := gust(q)
		var last := q
		var n := Vector2(3,0)
		var old := Color("fff6d4a3")
		for i in range(1,31):
			var t := i/30.
			var pulse := sin((t-breath)*TAU*1.4)
			var a := q+Vector2((165.+51*force)*pow(t,1.74)+2*sin(t*10.-time*2.)*t,
				-86.*(1.-exp(-6.1*t))+15.*t*sin(t*6.-.8*time+stack.x))*stack.z
			var normal := (last-a).normalized().orthogonal()
			var d := (4.+24.*t+2.2*pulse)*stack.z
			var v := normal*d
			var ink := Color("ffefc9",.53*(1.-t)*(.81+.14*pulse))
			var blank := Color(ink,0.)
			strokes.face([last-n,last,a,a-v],[blank,old,ink,blank])
			strokes.face([last,last+n,a+v,a],[old,blank,blank,ink])
			if i%2:
				shaft(last-n*.53,a-v*.51,.79,Color("fff8cf",.62*(1.-t)),.41)
				haze(a,Vector2(2.4,1.9)*d,Color("fff3de",.16*(1.-t)))
			last = a
			n = v
			old = ink
	strokes.finish(self)
