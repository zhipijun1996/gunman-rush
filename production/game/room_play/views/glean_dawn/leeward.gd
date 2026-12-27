extends "brush.gd"
## What can be seen of the same draught at arm's length. Seed heads stay
## on the five surveyed lips and yield under the returning player's boots.
const TREE := preload("bough.gd")
const SUNLIT := Color("ffedac")
const SALMON := Color("f48776")
const PETAL := Color("fa5360")
const GREEN := Color("215562")
const MIRROR := Color("5a9991")
var hero: PlayerMotor
var axle: Node2D
var patrols: Array[EnemyActor] = []
var banks: Array[Rect2]
var stems: Array[Vector4] = []
var drift: Array[Vector4] = []

func build(shore: Node2D) -> void:
	rng.seed = 445
	banks = shore.foot
	for edge in banks:
		if edge==shore.apron: continue
		var x := edge.position.x+6.
		while x<edge.end.x-4:
			var spring := .5+.5*sin(.075*x+.98*cos(.122*x))
			var height: float = r(4,11)+spring*spring*r(2.,17.)
			if edge.size.x<115.: height *= .47
			height *= .29+.71*smoothstep(1.,38.,minf(edge.end.x-x,x-edge.position.x))
			stems.append(Vector4(x,edge.position.y+.9,height,r(0.,1.)))
			x += r(3.,7.)
	for j in 145:
		drift.append(Vector4(r(-110,1680),r(137,588),r(25,81),r(1.,4.8)))

func _draw() -> void:
	var feet := hero.position+Vector2(0,18) if hero else Vector2.INF
	_pendants()
	_bloom(feet)
	_straw(feet)
	_spoke_shadows()
	_gleam()
	if hero and hero.is_on_floor():
		haze(feet+Vector2(5,.9),Vector2(25,4),Color("1f213dc8"))
		oval(feet,10.3,1.48,"28162f99")

func _pendants() -> void:
	if view.position.x>330 or view.position.y>460: return
	for twig: Vector3 in TREE.TIPS:
		var q := Vector2(twig.x,twig.y)
		var f := gust(q)
		var last := q
		for i in range(1,12):
			var u := i/11.
			var flutter := sin(i*.43-time*3.6+twig.x)
			var tip := q+Vector2(u*u*(.22+.47*f+.066*flutter)+.061*sin(twig.x+u*6.)*u,
					u*(1.-.17*f))*twig.z
			var side := (tip-last).normalized().orthogonal()
			var s := 1.31-.7*u
			strokes.mark([last-side*s,last+side*s,tip+side*s,tip-side*s],Color("19233b"))
			var v := Vector2.from_angle(.84+.57*(1 if i%2 else -1)-.48*f+.14*flutter)*(.4+1.-u)*14.
			var ink := GREEN.lerp(MIRROR,u*.52)
			if i%2 or u<.5:
				shaft(tip,tip+v,3.7-1.2*u,ink,1.2)
				shaft(tip,tip+v*.87,1.3,Color("619289a4"),1.8)
				shaft(tip,tip+v.rotated(.87)*.79,2.43,GREEN,1.3)
			if i==11 or (i==7 and twig.z>56.):
				var bell := tip+Vector2(3.6+4.1*f,9.-2*f)
				var n := (bell-tip).normalized().orthogonal()
				strokes.mark([tip,bell+4.6*n,bell+Vector2(1.5,-2.),bell-4.6*n],PETAL)
				strokes.mark([tip,bell+4.6*n,bell],SALMON)
				shaft(bell-4.6*n,bell+4.6*n,1.02,SUNLIT,1.66)
				shaft(bell,bell+Vector2(1.5,5.),1.27,SUNLIT)
				haze(bell,Vector2(18,18),Color("ffb45757"))
			last = tip
	strokes.finish(self)

