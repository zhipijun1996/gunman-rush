extends "enamel.gd"
## Only contacts, live projectiles and the boss's accepted presentation clock.
## All coordinates below are in yard space, even while the carriage rolls.
var actor: BellstriderEncounter
var state: Dictionary
var rig: Dictionary
var shots: Array[BossProjectile] = []
var events: Array[Dictionary] = []
var pivot: Vector2
var floor_y := 0.0
var age := 0.0
var tuning: BellstriderDefinition

func observe(boss: BellstriderEncounter, sample: Dictionary, volley: Array[BossProjectile],
		bursts: Array[Dictionary], origin: Vector2) -> void:
	actor = boss
	state = sample
	rig = state.rig
	pivot = origin
	tuning = boss.definition
	shots = volley
	events = bursts
	age = rig.fight_age
	floor_y = boss.motor.global_position.y+tuning.collision_offset.y+tuning.collision_size.y*.5
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(actor) or state.is_empty(): return
	if actor.accepts_combat_damage():
		_target()
		match actor.mode:
			&"roll_warning", &"combo_warning":
				_windup(state.warning_progress,false)
			&"ring_warning":
				_windup(state.warning_progress,true)
			&"rings":
				if actor.volley < int(state.group.get("count",1)):
					var beat := 1.0-actor.clock/tuning.ring_interval_seconds
					if beat>.2: _windup((beat-.2)/.8,true)
			&"lob_aim", &"lob_lock":
				_mark(actor.locked_point,actor.mode==&"lob_lock",state.warning_progress)
			&"roll":
				if actor.body_contact_enabled() and not is_zero_approx(actor.motor.velocity.x):
					_charge()
			&"combo_brake", &"combo_turn":
				_return_beat()
			&"phase_transition":
				_vent(state.warning_progress)
	elif state.terminal:
		_silence(float(rig.death_progress))
	elif actor.mode == &"intro" and actor.active:
		var arrive := float(actor.presentation_intro().progress)
		if arrive>.63 and arrive<.88: _dust(pivot,(arrive-.63)/.25)
	for cue in events:
		_burst(cue,age-float(cue.age))
	if not actor.active: return
	for shot in shots:
		if not is_instance_valid(shot) or shot.spent or not shot.is_inside_tree(): continue
		if shot is BellstriderBellProjectile:
			_lob(shot)
		elif shot is BellstriderRingProjectile:
			if shot.local_surface: _shock(shot)
			else: _wave(shot)

func _target() -> void:
	# Four detached braces hug the 30 x 36 vulnerable rectangle. In a crowd
	# the centre remains completely free for the player's own sight line.
	var bell: Transform2D = rig.bell_transform
	bell.origin += pivot
	draw_set_transform_matrix(bell)
	var half: Vector2 = rig.weak_size*.5
	var d := 2.8+.9*sin(age*4.6)+float(rig.bell_flash)*3.3
	for sx: int in [-1,1]:
		for sy: int in [-1,1]:
			var x := half.x+d
			var y := half.y+d-.9
			var corner := [(x-7)*sx,y*sy,(x-4)*sx,y*sy,x*sx,(y-4)*sy,x*sx,(y-9)*sy]
			_line(corner,DEPTH,4.3)
			_line(corner,CYAN,2.5)
			_line([x*sx,(y-7)*sy,x*sx,(y-4)*sy,(x-4)*sx,y*sy],ICE,1.35)

func _wheel_on(side: float) -> Vector2:
	var left: Vector2 = rig.left_wheel.origin
	var right: Vector2 = rig.right_wheel.origin
	return left if (left.x-right.x)*side>0 else right

