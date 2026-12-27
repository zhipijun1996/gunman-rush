extends "brush.gd"
## Narrow gas flues and the staggered glass houses behind the flywheel.
const STACKS := [Vector3(1088,297,.59),Vector3(1147,260,.76),
	Vector3(1240,178,1.14),Vector3(1285,205,.96),Vector3(1440,120,1.43)]

func _draw() -> void:
	rng.seed = 503
	for stack: Vector3 in STACKS:
		place(stack.x,stack.y,0,stack.z)
		_flue()
	reset()
	for i in 9:
		var q := Vector2(965+i*75,391.-i*16.+sin(3*i)*15)
		place(q.x,q.y,0,.64+.064*i)
		_shed(Color("87919a"),Color("fbd293"),q.x)
	reset()
	for origin in [Vector2(1032,372),Vector2(1241,305),Vector2(1466,245)]:
		place(origin.x,origin.y)
		_derrick()
	reset()
	for i in 5:
		var q := Vector2(1025+116*i,421.-i*30.)
		place(q.x,q.y)
		_shed(Color("516b7b"),Color("e4ab76"),q.x)
	reset()
	haze(Vector2(1313,515),Vector2(427,272),Color("f6c198ae"))
	haze(Vector2(1080,312),Vector2(207,368),Color("ffda9d57"))

func _flue() -> void:
	var iron := Color("657788")
	var sun := Color("ffc887")
	draw_polygon([Vector2(-10,0),Vector2(10,0),Vector2(17,302),Vector2(-17,302)],
			[iron,Color("4b6477"),Color("566e7e"),Color("d18b6d")])
	p([Vector2(-10,0),Vector2(-6,0),Vector2(-11,302),Vector2(-17,302)],Color(sun,.76))
	for y in [40,88,136]:
		var w: float = 10.+y*.026
		box(-w,y,2*w,13,"ad7563")
		box(-w,y,w,13,"ce9168")
		box(-w,y,4,13,sun)
		box(-w-2,y-3,2*w+4,4,"526778")
		box(-w-2,y-3,4,2,"ffca88")
	box(-12,0,24,16,"3a566d")
	for x in range(-11,11,4):
		box(x,1,1.7,15,iron)
	box(-15,16,30,4,"506176")
	box(-15,0,30,4,iron)
	box(-15,0,18,1.6,"ffcd92")
	glow(Vector2(-6,-1),38,"ffcf98",.69)

func _shed(tint: Color, window: Color, phase: float) -> void:
	var roof := [Vector2.ZERO,Vector2(114,-46),Vector2(114,0),Vector2(119,0),
			Vector2(119,225),Vector2(0,225)]
	p(roof,tint)
	l(Vector2(-3,-1),Vector2(117,-50),Color(tint.darkened(.21)),5)
	l(Vector2(-3,-3),Vector2(117,-52),"ffd191",1.7)
	for j in 6:
		var x := 12.+j*18.
		var y := -x*.404+18.
		var lit := Color(window,.83 if sin(phase+j)>-.24 else .42)
		box(x-7,y,14,73,lit)
		draw_arc(Vector2(x,y),6.5,PI,TAU,12,lit,6.)
		box(x-.7,y-6,1.4,76,tint)
		for k in 3: box(x-8,11+k*21,16,1.3,tint)
		box(x-9,y-7,1.7,156,Color(tint.lightened(.21)))
		box(x-7,84,14,69,Color(window,.4))
	box(0,65,116,8,tint)
	box(0,65,116,2,"c2977b")
	for i in 4:
		var q := Vector2(3.+28.*i,68)
		l(q,q+Vector2(0,140),tint.darkened(.15),4)
		l(q,q+Vector2(21,15),tint,4)

func _derrick() -> void:
	var ink := Color("675f6e9d")
	box(-3,-70,6,151,ink)
	var point := Vector2(-40,-95)
	l(Vector2(0,-53),point,ink,4)
	l(point,Vector2(22,-73),ink,3.1)
	l(point,Vector2(-40,13),ink,1.2)
	l(point,Vector2(-36,13),ink,1.2)
	dot(point,4,ink)
	dot(Vector2(0,-65),7,ink)
	dot(Vector2(0,-65),2.5,"ffc37c")
