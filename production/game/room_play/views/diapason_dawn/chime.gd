extends "../patrol_dawn/enamel.gd"
## A miniature of the bell in the yard, with two hinged enamel vanes.
## Its pin, bell, tongue and silk all turn about separate pivots.
const Study := preload("../p18.gd")
const Wave := preload("res://game/combat/weapons/presentation/tide_wave_visual.gd")
var study: Study
var target: EnemyActor
var behavior: ChimeTargetBehavior
var tapped := -10.
var direction := 1.

func bind(source: Study) -> void:
	study = source
	target = study.bell
	behavior = target.attack_behavior as ChimeTargetBehavior
	target.damageable.damaged.connect(_contact)

func _contact(hit: Dictionary) -> void:
	var incoming: Vector2 = hit.get("hit_direction",Vector2.RIGHT)
	direction = -1. if incoming.x<0 else 1.
	tapped = study.clock

func _draw() -> void:
	var at := target.motor.global_position
	var age := study.clock-tapped
	if target.health.terminal:
		_reform(at,behavior.reform_age,target.definition.recovery_duration)
	else:
		_fly(at,age)
	draw_set_transform(Vector2.ZERO)
	# A plain hit may deflect the tongue or even empty the target's health.
	# Only a confirmed skill hit can sound it or light the moving platform.
	if study.strike<1.05: _answer(at,study.strike)

func _fly(at: Vector2, age: float) -> void:
	var wind := behavior.state_time*5.1
	var hit := 1.-smoothstep(.035,.18,age)
	var recoil := direction*exp(-age*9.)*sin(32.*age)
	var pin := at+Vector2(0,-16)
	var roll := -.06*sin(wind*.57)-.54*recoil
	var turn := Transform2D(roll,pin)
	var pivot := turn.translated_local(Vector2(0,16))
	var follow := .23*sin(wind*.57+.6)-.82*direction*exp(-age*6.)*sin(age*28.-.8)
	var swing := pivot.translated_local(Vector2(0,6))*Transform2D(follow,Vector2.ZERO)
	_halo(at,Vector2(34,36),Wave.SUN,.17+.06*sin(wind)+hit*.57)
	# A tiny forked streamer under the clapper catches up a beat late.
	var pull := 3.8+2.8*sin(wind*.8)-follow*8
	draw_set_transform_matrix(swing)
	_plate([-1,11, 3,11, pull*.46+2,17, pull+4,23, pull+.5,21, pull-1,25,
			pull*.4-2,18],Color("b13a45"),INK,1.18)
	_wash([0,12, 2,12, pull*.44,18, pull+2,22, pull-1,21, pull*.35-1,17],Color("ff7753"))
	for side: int in [-1,1]:
		var root := pin+Vector2(side*3.,-1.)
		var beat := .21*sin(wind*2.)+.11*cos(wind*3.)+.45*recoil*side
		draw_set_transform(root,beat*side,Vector2(side,1))
		_plate([0,1, 6,-4, 12,-4, 20,-10, 19,-4, 15,1, 8,4, 11,6, 5,6],ENAMEL,INK,1.65)
		_wash([2,1, 7,-3, 12,-3, 19,-8, 16,-3, 8,1],GLAZE)
		_line([2,2, 12,-1, 18,-6],STRAW if side<0 else BRASS,1.3)
		_line([3,4, 7,5],GLAZE,.95)
	draw_set_transform(pin)
	_plate([-4,1, -3,-7, 0,-11, 3,-7, 4,1],COPPER)
	_wash([-2,-3, 0,-9, 1,-5, 0,-1],PEARL)
	_rivet(0,0,3.)
	draw_set_transform_matrix(pivot)
	_plate([-15,10, -11,3, -10,-6, -7,-11, -3,-13.5, 3,-13.5, 7,-11,
			10,-6, 11,3, 15,10, 13,12, 4,14, -6,14, -13,12],BRASS.lerp(PEARL,hit),INK,2.)
	_wash([2,-13, 8,-9, 11,4, 6,3],COPPER)
	_wash([-10,3, -9,-5, -6,-10, -2,-12, 1,-12, -3,4],STRAW)
	_line([-9,-6, -5,-8, 3,-8, 9,-6],TARNISH,1.35)
	_line([-6,-8, -3,-9, 2,-9],PEARL,1.1)
	_line([-11,4, -6,2, 6,2, 11,4],TARNISH,1.9)
	_line([-12,6, -6,4, 6,4, 11,5],STRAW,1.6)
	_line([-6,-10, -8,-5, -9,1],PEARL,1.55)
	_oval(0,10.6,14.,3.6,TARNISH)
	_oval(0,11.2,12.7,2.55,SEAM)
	_line([-14,9, -7,7, 4,7, 13,9],PEARL,1.45)
	_disc(Vector2(0,-2),6.,TARNISH)
	_disc(Vector2(0,-2),4.9,INK)
	_spark(Vector2(0,-2),Vector2(4.1,5.5),Wave.HOT)
	draw_set_transform_matrix(swing)
	_line([0,4, 0,11],INK,3.5)
	_line([-.4,4, -.4,11],BRASS,1.35)
	_rivet(0,10,3.05)
	if hit>.02:
		draw_set_transform(at)
		_spark(Vector2.ZERO,Vector2(11,15)*hit,Color(PEARL,hit))

