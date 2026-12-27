extends "res://rooms/plains/p06/visual/paint.gd"
## P22 telegraphs, sparks and pressure. All vectors are read from the accepted
## attack or the same motor-local pose that produced the current collision.
const INK := Color("431e35")
const RUST := Color("b53b3e")
const HEAT := Color("ff7138")
const STRAW := Color("ffc061")
const HOT := Color("fff7c3")
const SEA := Color("216071")
const FOAM := Color("91f8dc")
var boss: WindkeeperPressureEncounter
var config: WindkeeperPressureDefinition
var pose: Dictionary
var debris: Array[Dictionary] = []
var field := false

func follow(keeper: WindkeeperPressureEncounter, background: bool, shine: Texture2D) -> void:
	boss = keeper
	config = boss.definition
	field = background
	halo = shine
	if not field: boss.presentation_event.connect(_event)

func _event(row: Dictionary) -> void:
	var at: Vector2 = row.get("point",row.position)
	var ground := true
	var life := .34
	var late := 0.
	match row.event:
		&"windkeeper_stomp_strike", &"windkeeper_platform_impact": pass
		&"windkeeper_support_landed":
			at += Vector2(0,65)
		&"windkeeper_seeds_release":
			ground = false
			life = .19
		&"windkeeper_death_impact":
			at += Vector2(0,65)
			life = .71
			late = boss._death_age
		&"windkeeper_death", &"windkeeper_phase_warning", &"windkeeper_audio_cancel":
			debris.clear()
			return
		_: return
	if debris.size() == 8: debris.pop_front()
	debris.append({"at":at,"born":float(row.age)+late,"life":life,"ground":ground})

func present(frame: Dictionary) -> void:
	pose = frame
	var now := float(pose.fight_age)+float(pose.death_age)
	while not debris.is_empty() and now >= debris.front().born+debris.front().life:
		debris.pop_front()
	visible = pose.mode in [&"gust_warning",&"gust"] if field else (boss.active or not debris.is_empty())
	if visible: queue_redraw()

func _draw() -> void:
	if pose.is_empty(): return
	var t := float(pose.progress)
	if field:
		_streams(t)
		return
	var now := float(pose.fight_age)+float(pose.death_age)
	for chip in debris:
		var origin := to_local(chip.at)
		var age := clampf((now-chip.born)/chip.life,0.,1.)
		_burst(origin,age,chip.ground)
	if not boss.active: return
	match pose.mode:
		&"stomp_warning", &"stomp", &"platform_warning", &"platform": _foot(t)
		&"lunge_warning", &"retreat_warning", &"lunge", &"retreat": _leap(t)
		&"seeds_warning": _aim(pose.seed_origin,t)
		&"sweep_warning", &"sweep": _saber(t)
		&"gust_warning", &"gust":
			var eye := PlainsBossViewPose.windmill_origin(pose)
			if pose.mode == &"gust_warning":
				_aim(eye,t)
			else:
				for volley: float in config.gust_volley_fractions:
					if t >= volley-.18 and t < volley:
						_aim(eye,1.-(volley-t)/.18)
	for shot in boss._projectiles:
		if not is_instance_valid(shot) or shot.spent or not shot is WindkeeperPressureProjectile: continue
		_shell(shot)

func _aim(origin: Vector2, t: float) -> void:
	var dir := origin.direction_to(to_local(boss.locked_target))
	if dir.length_squared()<.01: dir = Vector2(boss.locked_direction,0)
	var q := smoothstep(.02,.74,t)
	var length := 28.+28.*q
	glow(origin,22.+14.*q,HEAT,.18+.48*q)
	for i in [-1,0,1]:
		var axis := dir.rotated(config.seed_spread*i)
		var a := origin+axis*length
		var b := origin+axis*(length+9.+q*3.)
		l(origin+axis*18.,b,Color(RUST,.34+.37*q),1.7)
		slash(a-axis*2.,b+axis*3.,4.4,INK)
		slash(a-axis, b+axis,3.1,HEAT)
		slash(a+axis*2.,b,1.7,HOT)
	var center := dir.angle()
	draw_arc(origin,10.+(1.-q)*8.,center-1.64,center+1.64,19,INK,4.,true)
	draw_arc(origin,10.+(1.-q)*8.,center-1.64,center+1.64,19,STRAW,2.,true)
	dot(origin,3.+q*2.,HOT)

func _shell(shot: WindkeeperPressureProjectile) -> void:
	var center := to_local(shot.global_position)
	var dir := shot.direction
	var radius := shot.radius
	var a := dir.angle()
	var extent := minf(28.,shot._visual_age*shot.speed)
	var n := dir.orthogonal()
	if extent>1.:
		draw_polygon([center+n*radius,center-n*radius,center-dir*extent],
			[Color(RUST,.72),Color(HEAT,.83),Color(HEAT,0)])
	beam(center-dir*2.,center-dir*maxf(2.1,extent),2.8,Color(STRAW,.92))
	# A continuous dark rim keeps the leading edge separate from curl and
	# feather. The centre stays fixed to the projectile's physical radius.
	ring(center,radius+.65,Color("361730"),4.1)
	ring(center,radius,Color("e33b24"),2.75)
	draw_arc(center,radius-.58,a-1.5,a+1.5,14,HOT,1.5,true)

