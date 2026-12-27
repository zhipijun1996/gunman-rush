extends "brush.gd"
## The road home turns above a pale bend of the river. The far orchards
## skirt its headwater. The foot of each house disappears into the bank.
func _draw() -> void:
	rng.seed = 138
	_orchard()
	_bend()
	for group: Vector3 in [Vector3(496,435,.31),Vector3(521,440,.24),
			Vector3(773,444,.32),Vector3(156,429,.69),Vector3(240,444,.51),
			Vector3(411,461,.6)]:
		place(group.x,group.y,0,group.z)
		_hamlet()
	reset()
	_hedges()
	haze(Vector2(422,466),Vector2(461,105),Color("ffe3ac4d"))
	haze(Vector2(590,447),Vector2(186,118),Color("ffdd977c"))

func _hill(x: float) -> float:
	return 414.+22*smoothstep(271.,589.,x)-12*cos(x*.011-1.42)+4.*sin(.038*x)

func _orchard() -> void:
	var old: Vector2
	var last: Color
	var fall := Vector2(0,116)
	for j in range(-17,121):
		var x := j*8.
		var q := Vector2(x,_hill(x))
		var warmth := smoothstep(178.,711.,x)
		var c := Color("5a8281").lerp(Color("f4bb8c"),warmth*.9)
		c.a *= 1.-smoothstep(730.,954.,x)
		var low := Color("899698",.0)
		if j>-17:
			strokes.face([old,q,q+fall,old+fall],[last,c,low,low])
			var top := Vector2(0,-14.)
			strokes.face([old+top,q+top,q,old],[Color(last,0),Color(c,0),c,last])
		old = q
		last = c
	strokes.finish(self)
	for k in 1800:
		var x: float = r(-68,917)
		var q := Vector2(x,_hill(x)+r(-2,45))
		var v := Vector2(r(6,35),r(-6,2))
		var hue := Color("6d777e4d") if chance(.53) else Color("ffdc9654")
		hue.a *= (1.-smoothstep(752.,914.,x))*.64
		shaft(q,q+v,r(.4,1.68),hue,r(-2.,2.))
	strokes.finish(self)

func _bend() -> void:
	var rim := Color("ffe3a9")
	var sea := Color("73a6ab")
	var shine := Color("fffac5")
	var shade := Color("6e8891")
	var previous: Vector2
	var extent: Vector2
	for j in range(82):
		var u := j/81.
		var center := Vector2(628.+73.*sin(5.8*u-1.31)-52.*u*u,432.+107.*u)
		var w := Vector2(3.+84.*pow(u,.87)+11.*sin(u*11.),0)
		if j>0:
			var a := previous-extent
			var b := previous+extent
			var c := center+w
			var d := center-w
			var reflection := rim.lerp(sea,.14+u*.75)
			strokes.face([a,b,c,d],[reflection,sea,sea,reflection])
			shaft(a,d,1.15,shine)
			shaft(b,c,1.06,shade)
			for k in 6:
				var x: float = center.x+r(-w.x*.97,w.x*.73)
				var q := Vector2(x,center.y+r(-1.6,0.))
				var lit := exp(-pow((x-661.)/39.,2))
				var color := sea.lerp(shine,.41+lit*.56)
				shaft(q,q+Vector2(r(4,26),r(-.5,.5)),r(.25,1.13),Color(color,r(.23,.96)))
			for k in 6:
				var spot := (d if k%2 else c)+Vector2(r(-1,2),r(-1.1,1.1))
				var v := Vector2(r(3,19)*(-1 if k%2 else 1),r(-5,1))
				var pigment := Color("b378754f") if k%3 else Color("fecc8fc4")
				shaft(spot,spot+v,r(.4,1.36),pigment,.7)
		previous = center
		extent = w
	strokes.finish(self)
	haze(Vector2(646,445),Vector2(92,49),Color("fff2b559"))

func _hamlet() -> void:
	var wall := Color("f5d5a3")
	var shadow := Color("a17a71")
	var oak := Color("556f75")
	var tiles := Color("b56153")
	var brick := Color("84606a")
	for i in 9:
		var h: float = r(18,68)
		var x: float = r(-67,66)
		var tip := Vector2(x+5,-h)
		var foot := Vector2(x+1,12)
		l(tip,foot,"5e7478",1.8)
		var v := Vector2(x+h*.133,-h*.22)
		var a := Vector2(x-h*.116,-h*.37)
		draw_polygon([a,tip,v,foot],[oak,Color("8c967d"),Color("e8b478"),oak])
		for j in 5:
			var q := tip.lerp(v,r(.14,.86))
			slash(q,q+Vector2(r(-7,-3),r(1,5)),1.6,"74907b")
	for j in 3:
		var x := -45.+31.*j
		var y: float = r(-11,5)
		var h: float = r(12,23)
		if j==1 and chance(.5): h += 17
		var base := Vector2(x,y)
		var eve := base+Vector2(0,-h)
		var peak := eve+Vector2(9,-15)
		box(x,y-h,20,h+13,shadow)
		p([eve,peak,eve+Vector2(18,0),base+Vector2(18,13),base+Vector2(1,9)],wall)
		box(x+18,y-h,18,h+15,"b18e80")
		p([peak,peak+Vector2(18,0),eve+Vector2(40,1),eve+Vector2(18,1)],tiles)
		line([eve+Vector2(-3,2),peak,eve+Vector2(20,1)],brick,2.3)
		l(peak,peak+Vector2(19,0),"ffdfa1",1.7)
		box(x+6,y-h,4,7,oak)
		box(x+7,y-6,6,15,brick)
		box(x+24,y-h+5,4,6,shadow)
		l(eve+Vector2(-3,1),peak,"fff2c5",1.1)

func _hedges() -> void:
	for hedge: Vector3 in [Vector3(168,427,83),Vector3(236,444,62),
			Vector3(405,455,63),Vector3(510,440,42),Vector3(780,444,29)]:
		for k in 180:
			var fraction: float = r(-1.,1.)
			var q := Vector2(hedge.x+fraction*hedge.z,hedge.y+7.*fraction+r(-3,19))
			var dark := Color("6080818a")
			var warm := Color("ffc58498")
			var t := 1.-smoothstep(0.,20.,q.y-hedge.y)
			var c := dark.lerp(warm,r(.08,.73)*t)
			c.a *= (1.-fraction*fraction)
			shaft(q,q+Vector2(r(9,31),r(-9,-1)),r(.85,3.2),c,r(-1.5,1.7))
	strokes.finish(self)