func _bloom(feet: Vector2) -> void:
	var clip := view.grow(47)
	var insects := PackedVector2Array()
	for actor in patrols:
		if is_instance_valid(actor) and is_instance_valid(actor.motor) and not actor.health.terminal:
			insects.append(to_local(actor.motor.global_position)+Vector2(0,actor.definition.collision_size.y*.5))
	for s in stems:
		var q := Vector2(s.x,s.y)
		if not clip.has_point(q): continue
		var f := gust(q)
		var h := s.z*lerpf(.08,1.,smoothstep(9.,41.,feet.distance_to(q)))
		for insect in insects:
			h *= lerpf(.33,1.,smoothstep(12.,47.,insect.distance_to(q)))
		if h<2.: continue
		var t := time*4.1+.085*s.x+1.23*s.w
		var v := Vector2(.33+.83*f+.097*sin(t),-.98+.44*f)*h
		var tip := q+v
		var mid := q+Vector2(.37*v.x,.64*v.y)
		var side := Vector2(1.8,0)
		var ink := GREEN.lerp(MIRROR,s.w*.8)
		strokes.mark([q-side,mid-side*.44,tip,q+side*.7],ink)
		shaft(q+side*.31,tip,.51,Color("95ba898a"),-.79)
		var head := Vector2(.49+.19*f,-.27+.19*f+.086*sin(t-.54))*h
		var tint := PETAL.lerp(SALMON,s.w).lerp(SUNLIT,.17+.83*f*f)
		shaft(tip,tip+head,h*.137,tint,-.61)
		if h>13.:
			shaft(tip,tip+head*1.32,h*.043,SUNLIT,-1.47)
			shaft(tip,tip+head*.75+Vector2(2,2),h*.071,SALMON,.11)
			if f>.74: haze(tip,Vector2(18,15),Color("ffdc8c",.77*(f-.74)))
	strokes.finish(self)

func _straw(feet: Vector2) -> void:
	for j in drift.size():
		var m := drift[j]
		var x := fposmod(m.x+(m.z*time)+13.*sin(.97*time+j),1790.)-134.
		var a := Vector2(x,m.y+15.*sin(1.37*time+j)+11.*cos(time*.59+3.*j))
		a += travel*(.21 if j%7 else -.11)
		if not view.grow(23).has_point(a): continue
		if a.y>510 and a.x>968: continue
		var f := gust(a)
		var t := m.w*time*1.32+7.*j
		var size := m.w*(1.6 if j%7==0 else .91)
		var v := Vector2(1.+1.03*f,-.14+.81*sin(t))*size
		var c := SUNLIT if j%5 else PETAL
		var fade := (.47+.28*cos(t)+.22*f)*smoothstep(23.,65.,a.distance_to(feet))
		shaft(a,a+v,size*(.14+.15*absf(sin(t))),Color(c,fade),.37)
		if j%9==0: haze(a,Vector2(14,13),Color(SUNLIT,.4*fade))
	strokes.finish(self)

func _gleam() -> void:
	for edge in banks:
		if not view.grow(87).intersects(edge): continue
		var n := ceili(edge.size.x/159.)
		for k in n:
			var u := (k+.5+.34*sin(1.31*time+k+edge.position.x))/n
			var q := edge.position+Vector2(edge.size.x*u,1)
			if not view.grow(110).has_point(q): continue
			var f := gust(q)
			haze(q,Vector2(80,34),Color("ffae63",.29*f))
			haze(q,Vector2(44,5.8),Color("fff7d7",.62*f))

# Read the actual rotor transform. Project only onto the copper strip, far
# enough east of the wheel for the low sun to clear the top of the rail.
func _spoke_shadows() -> void:
	var runway: Rect2 = banks.back()
	if not view.grow(25).intersects(runway) or not axle or not axle.is_visible_in_tree(): return
	var center := to_local(axle.global_position)+Vector2(75,37)
	var angle := axle.rotation
	var last: Color
	var prev: Vector2
	var edge := Vector2(13,19)
	var transparent := Color("18204300")
	var start := maxf(runway.position.x,center.x-226.)
	for i in 76:
		var q := Vector2(start+i*6.,runway.position.y)
		if q.x+edge.x>runway.end.x: break
		var offset := q-center
		var radius := offset.length()
		var direction := offset.angle()-angle
		var rib := absf(sin(wrapf(direction,-PI/8.,PI/8.)))*radius
		var casting := 1.-smoothstep(7.,24.,rib)
		var rim := smoothstep(149.,163.,radius)*(1.-smoothstep(189.,202.,radius))
		var tooth := (1.-smoothstep(.49,.97,absf(sin(16*direction))))*(1.-smoothstep(205.,216.,radius))
		var occlusion := maxf(casting*(1.-smoothstep(156.,168.,radius)),maxf(rim,tooth*smoothstep(185.,197.,radius)))
		var tint := Color("273555",.35*occlusion)
		if i: strokes.face([prev,q,q+edge,prev+edge],[last,tint,transparent,transparent])
		prev = q
		last = tint
	strokes.finish(self)
