extends "vista.gd"
## The millrace narrows into the throat of a cistern. The fields outside
## survive as a soft reflection through a deep sequence of vaulted ribs.
func landscape() -> void:
	sun = Vector2(g.wells[0][1],0)
	wash(Rect2(-36,-36,1272,1230),Color("93d3c9"),Color("3b5877"))
	field(2,Vector2(-390,14),Vector2(.88,1.88),Color("acbbb9a0"))
	field(4,Vector2(-740,461),Vector2(.97,1.62),Color("689fab8e"))
	wash(Rect2(-30,52,1260,1120),Color("42677712"),Color("142844b4"))
	var retreat := travel*Vector2(.21,.16)
	for i in 4:
		var center := Vector2(593,573)+retreat*(1.-.25*i)
		_arch(center,Vector2(167+135*i,181+77*i),.10+i*.052)
	for pillar in [Vector2(386,190),Vector2(813,162),Vector2(134,341),Vector2(1093,310)]:
		var a: Vector2 = pillar+retreat*.4
		box(a.x-14,a.y,28,1100,"1d3c532f")
		box(a.x-9,a.y,4,1100,"8ab7ab49")
		for i in 5:
			var b := a+Vector2(-29,161*i)
			box(b.x,b.y,58,18,"25475652")
			box(b.x,b.y,58,2,"caeac24a")
	# Direct illumination through the physical neck; never imply an
	# opening wider than the solids. Each band fades well above the pot.
	var throat: float = g.wells[0][3]
	for i in 18:
		var u := (i+.5)/18.
		var a := sun+Vector2(lerpf(-throat,throat,u),0)
		var b := a+Vector2((u-.5)*743+18*sin(clock*.45+i),834+116*cos(i*.43))
		var lit := Color(Color("fff4bf"),.116+.041*sin(i*3.+clock*.7))
		var dim := Color(lit,0)
		draw_polygon([a,a+Vector2(8,0),b+Vector2(78,0),b],[lit,lit,dim,dim])
	glow(sun+Vector2(0,58),271,"d5ffcc",.46)
	glow(Vector2(334,523),358,"facd96",.25)
	glow(Vector2(194,1105),303,"a6d7cf",.41)
	_drops()

func _arch(at: Vector2,radius: Vector2,opacity: float) -> void:
	var a: Vector2
	var b: Vector2
	for direction in [-1,1]:
		var pillar := Vector2(at.x+direction*radius.x-(37 if direction<0 else 0),at.y-1)
		wash(Rect2(pillar,Vector2(37,291)),fade("223a4e",opacity),fade("223a4e",0))
	for i in 35:
		var n := Vector2.from_angle(PI+PI*i/34.)
		var u := at+n*radius
		var v := u+n*37
		if i:
			p([a,b,v,u],fade("223a4e",opacity))
			l(a,u,fade("c6d9b8",opacity),2)
			l(v,u,fade("18334a",opacity),2)
			l(v,b,fade("143147",opacity+.05),4)
			if i%3==1: dot(u.lerp(v,.5),3,fade("f7cc98",opacity))
		a = u
		b = v

func _drops() -> void:
	for i in 23:
		var x := 35+fposmod(i*473.,1135.)
		var y := fposmod(i*175.+clock*(32+i%5*17),939.)
		var drop := Vector2(x,y)
		var f := .24+.1*sin(i+2*clock)
		slash(drop,drop-Vector2(0,16),1.3,fade("b6ece1",f))
		for j in 3:
			var a := Vector2(fposmod(x+j*264,1150.),815+fposmod(i*77.+j*133,334.))
			var u := fposmod(i*.87+j*.75+clock*.4,1.)
			draw_set_transform(a,0,Vector2(1,.13))
			ring(Vector2.ZERO,4+u*31,fade("d2ffdf",.3*sin(PI*u)),4.8)
			reset()