func _windup(progress: float, wave: bool) -> void:
	var t := clampf(progress,0,1)
	var hot := HEAT.lerp(PEARL,smoothstep(.58,.98,t))
	for side: int in [-1,1]:
		if not wave and side!=actor.direction: continue
		var at := pivot+_wheel_on(side)
		var xform := Transform2D(0,Vector2(side,1),0,at)
		draw_set_transform_matrix(xform)
		var r := BellstriderRigPose.WHEEL_RADIUS+2.5
		_arc(Vector2.ZERO,r,-2.7,-2.7+TAU*t+.02,WARN,4.4)
		_arc(Vector2.ZERO,r,-2.7,-2.7+TAU*t+.02,hot,1.95)
		_halo(Vector2(22,1),Vector2(34,28),EMBER,.38*t)
		if wave:
			# The three circular ribs contract to the two live launch points.
			for i in 3:
				var a := Vector2(21+i*11+(1-t)*26,9)
				var radius := tuning.ring_radius+float(i)*.65
				_arc(a,radius,-1.34,1.34,WARN,5.9)
				_arc(a,radius,-1.34,1.34,EMBER,3.5)
				_arc(a,radius-.7,-1.19,1.19,hot if i==0 else STRAW,1.7)
		else:
			# The wheel ratchet and the directional vanes move into alignment.
			for i in 3:
				var x := 43.0+14*i+32*(1-t)
				var h := 12.0-i*1.8
				_chevron(x,-3,h,hot if i<2 else HEAT)
			if rig.combo and int(rig.combo_index)==0:
				_line([-5,-25,-5,-34,-16,-34],WARN,5)
				_line([-5,-25,-5,-34,-16,-34],STRAW,2)
				_plate([-14,-39,-21,-34,-14,-29],PEARL,WARN,1.55)

func _chevron(x: float, y: float, h: float, tint: Color) -> void:
	_plate([x-11,y-h, x-5,y-h, x+5,y, x-5,y+h, x-11,y+h, x-3,y],EMBER,WARN,2.2)
	_line([x-8,y-h+1,x+1,y,x-8,y+h-1],tint,2.45)

func _return_beat() -> void:
	draw_set_transform(pivot+Vector2(-35*actor.direction,34),0,Vector2(-actor.direction,1))
	_chevron(12,0,8,STRAW)
	_chevron(26,0,8,PEARL)

func _charge() -> void:
	var dir := float(actor.direction)
	var wheel := _wheel_on(dir)
	var speed := minf(1.0,float(rig.speed)/560)
	draw_set_transform(pivot+wheel,0,Vector2(dir,1))
	var r := BellstriderRigPose.WHEEL_RADIUS
	_halo(Vector2(3,0),Vector2(45,39),EMBER,speed*.47)
	_arc(Vector2.ZERO,r-1,-1.42,1.45,WARN,6.1)
	_arc(Vector2.ZERO,r-1,-1.42,1.45,EMBER,4.15)
	_arc(Vector2.ZERO,r-1,-1.12,1.41,PEARL,2.1)
	# Dust stays at the rear while the leading rim keeps its true radius.
	draw_set_transform(Vector2(pivot.x-dir*48,floor_y),0,Vector2(dir,1))
	for i in 9:
		var s := fposmod(float(rig.travel)*dir/84.0+i*.33,1)
		var x := -7-s*82
		var y := -2-sin(s*PI)*(5+i*1.64)
		_line([x,y,x+(1-s)*21,y+1],Color(STRAW if i%2 else BRASS,(1-s)*speed*.84),1.6)
		_oval(x+8,y+1,5+s*10,2+s*3,Color(Color("ffd990"),.24*(1-s)*speed))