func _foot(t: float) -> void:
	var platform: bool = pose.mode in [&"platform_warning",&"platform"]
	var ready: bool = pose.mode in [&"stomp_warning",&"platform_warning"]
	var foot: Vector2 = pose.feet[pose.foot_index]
	var full := smoothstep(0.,.63,t) if ready else 1.
	var rad := float(pose.strike_radius if platform else pose.foot_radius)
	var floor_point := to_local(boss.locked_target) if platform else Vector2(foot.x,65)
	var edge := foot-Vector2(0,1)
	if ready or t < .55:
		var tip := floor_point-Vector2(0,2)
		if tip.y-edge.y>8:
			var w := rad*.84
			draw_polygon([edge-Vector2(w,0),edge+Vector2(w,0),tip+Vector2(w,0),tip-Vector2(w,0)],
				[Color(HEAT,.0),Color(HEAT,.0),Color(HEAT,.28),Color(HEAT,.28)])
			for sign_x in [-1.,1.]:
				var dx := Vector2(sign_x*w,0)
				l(edge+dx,tip+dx,Color(RUST,.54),1.6)
				l(tip+dx,tip+dx+Vector2(-sign_x*5.,-8),HOT,1.7)
		l(tip-Vector2(rad,0),tip+Vector2(rad,0),INK,4.4)
		l(tip-Vector2(rad,0),tip+Vector2(rad,0),HEAT,2.6)
		if not platform:
			for sign_x in [-1.,1.]:
				if pose.phase<3 and sign_x!=boss.locked_direction: continue
				for n in 2:
					_arrow(tip+Vector2(sign_x*(24.+11.*n+full*6.),-7),Vector2(sign_x,0),5.,HEAT)
	glow(edge-Vector2(0,7),26.,HEAT,.18+.4*full)
	if platform and not ready and t>=.55:
		ring(edge,rad,INK,3.)
		ring(edge,rad,STRAW,1.7)
	else:
		var level := edge-Vector2(0,4.)
		var trim := HEAT.lerp(HOT,full)
		for side in [-1.,1.]:
			var corner := level+Vector2(side*16.,-2)
			line([level,corner,corner-Vector2(3.*side,7)],INK,3.8)
			line([level,corner,corner-Vector2(3.*side,7)],trim,1.9)
		slash(level+Vector2(-17,-16),level+Vector2(17,-16),2.8,INK,1.)
		slash(level+Vector2(-16,-16),level+Vector2(16,-16),1.65,trim,1.)

func _arrow(at: Vector2, u: Vector2, size: float, tone: Color) -> void:
	var p1 := at-u*size+u.orthogonal()*size
	var p2 := at-u*size-u.orthogonal()*size
	line([p1,at,p2],INK,4.2)
	line([p1,at,p2],tone,2.35)

func _leap(t: float) -> void:
	# Traversal and a damaging lunge can share a pose. Use the actual owner
	# mode and the prepared endpoint, never the player's moving position.
	if not boss._hop_active and not boss._hop_prepared: return
	var preparing := not boss._hop_active
	var land := to_local(boss._hop_target)+Vector2(0,65)
	var far_side := signf(boss._hop_target.x-boss._hop_start.x)
	var pounce := boss.mode in [&"lunge_warning",&"lunge"]
	var hue := HEAT if pounce else STRAW
	var q := smoothstep(0.,.78,t) if preparing else 1.
	var edge := land-Vector2(0,3)
	for sign_x in [-1.,1.]:
		var x := edge+Vector2(sign_x*(61.+(1.-q)*11.),0)
		line([x-Vector2(0,9),x,x-Vector2(13.*sign_x,0)],INK,4.)
		line([x-Vector2(0,9),x,x-Vector2(13.*sign_x,0)],hue,2.)
	_landing(edge,hue)
	if preparing:
		var u := Vector2(far_side,-.41).normalized()
		var root := Vector2(far_side*134.,-62)
		for i in 3: _arrow(root+u*(i*13.+q*18.),u,7.,hue if i else HOT)

func _landing(at: Vector2, hue: Color) -> void:
	for j in 5:
		var x := at+Vector2((j-2)*16,0)
		l(x-Vector2(5,0),x+Vector2(5,0),INK,3.4)
		l(x-Vector2(5,0),x+Vector2(5,0),hue,1.6)