# Break into cast segments at the HP transition. There is no live outline
# during the two-second reform. The same flutes converge just before reset.
func _reform(at: Vector2, age: float, duration: float) -> void:
	var returning := age>duration-.5
	var t := (duration-age)*2. if returning else age/.46
	if t>=1.: return
	var opacity := 1.-smoothstep(.26,1.,t)
	if opacity<.025: return
	var radius := 1.-(1.-t)*(1.-t)
	for i in 6:
		var theta := TAU*i/6.-.45
		var axis := Vector2.from_angle(theta)
		var p := at+axis*(9.+(16.+4.*sin(i*7.1))*radius)
		if not returning:
			p += Vector2(14.*radius*direction,t*t*25.-t*12.)
		draw_set_transform(p,theta+(2.2 if i%2 else -2.2)*t)
		var tint := Wave.FOAM if returning else STRAW
		_wash([-3,-4, 1,-8, 4,-4, 5,2, 1,6, -2,3],Color(INK,opacity))
		_wash([-2,-4, 1,-6, 3,-4, 4,2, 1,4],Color(BRASS,opacity))
		_line([1,-5, 3,0, 2,3],Color(tint,opacity),1.65)
		if i%2==1: _spark(Vector2(4,-3),Vector2(2,4),Color(PEARL,opacity))
	draw_set_transform(at,.87*direction*sin(age*32.)*opacity)
	if not returning:
		_line([0,0, 0,24],Color(INK,opacity),3.8)
		_line([0,0, 0,24],Color(STRAW,opacity),1.6)
		_disc(Vector2(0,23),4.7,Color(INK,opacity))
		_disc(Vector2(0,23),3.4,Color(STRAW,opacity))
	else:
		_halo(Vector2.ZERO,Vector2(28,28),STRAW,.42*opacity)
		_spark(Vector2.ZERO,Vector2(6,9)*opacity,PEARL)

func _answer(at: Vector2, t: float) -> void:
	var light := 1.-smoothstep(.05,.65,t)
	var fade := 1.-smoothstep(.21,1.05,t)
	_halo(at,Vector2(60,62),Wave.SUN,.76*light)
	for side: int in [-1,1]:
		var theta := PI if side<0 else 0.
		for j in 2:
			var elapsed := t-j*.108
			if elapsed<=0.: continue
			var extent := .34+.51*smoothstep(0,.2,elapsed)
			var radius := 17.+34.*(1.-exp(-elapsed*4.5))
			var alpha := fade*(1.-.32*j)
			_arc(at,radius,theta-extent,theta+extent,Color(Wave.DEEP,alpha*.75),3.5)
			_arc(at,radius,theta-extent,theta+extent,Color(Wave.HOT if not j else Wave.FOAM,alpha),1.75)
	var socket := study.hoist.global_position+Vector2(0,10)
	if not study.hoist.motion_running or socket.distance_to(at)>130.: return
	# The lower dwell is real. Send the note to the pin before the ascent.
	if t<.4:
		var a := at.lerp(socket,smoothstep(.14,.4,t))
		var b := at.lerp(socket,smoothstep(0,.19,t))
		draw_line(a,b,Color(Wave.DEEP,.72),6.,true)
		draw_line(a,b,Wave.SEA,4.,true)
		draw_line(a,b,Wave.HOT,1.95,true)
		_spark(b,Vector2(6,10),Wave.HOT)
	var flare := smoothstep(.072,.19,t)*fade
	_halo(socket,Vector2(58,41),Wave.SUN,.79*flare)
	if flare>.02:
		_arc(socket,9.+t*16.,0.,TAU,Color(Wave.FOAM,flare),1.7)
		draw_set_transform(socket,0.,Vector2.ONE*flare)
		_spark(Vector2.ZERO,Vector2(10,13),Wave.HOT)
		draw_set_transform(Vector2.ZERO)
