extends "res://rooms/plains/p06/visual/paint.gd"
## Masonry and the open-backed steps are derived from the source
## polygon and one-way ledges. The moving carrier has a separate painter.
var stone := PackedVector2Array()
var lips: Array[Rect2] = []
var stairs: Array[Rect2] = []
var hooks: Array[Vector2] = []

func build(data: Dictionary, lamp: Texture2D) -> void:
	g = data
	halo = lamp
	texture_repeat = TEXTURE_REPEAT_ENABLED
	for raw: Array in data.entities.shed_yard.properties.points:
		stone.append(FixedWorldProvider.point(raw))
	for i in stone.size():
		var a := stone[i-1]
		var b := stone[i]
		if a.y == b.y and b.x > a.x: lips.append(Rect2(a,Vector2(b.x-a.x,1)))
	var gap: Array = data.exits.d011.span
	for side: int in [-1,1]:
		var x: float = gap[0] if side<0 else gap[1]
		var w: float = x if side<0 else data.bounds[2]-x
		for k in range(8,31,7):
			var t := k/32.
			hooks.append(Vector2(x+side*(w*t-6),17+34*t+157*t*t))
	for element in data.entities.values():
		if element.definition_id=="platform.timber":
			stairs.append(FixedWorldProvider.rect(element.properties.rect))

func _draw() -> void:
	rng.seed = 438107
	_eaves()
	var uv := PackedVector2Array()
	for q in stone: uv.append(Vector2(q.x+.27*q.y,q.y-.27*q.x)/727.)
	draw_colored_polygon(stone,Color("dceeff"),uv,ART.basalt)
	for slab in lips:
		_rim(slab)
	_sounding_box()
	for board in stairs:
		_step(board)

func _step(board: Rect2) -> void:
	var w := board.size.x
	var h := board.size.y
	place(board.position.x,board.position.y)
	box(0,0,w,h,DEEP)
	box(1,1,w-2,h-3,"833e3b")
	box(1,1,w-2,4,"da7650")
	box(0,.15,w,1.8,LIGHT)
	box(8,5,w-16,h-7,"183646")
	for j in range(11,int(w)-11,13):
		l(Vector2(j,10),Vector2(j+4,4),"26656a",3)
		beam(Vector2(j+5,4),Vector2(j+1,9),1.45,"f2b06b")
	for x: float in [6,w-6]:
		box(x-5,2,10,h-2,DEEP)
		box(x-4,3,8,h-4,"805047")
		dot(Vector2(x,7),3.5,DEEP)
		dot(Vector2(x,7),2,"eb9d66")
		dot(Vector2(x-.4,6.3),1,LIGHT)
	reset()

func _rim(step: Rect2) -> void:
	var a := step.position
	var w := step.size.x
	place(a.x,a.y)
	for i in range(3,int(w),3):
		var origin := Vector2(i,7)
		var depth: float = r(8,32)+5*sin(i*.14)
		beam(origin,origin+Vector2(-r(0,12),depth),r(2.5,7),pick([TIDE,"194051","23203a","212e45"]))
		beam(origin,origin+Vector2(-r(0,8),depth*.63),r(1.8,5.4),pick([WET,"0d3e43","21495a"]))
	box(0,0,w,11,DEEP)
	box(0,1,w,6,"935246")
	box(0,1,w,2.5,"ed8b65")
	box(0,0,w,1.7,LIGHT)
	box(0,8,w,1.5,"474155")
	var count := ceili(w/26.)
	for i in count:
		var x := w*i/count
		box(x,1.5,1.6,6.5,DEEP)
		box(x+1.7,2,1,4,"ffeaa97c")
		beam(Vector2(x+3,3),Vector2(x+w/count-3,4),1.4,"ffdb9173")
	for i in range(1,int(w)-2,5):
		var base := Vector2(i,1)
		beam(base,base+Vector2(-r(-3,4),r(2,10)),r(.5,1.4),pick(["ff9663","ffdf9c","9e5457"]))
	if step.end.x<1075:
		box(w-10,1,10,53,DEEP)
		box(w-8,2,7,51,"285763")
		box(w-7,2,2,51,"397879")
		box(w-2,2,2,51,"bd6e51")
		for y in [8,45]:
			box(w-11,y-5,11,10,"703e3d")
			dot(Vector2(w-5,y),4,DEEP)
			dot(Vector2(w-5,y),2.1,"ebb985")
			dot(Vector2(w-6,y-1),1.1,LIGHT)
	reset()

