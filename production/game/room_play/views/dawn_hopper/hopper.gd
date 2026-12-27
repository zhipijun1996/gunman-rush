extends "carapace.gd"
## The body follows the visit's Reaction. Keep the last burst on a sibling
## of Presentation so the original pose can disappear at confirmed death.
const Wind = preload("res://rooms/plains/p06/visual/wind.gd")
var reaction
var actor: EnemyActor
var clock := 0.
var guard_point: Vector2
var guard_direction: Vector2
var guard_age := 1.
var impact: Vector2
var impulse: Vector2
var hit_age := 1.
var previous: StringName

func bind(source: EnemyAttackBehavior) -> void:
	reaction = source
	actor = source.actor
	actor.damageable.damaged.connect(_struck)
	process_mode = Node.PROCESS_MODE_PAUSABLE

func select(enabled: bool) -> void:
	visible = enabled
	queue_redraw()

func deflect(context: Dictionary) -> void:
	guard_direction = context.get("hit_direction",Vector2.ZERO)
	if guard_direction.is_zero_approx(): guard_direction = Vector2.LEFT*actor.brain.direction
	guard_direction = -guard_direction.normalized()
	guard_point = context.get("hit_point",global_position+guard_direction*13)
	guard_age = 0.
	queue_redraw()

# Emitted by the frame damage policy only after the HP transaction.
func _struck(context: Dictionary) -> void:
	impact = global_position
	impulse = context.get("hit_direction",Vector2.ZERO)
	if impulse.is_zero_approx(): impulse = Vector2.UP
	impulse = impulse.normalized()
	hit_age = 0.
	guard_age = 1.
	queue_redraw()

func _physics_process(delta: float) -> void:
	# F6 only closes the drawing. Preserve wind phase and any event in
	# progress, even if the visit began in the geometry view.
	if not reaction.lifetime.active: return
	clock += delta
	guard_age += delta
	hit_age += delta
	if actor.health.terminal:
		if visible: queue_redraw()
		if hit_age >= .42: set_physics_process(false)
		return
	if not visible: return
	# The off-screen rest pose remains in the canvas for a whole-room view.
	# A kick can leave a distant mark in shot, even when the body has left.
	var state: StringName = reaction.state
	if state != &"idle" or state != previous or guard_age < .2 or hit_age < .42 or \
			get_viewport_rect().grow(75.).has_point(get_global_transform_with_canvas().origin):
		queue_redraw()
	previous = state

func _draw() -> void:
	if not is_instance_valid(actor): return
	if not actor.health.terminal: _pose()
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if guard_age < .16: _ricochet()
	if hit_age < .42: _burst()

func _pose() -> void:
	var face := float(actor.brain.direction)
	hand = Transform2D(Vector2.RIGHT*face,Vector2.DOWN,Vector2.ZERO)
	var age: float = reaction.state_time
	var air: bool = reaction.state == &"attack"
	var coil: bool = reaction.state == &"telegraph"
	var settling: bool = reaction.state == &"recovery"
	var kick: bool = reaction.kicking()
	var aware: bool = reaction.watching or coil or air
	var sole := actor.definition.collision_size.y*.5
	var gust := Wind.field(global_position.x,global_position.y,clock)
	var cycle: float = clock*4.3+reaction.home.x*.043
	var aim: Vector2 = reaction.controller.motor.global_position-global_position
	var gaze := clampf(aim.y*.013,-1.35,1.35) if aware else .3
	if (coil or air) and kick:
		_cue(to_local(reaction.attack_goal)+Vector2.DOWN*sole,gust,age)
	if not air:
		_shade(sole)
	if air and age < .16: _chaff(to_local(reaction.attack_origin)+Vector2.DOWN*sole,age)
	if settling: _chaff(Vector2.DOWN*sole,age)
	var load := .35+.65*smoothstep(0,.72,age/reaction.CROUCH) if coil else 0.
	var spring := exp(-age*30.)*cos(age*50.) if settling else 0.
	var glow := .65+.35*load if coil else (.12 if aware else 0.)
	var breath := (.46*sin(cycle)+.14*sin(cycle*2)) if not air else 0.
	var rise := 5.3*load+5.*spring+breath+(.65 if not aware else -.5)
	var flex := .82*load+.88*spring+.17*sin(cycle+.8)+(.23 if not aware else 0.)
	var tilt := .05*gaze+.18*load+.15*spring
	var wing := .025*sin(cycle-.5)+.08*spring
	var foot := Vector2(-9,sole-1)
	var knee := Vector2(-18.-load*1.8,-11.5+rise*.72)
	var front := Vector2(10,sole-1)
	var mid := Vector2(.5,sole-1)
	if air:
		var u := clampf(age/(reaction.KICK_TIME if kick else reaction.HIGH_TIME),0.,1.)
		var stretch := 1.-smoothstep(.03,.29,u)
		var fall := smoothstep(.59,.96,u)
		rise = -3.-1.4*stretch+1.8*fall
		flex = 1.17*stretch-.48*fall+.15*sin(age*31)
		tilt = -.2*stretch+.16*fall
		wing = .75-.35*stretch+.11*sin(age*24.)-.26*fall
		knee = Vector2(-17.5+5*stretch,6+5*stretch-4*fall)
		foot = Vector2(-3-12*stretch-5*fall,13+9*stretch+3*fall)
		front = Vector2(13-3*stretch,7+7*stretch+9*fall)
		mid = Vector2(1,9+7*stretch+6*fall)
	var hip := Vector2(-1,3+rise)
	var head := Vector2(7-load,-4.5+rise+1.7*load)
	_joint(Vector2.ZERO)
	_leg(hip,Vector2(-5,8+rise),mid,false)
	_leg(hip+Vector2(6,0),Vector2(12,7+rise*.73),front,true)
	# As the knee unfolds below the body the pale belly comes forward.
	if air: _spring(hip+Vector2(-1,5),knee,foot,glow)
	_abdomen(hip,tilt*.66,air)
	_shell(hip+Vector2(3,-7),wing,glow,air)
	if not air: _spring(hip,knee,foot,glow)
	_feelers(head,flex,-gust*3.8*face,aware)
	_head(head,tilt,aware,glow,gaze)

