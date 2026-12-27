extends "res://rooms/plains/p06/visual/paint.gd"
## The hauling rope dips under its own weight. Carriages follow the cable,
## their pennants catching the gust as the cars swing from the hanger.
const Crown = preload("crown.gd")
const Wind = preload("res://rooms/plains/p06/visual/wind.gd")
const Tea = preload("teahouse.gd")
var wash := preload("../causeway_dawn/strokes.gd").new()
var clock := 0.
var view: Rect2
var travel: Vector2

func _draw() -> void:
	var drift := travel*Crown.SHIFT
	if view.intersects(Rect2(Vector2(695,-67)+drift,Vector2(1331,809))):
		for tower: Vector3 in Crown.FLUES:
			var mouth := Vector2(tower.x,tower.y)+drift
			if view.intersects(Rect2(mouth-Vector2(353,157)*tower.z,Vector2(394,184)*tower.z)):
				_smoke(Vector2(tower.x,tower.y),tower.z,1.,drift)
		for j in 3:
			var u := fposmod(clock*.046+j/3.,1.)
			var q := Crown.cable(u)+drift
			if view.grow(88).has_point(q): _trolley(q,u,j)
		var eye := Crown.DOME+Vector2(0,82)+drift
		if view.grow(159).has_point(eye):
			glow(eye,111,"ffdc8b",.16+.1*cos(clock*.81))
			draw_arc(eye,49,clock*.21,clock*.21+.6,17,Color("fff1b578"),2,true)
	if view.grow(146).has_point(Tea.STOVE): _smoke(Tea.STOVE,.78,.58)

func _smoke(at: Vector2,k: float,reach: float,offset := Vector2.ZERO) -> void:
	# Form a continuous, tapering plume before painting the loose edges.
	# Its base stays on the stack. Only released wisps travel with the air.
	var slices := 21
	var path := PackedVector2Array()
	var ages := PackedFloat32Array()
	var tangents := PackedVector2Array()
	var phase := clock*1.67+at.x*.95
	for i in slices+1:
		var u := i/float(slices)
		var f := Wind.field(at.x-67*u,at.y-72*u,clock-u)
		var flow := 253*reach*u*u*(.87+.21*f)
		var surge := (1.-exp(-u*5.6))*76.*reach
		var q := at+offset+k*Vector2(-flow+4.2*sin(13*u-phase)*u,-surge-11*u*cos(8*u-phase*.49))
		path.append(q)
		ages.append(u)
	for i in slices+1:
		var tangent := (path[mini(i+1,slices)]-path[maxi(i-1,0)]).normalized()
		tangents.append(tangent)
	var old_l: Vector2
	var old_r: Vector2
	var old_shade: Color
	var old_sun: Color
	for i in path.size():
		var q := path[i]
		var u := ages[i]
		var n := Vector2.from_angle(PI-.5*PI*(1.-exp(-u*4.4)))
		var width := reach*k*(6.+11.8*u+2.5*cos(17*u-phase))
		var edge := q-n*width
		var trail := q+n*width
		var veil := (1.-smoothstep(.17,1.,u))*(.44+.56*smoothstep(0.,.075,u))
		var shade := Color(Color("eda592"),veil*.21)
		var lit := Color(Color("ffecd3"),veil*.53)
		if i>0:
			wash.face([old_l,edge,trail,old_r],[old_shade,shade,lit,old_sun])
		old_l = edge
		old_r = trail
		old_shade = shade
		old_sun = lit
	wash.finish(self)
	var time := clock*(.16+.037/k)
	for i in 14:
		var u := fposmod(time+i/14.+at.x*.087,1.)
		var j := mini(slices-1,int(u*slices))
		var q := path[j].lerp(path[j+1],u*slices-j)
		var dir := tangents[j].lerp(tangents[j+1],u*slices-j)
		var size := k*(9.+16.*u)
		var alpha := (1.-smoothstep(.18,.99,u))*smoothstep(0.,.07,u)
		place(q.x,q.y,dir.angle())
		var width := 2.15+u*1.66
		var area := Vector2(width,1.99)*size
		draw_texture_rect(halo,Rect2(-area,area*2.),false,Color(Color("ffefda"),.43*alpha))
		var a := Vector2(-.6,-.19)*size
		var b := Vector2(1.68+.53*cos(phase+i),-.35)*size
		slash(a,b,size*.17,Color(Color("ffe8bf"),alpha*.55),size*.22)
		if i%2:
			beam(a,b+Vector2(0,size*.57),size*.13,Color(Color("ffc195"),alpha*.39))
	reset()

func _trolley(at: Vector2,u: float,index: int) -> void:
	var phase := u*21.+clock*1.13+index*.4
	var weight := .72*smoothstep(.015,.12,u)*(1.-smoothstep(.8,.95,u))
	if weight<.005: return
	var world := Crown.cable(u)
	var wind := Wind.field(world.x,world.y,clock)
	var angle := .09+.095*wind+.064*sin(phase)
	var rope := Color(Color("495772"),weight)
	var rivet := Color(Color("ffe19c"),weight)
	var walls := Color(Color("aa6152"),weight)
	place(at.x,at.y,angle)
	dot(Vector2.ZERO,3.9,rope)
	dot(Vector2.ZERO,1.9,rivet)
	l(Vector2.ZERO,Vector2(0,12),rope,2.01)
	l(Vector2(-9,16),Vector2(0,11),rope,1.74)
	l(Vector2(0,11),Vector2(9,16),rope,1.74)
	box(-17,16,34,4,rope)
	box(-14,20,28,17,walls)
	box(-15,33,30,4,rope)
	for k in 3: box(-11+8*k,21,6,8,rivet)
	l(Vector2(-17,16),Vector2(16,16),rivet,1.68)
	l(Vector2(-14,32),Vector2(14,32),rivet,1.24)
	var tip := Vector2(-25.-7.*wind,14.+2.1*sin(3*phase))
	beam(Vector2(-14,17),tip,2.3,walls)
	reset()