func _embossed_arc(center: Vector2, radius: float) -> void:
	place(center.x,center.y)
	dot(Vector2.ZERO,radius+23,"10152ac8")
	for i in range(-6,7):
		var x := i*radius/7.
		var y := -sqrt(radius*radius-x*x)
		var tip := Vector2(x,y)
		draw_polygon([tip,tip+Vector2(11,0),Vector2(x+11,178),Vector2(x,178)],
			[Color("203246ad"),Color("171f37a0"),Color("0b142552"),Color("0d142797")])
		l(tip+Vector2(2,0),Vector2(x+2,178),"3241546e",2.4)
		l(tip+Vector2(13,3),Vector2(x+13,178),"0a1024a4",2.)
	for ring_part in [
		Vector3(radius+26,6,0),Vector3(radius+16,12,1),Vector3(radius,4,0),Vector3(radius-5,2,1)]:
		draw_arc(Vector2.ZERO,ring_part.x,PI*.98,TAU+.06,54,
			Color("132034") if ring_part.z<.5 else Color("273a4c"),ring_part.y,true)
	# Continue the massive jambs into the unseen plinth. Keep them
	# darker than the stone face, including at the bottom of an atlas.
	for direction: int in [-1,1]:
		var x := direction*(radius+15)
		box(x-13,0,26,186,"121c31")
		box(x-6,0,12,186,"233447")
		box(x-4,0,3,186,"2e4552")
		box(x-16,0,32,14,"142239")
		box(x-15,1,30,4,"304456")
		box(x-14,5,28,1.8,"54434b")
		dot(Vector2(x,7),3.5,"171c31")
		dot(Vector2(x-.7,6.5),1.8,"8a5751")
	for j in 35:
		var a := Vector2.from_angle(PI+.22+(PI-.44)*j/34.)
		var b := a.orthogonal()
		var inner := a*(radius+9)
		var outer := a*(radius+23)
		beam(inner,outer,4,"35516783")
		l(inner+b*3,outer+b*4,"111935",2.5)
		l(inner+b*4,outer+b*5,"3b4956",.83)
	for j in range(2,35,5):
		var a := Vector2.from_angle(PI+.22+(PI-.44)*j/34.)*(radius+17)
		dot(a,4.5,"171e36")
		dot(a,3.2,"664448")
		dot(a+Vector2(-.73,-1),1.9,"a4664e")
	reset()

func _sounding_box() -> void:
	# A stone echo chamber directly beneath the brass instrument.
	_embossed_arc(Vector2(425,807),116)
	_embossed_arc(Vector2(854,873),115)
	_embossed_arc(Vector2(48,739),174)
	var shadow := Color("0a1124bd")
	var thin := Color(shadow,0)
	draw_polygon([Vector2(0,541),Vector2(0,917),Vector2(1131,917),Vector2(1131,785)],[thin,shadow,shadow,thin])
	for side: int in [-1,1]:
		var a := Vector2(425,573)
		var end := a+Vector2(67*side,0)
		var lip := end+Vector2(-31*side,20)
		var point := a+Vector2(0,31)
		p([a,end,lip,point],"161d36")
		line([a,end,lip,point],"654148",3)
		l(a,end,"b27252",1.7)
		for i in 4:
			var u := a+Vector2((17+i*12)*side,5)
			var v := u+Vector2(-13*side,18-i*3)
			beam(u,v,5-i*.6,"38505c")
			l(v+Vector2(1,0),u,"704844",1.3)
	var pivot := Vector2(425,587)
	dot(pivot,17,"141930")
	ring(pivot,15,"784347",1.8)
	ring(pivot,10,"b17251",1.5)
	for i in 8:
		var axis := Vector2.from_angle(TAU*i/8)
		beam(pivot+axis*10,pivot+axis*6,1.72,"ad7756")
	dot(pivot,5.5,"875747")
	dot(pivot+Vector2(-1,-1.6),2.3,"e99960")

func _eaves() -> void:
	# The cut in the roof is the width of d011. Braces stay light enough
	# to remain plainly on the far side of a high jump.
	var gap: Array = g.exits.d011.span
	for side: int in [-1,1]:
		var span: float = gap[0] if side<0 else gap[1]
		var width: float = span if side<0 else g.bounds[2]-span
		draw_set_transform(Vector2(span,0),0,Vector2(side,1))
		var lip := PackedVector2Array()
		var top := PackedVector2Array()
		for i in 33:
			var t := i/32.
			var q := Vector2(width*t,5+34*t+157*t*t)
			lip.append(q)
			top.append(q+Vector2(22,-37))
		var mass := PackedVector2Array([Vector2(0,-20)])
		mass.append_array(lip)
		mass.append(Vector2(width+11,222))
		mass.append(Vector2(width+11,-20))
		p(mass,"263047")
		for i in range(1,33):
			var a := lip[i-1]
			var b := lip[i]
			var u := top[i-1]
			var v := top[i]
			draw_polygon([a,b,v,u],[Color("425468"),Color("425468"),Color("19243a"),Color("19243a")])
			if i%3==0:
				l(a,u,"121e335e",3)
				l(a+Vector2(2,0),u+Vector2(2,0),"8a765d61",1)
			if i%4==0:
				var hinge := a.lerp(u,.6)
				dot(hinge,4.4,"34324a")
				dot(hinge,2.4,"a37457")
				dot(hinge-Vector2(1,1.1),1,"ffcb88")
		line(top,"161e36",8)
		line(top,"455060",1.6)
		line(lip,"1b263d",13)
		line(lip,"8d644e",7)
		line(lip,"e5915d",2)
		for k in range(8,31,7):
			var knot := lip[k]
			var socket := knot+Vector2(-6,12)
			l(knot,socket,"293445",10)
			dot(knot,7,"191d35")
			dot(knot,4.7,"a46749")
			dot(knot-Vector2(1.5,1.7),2,"f3c582")
			oval(socket,8,4,"493952")
			oval(socket+Vector2(0,1),6,2.5,"bf8c56")
		p([Vector2(0,-6),Vector2(45,-6),Vector2(30,13),Vector2(6,20),Vector2(0,8)],"222942")
		l(Vector2(0,-5),Vector2(1,10),"fac070",2.2)
		l(Vector2(1,10),Vector2(8,20),"d48a60",2)
		dot(Vector2(11,5),4.4,"835047")
		dot(Vector2(10,4),2.2,"ffd388")
		reset()