func _shade(sole: float) -> void:
	draw_set_transform(Vector2(0,sole+.1),0.,Vector2(14.,2.2))
	draw_circle(Vector2.ZERO,1.,Color("24172e62"))
	draw_circle(Vector2.ZERO,.76,Color("21182f80"))
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _chaff(at: Vector2, age: float) -> void:
	var u := clampf(age/.16,0.,1.)
	for i in 4:
		var side := -1. if i%2 else 1.
		var h := 12. if i>1 else 7.
		var p := at+Vector2(side*(7.+u*(21.-i*2.)),-2.-h*u*(2.-u))
		var dart := Vector2(4*side,-3+4.*u)
		draw_line(p,p+dart,Color(APRICOT if i%3 else MILK,1.-u),1.6,true)

# Three bent awns rooted at the existing landing probe. Do not shift the
# prediction when the camera follows the player instead of the insect.
func _cue(at: Vector2, gust: float, age: float) -> void:
	for i in range(-1,2):
		var root := at+Vector2(i*7,-1.)
		var tip := root+Vector2(i*5.-gust*4.,-13.+absf(i)*4.+sin(23*age+i))
		var shaft := tip-root
		var edge := shaft.orthogonal().normalized()
		draw_colored_polygon([root-edge,root+shaft*.42-edge*3.,tip+shaft*.13,
				root+shaft*.6+edge*2.8,root+edge],INK)
		draw_colored_polygon([root,root+shaft*.42-edge*1.6,tip,root+shaft*.6+edge*1.4],Color("ffdb67"))
		draw_line(root+shaft*.36,tip,MILK,1.,true)

# The intact edge catches the shot. The glancing stroke travels back up
# the incoming side and stays at the contact when the animal springs away.
func _ricochet() -> void:
	var u := guard_age/.16
	var fade := 1.-smoothstep(.62,1.,u)
	var side := -1. if guard_direction.x < 0. else 1.
	var at := to_local(guard_point)+guard_direction*(1.+u*4.)
	draw_set_transform(at,guard_direction.angle(),Vector2(1.,side))
	_plane(Color(INK,fade),[-10,-22, -3,-18, 2,-12, 5,-5, 5,2, 3,8,
			-2,13, -10,16, -5,9, -3,3, -3,-5, -5,-12])
	_plane(Color(APRICOT,fade),[-7,-19, -1,-14, 3,-7, 4,1, 2,7,
			-2,12, -7,14, -2,6, -1,-2, -3,-11])
	_plane(Color(MILK,fade),[-5,-17, 0,-12, 3,-5, 3,3, 0,9, -5,13, -1,6, 0,-4])
	for i in 2:
		var axis := Vector2.from_angle(-1.06+i*.46)
		var heel := Vector2(3,0)+axis*(3.+17.*u*u+6.*i)
		var tip := Vector2(3,0)+axis*(16.+44.*u-i*(4.+16.*u))
		var ridge := heel.lerp(tip,.36)
		var edge := axis.orthogonal()*(2.9-i*1.65)
		draw_colored_polygon([heel,ridge+edge,tip,ridge-edge],Color(TANGERINE,fade))
		draw_colored_polygon([heel,ridge+edge*.4,tip,ridge-edge],Color(MILK,fade))
		draw_line(heel,tip,Color(Color.WHITE,fade),1.,true)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _burst() -> void:
	var center := to_local(impact)
	if actor.health.terminal:
		_husks(center)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	if hit_age < .115:
		var u := hit_age/.115
		for i in 6:
			var axis := impulse.rotated(i*TAU/6.+.1)
			var edge := axis.orthogonal()*(4.-3.*u)
			var tip := center+axis*((29. if i%3==0 else 19.)+12.*u)
			draw_colored_polygon([center,center+axis*7.+edge,tip,center+axis*7.-edge],Color(MILK,1.-u*u))
		draw_circle(center,12.-10.*u,Color(Color.WHITE,1.-u*u))

# A few split scales. Short, fast chips lag behind the two outer wing tips.
func _husks(center: Vector2) -> void:
	var drag := (1.-exp(-5.*hit_age))*.2
	for i in 6:
		var axis := impulse.rotated([-2.5,-1.25,-.8,.27,1.55,2.15][i])
		var drift: Vector2 = axis*[105.,193.,92.,216.,161.,94.][i]+impulse*53.+Vector2(-20,-49)
		var p := center+drift*drag+Vector2(-41.,235.)*hit_age*hit_age
		var scale_factor := 1.34 if i in [1,4] else .84
		var life := .39 if i in [1,4] else .32
		var fade := 1.-smoothstep(life*.48,life,hit_age)
		draw_set_transform(p,axis.angle()+hit_age*(12. if i%2 else -9.),Vector2.ONE*scale_factor)
		var tint := ROSE if i%2 else TANGERINE
		_plane(Color(INK,fade),[-7,1, -1,-3, 5,-2, 2,2])
		_plane(Color(tint,fade),[-5,.5, -1,-2, 4,-1, 1,1])
		draw_line(Vector2(-3,-1),Vector2(2,-2),Color(MILK,fade),1.,true)