func _mark(at: Vector2, locked: bool, t: float) -> void:
	# A bracket is a selected aim point, never an assumed impact. Actual
	# surface waves and their normals come from _lob_impact below.
	var radius := tuning.lob_impact_radius
	var w := 17.0 if locked else 22.0+9.0*(1-t)
	var ink := EMBER if locked else HEAT
	draw_set_transform(at)
	_halo(Vector2(0,-6),Vector2(62,19),ink,.46 if locked else .25)
	for side: int in [-1,1]:
		draw_set_transform(at,0,Vector2(side,1))
		var claw := [w-9,-3, w,-3, w,-12, w-4,-15]
		_line(claw,WARN,5.7)
		_line(claw,ink,3.5)
		_line([w-8,-3,w,-3,w,-9],PEARL,1.55)
		if locked:
			_line([w+4,-3,radius-3,-3,radius,-7],WARN,3.9)
			_line([w+4,-3,radius-3,-3,radius,-7],EMBER,2.0)
			_line([w+5,-3,w+6+t*(radius-w-8),-3],STRAW,1.35)
	draw_set_transform(at)
	if locked:
		_plate([-7,-10,7,-10,0,-2],EMBER,WARN,1.4)
		_line([-4,-9,0,-5,4,-9],PEARL,1.4)
	else:
		_line([-6,-3,6,-3],STRAW,1.65)

func _lob(shot: BellstriderBellProjectile) -> void:
	var r := shot.radius
	var at := shot.global_position
	var t := shot._visual_age
	if shot._shadow_visible:
		var shade := shot._shadow_point
		draw_set_transform(shade)
		var height := clampf((shade.y-at.y)/150.0,.0,1.0)
		_oval(0,-2,r+7*height,3,Color("48182dd9"))
		_oval(0,-3,r+4*height,1.8,EMBER)
		_oval(0,-3,r*(1-height*.7),1.1,STRAW)
	draw_set_transform(Vector2.ZERO)
	var ahead := at
	for i in range(shot._visual_trail.size()-1,-1,-1):
		var p := shot._visual_trail[i]
		var amount := (i+1)/7.0
		draw_line(p,ahead,Color(EMBER,.66*amount),maxf(.4,r*1.18*amount),true)
		draw_line(p,ahead,Color(STRAW,.77*amount),maxf(.4,r*.46*amount),true)
		ahead = p
	draw_set_transform(at,0,Vector2.ONE*r/10)
	_halo(Vector2.ZERO,Vector2.ONE*28,EMBER,.67)
	_disc(Vector2.ZERO,10.6,WARN)
	_arc(Vector2.ZERO,9.5,0,TAU,HEAT,2.2)
	draw_set_transform(at,signf(shot.flight_velocity.x)*t*TAU*1.25,Vector2.ONE*r/10)
	_plate([-9,6,-6,0,-6,-3,-3,-7,3,-7,6,-3,6,0,9,6],EMBER,SEAM,1.3)
	_line([-8,5,8,5],PEARL,2.2)
	_line([-5,-1,-3,-5,3,-5],STRAW,1.5)
	_disc(Vector2(0,7),1.9,STRAW)
	_spark(Vector2(1,0),Vector2(3.6,4),PEARL)

func _wave(shot: BellstriderRingProjectile) -> void:
	var r := shot.radius
	var radius := Vector2.ONE*r/10
	var travel := minf(1.0,shot._visual_age*shot.speed/36.0)
	draw_set_transform(shot.global_position,0,radius*Vector2(signf(shot.direction.x),1))
	_halo(Vector2(-1,0),Vector2(28,22),EMBER,.74)
	_wash([-38*travel-4,7, -9,-4, 6,-7, 8,6, -6,10],Color("fb4a30b2"))
	for i in 3:
		var y := 2+i*4
		var x := -1.0-travel*(25.0+i*4.0)
		_wash([x-3,y-4, 3,y-3, 4,y, -7,y],Color("ffbe57dd"))
	_disc(Vector2.ZERO,10,Color("d1332a"))
	_arc(Vector2.ZERO,9,-1.54,1.58,WARN,4.4)
	_arc(Vector2.ZERO,8.8,-1.5,1.5,HEAT,3.2)
	_arc(Vector2.ZERO,8.5,-1.36,1.33,PEARL,1.95)
	_arc(Vector2(-4,0),8,-1.21,1.2,STRAW,2.1)
	# Hollow centre and tapered leading lip distinguish this travelling
	# crescent from the solid, tumbling copper shell.
	_arc(Vector2(-9,0),8.2,-1.16,1.17,EMBER,3.3)
	_arc(Vector2(-9,0),7.5,-1.05,1.05,STRAW,1.7)

