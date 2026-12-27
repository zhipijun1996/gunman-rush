extends "pigment.gd"
## The gills catch the travelling pressure pulse and beads of dew drip from
## their very ends. The outline and the entire landing surface remain rigid.
const Cap := preload("profile.gd")
const Touches := preload("contact.gd")
const LIT := Color("d8ffea")
var contact: Touches
var caps: Array[Cap]

func _draw() -> void:
	for cap in caps:
		if not view.intersects(cap.bounds.grow(28.)): continue
		_dew(cap)
		_echo(cap)
		if cap.heat>.9: _wheat(cap)
	marks.finish(self)

func _dew(cap: Cap) -> void:
	for i in 5:
		var u := (.16+i+.46*sin(i*7.+cap.neck.y))/5.
		u = clampf(u,.08,.92)
		var phase := time*(1.16+.25*cos(i*7.12))+u*14.+cap.neck.x
		var hook := cap.lower(u)-Vector2(0,2.)
		var q := hook+Vector2(sin(phase)*1.24,4.5+1.2*cos(phase)+i%3*1.74)
		var tint := Color("65cfc8",.67)
		thread(hook,q,.84,.36,tint)
		flick(q+Vector2(0,1.57),q-Vector2(0,2.51),1.18,LIT)
		light(q,Vector2.ONE*8.,Color("76ffe9",.27+.14*cos(phase)))

func _echo(cap: Cap) -> void:
	var waves: Array[Touches.Touch] = []
	for tap in contact.touches:
		if absf(tap.point.y-cap.rim[0].y)<1.5 and tap.age<.74:
			waves.append(tap)
	for j in range(1,cap.count,2):
		var u := cap.fringe[j]
		var a := cap.fold(u,.24)
		var b := cap.fold(u,.72)
		var age := time*1.54-u*8.69+cap.neck.x
		var strength := .16+.116*cos(age)
		for tap in waves:
			var dist := absf(tap.point.x-a.x)
			var phase := (tap.age-.026-dist*.00143)/.32
			if phase<0. or phase>1.: continue
			strength += tap.power*sin(phase*PI)*(1.-smoothstep(70.,186.,dist))
		var q := a.lerp(b,.45+.29*cos(age))
		light(q,Vector2(19.,12.)+Vector2(26.,18.)*strength,Color("50f7e2",strength*.36))
		flick(a,b,.82+strength*.65,Color(LIT,minf(.88,strength)),.54)

func _wheat(cap: Cap) -> void:
	# The last few bent seed heads still share the turf's wind.
	for i in 31:
		var u := [.123,.298,.864][i%3] as float
		var root := cap.top(u+.081*sin(i*2.4))
		var h := 7.1+3.9*cos(i*9.3)+1.7*sin(i*4.2)
		if is_instance_valid(contact.hero):
			h *= .21+.79*smoothstep(19.,44.,root.distance_to(to_local(contact.hero.global_position)))
		var wind := .72+.28*sin(3.1*time-root.x*.034)
		var tip := root+Vector2(h*(wind+.32*sin(i*5.3)),h*(.26*wind-1.))
		flick(root,tip,1.16,Color("aa6759"),.8)
		thread(root,tip,.44,.12,Color("f1ae75"))
		if h>7.:
			flick(tip,tip+Vector2(4.7,-1.1),1.06,Color("ffecaf"),.2)