func _saber(t: float) -> void:
	var attack: bool = pose.mode == &"sweep"
	var hilt: Vector2 = pose.blade_start
	var tip: Vector2 = pose.blade_end
	var u := hilt.direction_to(tip)
	var n := u.orthogonal()*boss.locked_direction
	var w := float(pose.blade_width)*.5
	var span := smoothstep(.04,.6,t) if not attack else 1.
	var edge := hilt.lerp(tip,.18+span*.82)
	var bevel := edge-u*13.
	var shade := Color(RUST,.82) if not attack else INK
	var lit := STRAW if not attack else HOT
	# Hilt and cutting edge come directly from the active capsule. Its
	# coloured back and bright leading edge indicate the direction of swing.
	if attack:
		l(hilt,tip,shade,w*2.)
		glow(tip,28.,HEAT,.5)
	else:
		l(edge,tip,Color(RUST,.55),1.4)
		for j in 3:
			_arrow(tip-n*(j*10.+1.),-n,4.8,HEAT if j else HOT)
	var hub: Vector2 = pose.blade_hub
	l(hub,hilt,INK,9.)
	l(hub,hilt,SEA,6.)
	l(hub+n,hilt+n,STRAW,1.6)
	dot(hub,6.,INK)
	dot(hub,4.6,STRAW)
	dot(hub,3.,SEA)
	p([hilt+n*w,bevel+n*w,edge+u*4.,bevel-n*w,hilt-n*w],shade)
	draw_polygon([hilt+n*w*.72,bevel+n*w*.72,edge,bevel,hilt],[RUST,HEAT,STRAW,HOT,HEAT])
	draw_polygon([hilt,bevel,edge,bevel-n*w*.55,hilt-n*w*.83],[HEAT,lit,HOT,lit,HOT])
	l(hilt-n*w*.72,bevel-n*w*.6,HOT,1.5)
	l(hilt+n*w*.79,bevel+n*w*.79,HEAT,1.4)
	slash(hilt,bevel,1.4,INK)
	beam(hilt,bevel,.93,STRAW)
	for side in [-1.,1.]:
		var end: Vector2 = hilt+u*6.+n*side*13.
		slash(hilt,end,4.,INK,-side)
		slash(hilt,end,2.3,STRAW,-side)
	dot(hilt,8.,INK)
	dot(hilt,6.,HEAT)
	dot(hilt,3.8,HOT)
	dot(hilt+n*1.3,2.,STRAW)

func _streams(t: float) -> void:
	var field_rect := boss.wind_field_rect()
	var wind := float(boss.locked_direction)
	var blowing: bool = pose.mode == &"gust"
	var reach := field_rect.size.x
	var envelope := minf(1.,t*12.)*minf(1.,(1.-t)*8.) if blowing else smoothstep(0.,.7,t)
	var spread := 1. if blowing else .29+.2*t
	var start := field_rect.position.x if wind>0 else field_rect.end.x
	for i in 6:
		var row_y := field_rect.position.y+field_rect.size.y*(i+.5)/6.
		var lift := 9.+sin(i*3.4)*4.
		var phase := fposmod(float(pose.state_age)*(1.73 if blowing else .84)+i*.311,1.)
		var tail := start+wind*phase*reach*spread
		var front := start+wind*minf(1.,phase+.34)*reach*spread
		var gust := PackedVector2Array()
		for j in 9:
			var f := j/8.
			var y := row_y+lift*sin(f*3.6+i+phase*4.)+3.*sin(f*5.2+i)
			gust.append(Vector2(lerpf(tail,front,f),y))
		var a := sin(phase*PI)*envelope
		line(gust,Color(SEA,a*.4),3.5)
		line(gust,Color(HOT,a*.79),1.55)
		slash(gust[4],gust[8],1.9,Color(FOAM if blowing else STRAW,a),1.3)
		if not blowing and i%2==0 and a>.24:
			_arrow(gust[8],Vector2(wind,0),5.5,STRAW)

func _burst(at: Vector2, t: float, grounded: bool) -> void:
	var u := 1.-(1.-t)*(1.-t)
	var power := 1.-t
	if grounded:
		for side in [-1.,1.]:
			for i in 2:
				var root := at+Vector2(side*u*(43.+14.*i),-4.-i*3.)
				slash(root-Vector2(side*23.*power,0),root+Vector2(side*9.,-4.),2.8*power,Color(HOT,power),2.)
	glow(at,36.+21.*u,STRAW,.51*power)
	var count := 13 if grounded else 8
	for j in count:
		var angle := (j+.37)*PI/count
		var dir := Vector2.from_angle(-angle if grounded else angle*2.)
		var tail := dir*(23.+fposmod(j*13.7,42.))
		var tip := at+tail*u+Vector2(0,36.*t*t if grounded else 0.)
		var a := tip-dir*(11.*power)
		var color := STRAW if j%2 else HOT
		slash(a,tip,maxf(.15,1.75*power),Color(color,power))