func _shock(shot: BellstriderRingProjectile) -> void:
	var w := shot.radius
	var t := clampf(shot._visual_age/tuning.lob_impact_seconds,0,1)
	var angle := shot.surface_normal.angle()+PI*.5
	draw_set_transform(shot.global_position,angle)
	_halo(Vector2.ZERO,Vector2(w+13,23),EMBER,.7)
	# The whole tangent is hot on frame one. The bright rebound travels
	# within that area and is gone on the same tick as the contact volume.
	for side: int in [-1,1]:
		draw_set_transform(shot.global_position,angle,Vector2(side,1))
		var crest := clampf(3+(w-5)*sin(t*PI*.5),3,w-2)
		var h := 6.0*sin(t*PI)
		_plate([0,-5, w*.16,-1, w*.28,-4, w*.42,-2,w*.69,-5, w*.8,-2, w,-6,
			w-4,3,w*.6,6,w*.35,5,0,7],Color("e13927ca"),WARN,1.5)
		_wash([0,5,w*.3,1,w*.57,4,w*.85,1,w,-6,w-5,4,w*.6,6],HEAT)
		_line([0,-3,w*.16,1,w*.28,-2,w*.42,0,w*.69,-3,w*.8,0,w-1,-5],STRAW,1.35)
		_arc(Vector2(w-9,0),7.8,-1.24,1.03,EMBER,3.4)
		_arc(Vector2(w-9,0),7.6,-1.15,.92,PEARL,1.55)
		_wash([maxf(0,crest-15),4,crest,-h,crest+1,3],PEARL)
		_spark(Vector2(crest,-1),Vector2(4,5.8),PEARL)

func _silence(t: float) -> void:
	# A short corona leaves the broken hanger. Its light goes out before
	# the mast falls. Only the accepted jam and ground impact throw chips.
	if t<.23:
		var lose := t/.23
		var at := pivot+Vector2(rig.bell_transform.origin)
		draw_set_transform(at)
		for i in 6:
			var a := i*TAU/6+lose*.9
			var radius := 14+lose*(32+4*(i%2))
			_arc(Vector2.ZERO,radius,a,a+.75*(1-lose)+.02,Color(ICE,1-lose),2.3-1.7*lose)
			var ray := Vector2.from_angle(a-.6*lose)
			draw_line(ray*radius,ray*(radius+15*(1-lose)),Color(PEARL,1-lose),2,true)
		_halo(Vector2.ZERO,Vector2.ONE*59,ICE,.66*(1-lose))
	if t>.19 and t<.88:
		var q := (t-.19)/.69
		var coupling := pivot+Vector2(rig.body_transform*Vector2(-14,-3))
		draw_set_transform(coupling)
		for i in 6:
			var s := clampf((q-i*.066)/.65,0,1)
			if s<=0 or s>=1: continue
			var drift := 5.0+sin(i*2.7)*10+s*20
			var at := Vector2(drift,-s*(55+i*5))
			_halo(at,Vector2(17+13*s,13+11*s),Color("adc8c6"),.4*sin(s*PI))
			_arc(at,4+7*s,3.0+s,5.4+s,Color(PEARL,.38*sin(s*PI)),1.1)

func _dust(at: Vector2,t: float) -> void:
	if t<0 or t>=1: return
	draw_set_transform(Vector2(at.x,floor_y))
	for i in 12:
		var side := -1 if i%2==0 else 1
		var x := side*(38+t*(25+i*4))
		var h := 3+i%4*2
		var y := -h*.63-sin(t*PI)*h
		_oval(x,y,6+11*t,h,Color(Color("cca378"),(1-t)*.45))
		_line([x,y-h,x+side*(6+5*t),y-h-2],Color(STRAW,(1-t)*.67),1.1)

