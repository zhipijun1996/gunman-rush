extends "ink.gd"
## The last sheaves on the way down gradually turn into fine damp sedge.
var sills: Array[Rect2]
var hero: PlayerMotor
var insects: Array[EnemyActor] = []

func _draw() -> void:
	var occupied := PackedVector2Array()
	if is_instance_valid(hero): occupied.append(to_local(hero.global_position))
	for visitor in insects:
		if is_instance_valid(visitor) and is_instance_valid(visitor.motor) and visitor.motor.is_visible_in_tree():
			occupied.append(to_local(visitor.motor.global_position))
	var frame := view.grow(40)
	for sill in sills:
		if not frame.intersects(sill): continue
		var chill := smoothstep(898.,1956.,sill.position.y)
		var half := sill.get_center()
		var glow_color := Color("ffba69").lerp(Color("f6b3d8"),chill)
		var n := maxi(1,ceili(sill.size.x/187.))
		for j in n:
			var t := .47+.39*sin(time*1.1+half.y+.035*sill.position.x+j*3.)
			var a := sill.position+Vector2(sill.size.x*(j+t)/n,1.)
			var flash := gust(a)
			flare(a,Vector2(83.,44.),Color(glow_color,.07+.2*flash))
			flare(a,Vector2(41.,5.),Color("fff2b5",.31+.44*flash))
		_reeds(sill,occupied,chill)
	marks.finish(self)

func _reeds(sill: Rect2, occupied: PackedVector2Array, chill: float) -> void:
	var base := Color("133347").lerp(Color("2f2d52"),chill)
	var dark := Color("195560").lerp(Color("545078"),chill)
	var reed := Color("94a478").lerp(Color("67a0a5"),chill)
	var ear := Color("e65d71").lerp(Color("bd86c9"),chill)
	var light := Color("ffdb8c").lerp(Color("ffe3b2"),chill)
	var first := maxi(1,ceili((view.position.x-sill.position.x-29.)/5.))
	var last := mini(floori((sill.size.x-3)/5.),ceili((view.end.x-sill.position.x+19.)/5.))
	for i in range(first,last+1):
		var at := sill.position+Vector2(i*5.+1.6*sin(i*7.63),1.)
		var distance := minf(at.x-sill.position.x,sill.end.x-at.x)
		var shade := minf(1.,smoothstep(3.,22.,distance))
		if shade<.01: continue
		for actor in occupied:
			if absf(actor.y+17-at.y)<25.:
				shade *= .11+.89*smoothstep(6.,35.,absf(actor.x-at.x))
		var u := gust(at)
		var density := sin(i*.345+sill.position.y)+.58*sin(i*.582+at.y*.14)+.33*sin(i*.116+at.y)
		var q := smoothstep(-1.32,1.44,density)
		var strength := (1.-.64*chill)*shade
		var h := (5.+q*(12.+7.*sin(i*4.62)))*strength
		var v := Vector2(h*(.31+.78*u+.21*sin(i*1.93)),-h*(1.-.27*u))
		var tip := at+v
		var elbow := tip.lerp(at,.48)+Vector2(-h*.14,-1.)
		var leaf := Color(dark.lerp(reed,q*.37+.19*u),.95)
		marks.face([at-Vector2(2.4,0),elbow-Vector2(2,0),tip,at+Vector2(1.1,0)],
				[base,dark,leaf,dark])
		flick(at+Vector2(1,0),tip+Vector2(3.,4.),1.4,dark,-.7)
		if i%4 and h>8:
			var shaft := tip+Vector2(6.+3.*u,-2.*q)
			var color := ear.lerp(light,.26+.36*u+.32*sin(i*.41))
			flick(tip,shaft,.86+q*.66,color,.33)
			flick(tip+Vector2(.5,-.3),shaft+Vector2(5,-1.),.54,Color(light,.87))
		if i%3==0:
			var start := at+Vector2(2,-3)
			flick(start,start+Vector2(4+u*3.,-2.2),.67,Color(light,.94))
