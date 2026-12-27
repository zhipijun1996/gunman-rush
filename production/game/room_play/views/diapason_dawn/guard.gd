extends "../patrol_dawn/enamel.gd"
## The shared P11 actor already draws its ricochet, open belly, takeoff,
## hit flash and scales. Add only the workshop's split brass guard.
const Study := preload("../p18.gd")
const Wave := preload("res://game/combat/weapons/presentation/tide_wave_visual.gd")
var study: Study

func _draw() -> void:
	var hopper := study.hopper
	var attack := hopper.attack_behavior
	if not hopper.health.terminal and attack.state!=&"attack":
		var y := -3.
		if attack.state==&"telegraph":
			y += 2.+3.2*smoothstep(0,.06,attack.state_time)
		elif attack.state==&"recovery":
			y += 5.*exp(-attack.state_time*30.)*cos(attack.state_time*50.)
		draw_set_transform(hopper.motor.global_position+Vector2(0,y),0,Vector2(hopper.brain.direction,1))
		_plate([12,-11, 17,-8, 20,-4, 20,3, 17,7, 10,11, 11,7, 14,4, 16,-2],TARNISH,INK,1.5)
		_wash([13,-9, 18,-6, 19,2, 16,6, 12,9, 17,1],BRASS)
		_line([15,-8, 18,-4, 18.5,0, 17,4],PEARL,1.6)
		_rivet(12.5,7.4,1.5)
		draw_set_transform(Vector2.ZERO)
	if study.block_time<.34:
		_glance(study.block_at,study.block_side,study.block_time)
	if study.crack_time<.51 and study.pulse_hit_id>=0:
		_split(study.crack_at,study.crack_time,hopper.brain.direction)

func _glance(at: Vector2, side: float, t: float) -> void:
	# The short faceted glint extends the actor's upper streak back toward
	# the incoming side, losing its light well before the landing.
	var energy := 1.-smoothstep(.04,.2,t)
	_halo(at,Vector2(40,32),Wave.SUN,.69*energy)
	if t<.065: return
	var axis := Vector2(-side*.49,-.87)
	var end := at+axis*(14.+255.*t)+Vector2(0,204.*t*t)
	var start := end-Vector2(axis.x,axis.y+1.57*t)*19.
	var fade := smoothstep(.065,.12,t)*(1.-smoothstep(.19,.34,t))
	draw_line(start,end,Color(INK,.79*fade),3.85,true)
	draw_line(start,end,Color(Wave.SUN,fade),1.82,true)
	if fade>.04:
		draw_set_transform(end,0.,Vector2.ONE*fade)
		_spark(Vector2.ZERO,Vector2(4,6),Wave.HOT)
		draw_set_transform(Vector2.ZERO)

func _split(at: Vector2, age: float, face: float) -> void:
	var fade := 1.-smoothstep(.2,.51,age)
	var travel := 1.-exp(-5.4*age)
	var seam := at+Vector2(face*13.,-1)
	_halo(seam,Vector2(42,43),Wave.FOAM,.68*(1.-smoothstep(.06,.34,age)))
	for side: int in [-1,1]:
		var p := seam+Vector2(face*(6+25*side)*travel,-(32+16*side)*travel+age*age*135.)
		draw_set_transform(p,side*(.58+age*12.))
		_plate([-7,1, -4,-2, 1,-3, 7,-2, 3,2, 0,1],Color(BRASS,fade),Color(INK,fade),1.4)
		_line([-5,0, -2,-2, 4,-2],Color(Wave.FOAM,fade),1.65)