func _vent(t: float) -> void:
	var s := clampf((t-.17)/.78,0,1)
	if s<=0 or s>=1: return
	for side: int in [-1,1]:
		draw_set_transform(pivot+Vector2(32*side,-6),0,Vector2(side,1))
		for i in 5:
			var x := i*2+s*(4+i*4)
			var y := -s*(16+4*i)
			_oval(x,y,3+6*s,7+8*s,Color(PEARL,.24*sin(s*PI)))
			_line([x,y,x+4,y-9],Color(HEAT,sin(s*PI)),1.4)

func _chips(at: Vector2, t: float, tint: Color, span: float, angle := 0.0) -> void:
	if t<0 or t>=1: return
	draw_set_transform(at,angle)
	for i in 9:
		var dir := Vector2.from_angle(-PI+.25+.33*i)
		var start := dir*(3+t*span*(.73+.45*sin(i*2.3)))+Vector2.DOWN*t*t*span*.58
		draw_line(start,start+dir*(1-t)*8,Color(tint,1-t),2-i%3*.38,true)

func _burst(cue: Dictionary, dt: float) -> void:
	if dt<0: return
	match StringName(cue.event):
		&"bellstrider_bell_hit":
			_chips(cue.point,dt/.25,ICE,41)
			if dt<.21:
				draw_set_transform(cue.point)
				var t := dt/.21
				for a: float in [.34, PI+.34]:
					_arc(Vector2.ZERO,14+16*t,a,a+1.42,Color(ICE,.94*(1-t)),2.4*(1-t)+.6)
		&"bellstrider_armour_hit":
			_chips(cue.point,dt/.24,BRASS,25)
		&"bellstrider_lob_impact":
			_chips(cue.point,dt/.32,STRAW,40,cue.normal.angle()+PI*.5)
		&"bellstrider_lob_release":
			if dt<.18:
				var t := dt/.18
				draw_set_transform(cue.origin)
				_halo(Vector2.ZERO,Vector2(42,42),HEAT,.8*(1-t))
				_arc(Vector2.ZERO,9+t*17,-PI,PI,Color(PEARL,1-t),2.1)
				_spark(Vector2.ZERO,Vector2(14,21)*(1-t),PEARL)
		&"bellstrider_ring_strike":
			if dt<.23:
				var t := dt/.23
				draw_set_transform(cue.point)
				_halo(Vector2(0,-5),Vector2(80,17),EMBER,.75*(1-t))
				_oval(0,-4,32+38*t,4*(1-t),Color(PEARL,1-t))
		&"bellstrider_roll_start", &"bellstrider_brake":
			if state.group.get("kind",&"")==&"roll":
				_dust(cue.position,dt/.41)
		&"bellstrider_death_jam":
			_chips(cue.position,dt/.56,BRASS,65)
			_fragments(cue.position,dt/.64)
		&"bellstrider_death_impact":
			_dust(cue.position,dt/.63)
			_chips(cue.position+Vector2(0,48),dt/.54,STRAW,89)
			_fragments(cue.position+Vector2(30*cue.direction,32),dt/.64)

func _fragments(at: Vector2,t: float) -> void:
	if t<0 or t>=1: return
	for i in 7:
		var side := -1 if i%2 else 1
		var lower := floor_y-at.y
		var arc := (155+i*15)*t*(t-1)
		var here := at+Vector2(side*(6+i*11)*t,lower*t+arc)
		var strength := 1.0-smoothstep(.61,1,t)
		draw_set_transform(here,side*t*(7+i))
		if i%3:
			_plate([-3,-2,1,-3,5,0,-2,2],Color(BRASS,strength),Color(SEAM,strength),1.2)
			_line([-3,-2,1,-3,3,-1],Color(PEARL,strength),1.1)
		else:
			_arc(Vector2.ZERO,3.5,.2,5.5,Color(TARNISH,strength),2.1)
			_arc(Vector2.ZERO,3,.2,3.0,Color(STRAW,strength),1.1)
