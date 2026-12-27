extends RefCounted
## P02 guide plumage and the adult's perch, sleeve and throat joints.

static func _plane(c: Node2D, frame: Transform2D, points: PackedVector2Array, tone: Color) -> void:
	c.draw_colored_polygon(frame * points, tone)

static func coat(c: Node2D, young: bool) -> void:
	var back := Color("409d9f" if young else "d25231")
	var shade := Color("253e57" if young else "63293c")
	var edge := Color("83d9be" if young else "ffa64f")
	# Split tail quills and a small reflected edge below the folded wing.
	c.draw_colored_polygon([Vector2(-27,-22),Vector2(-15,-20),Vector2(-16,-16),Vector2(-23,-18)],back)
	c.draw_colored_polygon([Vector2(-27,-22),Vector2(-15,-20),Vector2(-22,-20)],edge)
	c.draw_colored_polygon([Vector2(-27,-14.5),Vector2(-17,-17),Vector2(-14,-13)],Color("597088"))
	c.draw_colored_polygon([Vector2(-13,-21),Vector2(-5,-25),Vector2(9,-21),Vector2(10,-10),
		Vector2(2,-8),Vector2(4,-6),Vector2(-4,-7),Vector2(-2,-5),Vector2(-9,-7),Vector2(-13,-12)],shade)
	c.draw_colored_polygon([Vector2(-8,-12),Vector2(-3,-14),Vector2(4,-12),Vector2(7,-8),
		Vector2(2,-9),Vector2(4,-7),Vector2(-2,-8),Vector2(-1,-6)],back)
	c.draw_line(Vector2(-5,-5),Vector2(0,-4),Color("60849a" if young else "b85751"),1.3,true)

static func face(c: Node2D, crest: Vector2, young: bool, side: float) -> void:
	var shade := Color("21627d" if young else "a73632")
	var mid := Color("308e99" if young else "d94a28")
	var lit := Color("85dfbd" if young else "ffa440")
	var rim := Color("e2f6c6" if young else "ffe690")
	var head := Transform2D(0.,crest)
	_plane(c,head,[Vector2(-10,-1),Vector2(-6,2),Vector2(6,3),Vector2(9,1),Vector2(7,7),
		Vector2(1,10),Vector2(-5,8),Vector2(-9,4)],shade)
	_plane(c,head,[Vector2(-10,0),Vector2(-5,-2),Vector2(-6,0),Vector2(0,-2),Vector2(4,3),
		Vector2(1,5),Vector2(-4,4),Vector2(-3,6),Vector2(-8,3)],mid)
	_plane(c,head,[Vector2(-7,-2),Vector2(-1,-4),Vector2(1,1),Vector2(-6,2),Vector2(-4,0)],lit)
	# The crown catches light from screen left, whichever way the bird faces.
	var sun := Transform2D(Vector2(side,0),Vector2.DOWN,crest)
	_plane(c,sun,[Vector2(-10,-1),Vector2(-7,-7),Vector2(-2,-10),Vector2(4,-9),Vector2(7,-6),
		Vector2(1,-7),Vector2(-6,-4),Vector2(-5,-6)],lit)
	_plane(c,sun,[Vector2(-9,-4),Vector2(-6,-8),Vector2(-1,-10),Vector2(3,-9),Vector2(-4,-8)],rim)
	for i in 3:
		var tip := Vector2(-12+i*6,-12-3*(i%2))
		_plane(c,head,[tip+Vector2(-1.2,1),tip+Vector2(1,0),tip.lerp(Vector2(-2,-2),.45)],lit)

static func flights(c: Node2D, tip: Vector2, young: bool) -> void:
	var root := Vector2(-6,-16)
	var span := tip-root
	# The primaries ride the existing stroke. Normalize only the cross section
	# so the folded wing keeps its thickness as the tip rises past the bell.
	var wing := Transform2D(span,Vector2(-span.y,span.x).normalized(),root)
	var shade := Color("235171" if young else "8d3036")
	var mid := Color("338591" if young else "d54926")
	var lit := Color("91e2bc" if young else "ffad43")
	_plane(c,wing,[Vector2(0,-6),Vector2(1,-6),Vector2(1,6),Vector2(.87,3),
		Vector2(.7,0),Vector2(.12,-1)],shade)
	_plane(c,wing,[Vector2(.04,-2),Vector2(.85,-1),Vector2(1,-2.6),
		Vector2(.67,-3.4),Vector2(.86,-5),Vector2(.4,-4.5)],mid)
	_plane(c,wing,[Vector2(.08,0),Vector2(.57,1),Vector2(1,.2),Vector2(.73,-1.6),Vector2(.29,-1.7)],lit)
	_plane(c,wing,[Vector2(.01,1),Vector2(.08,5.7),Vector2(.72,5.7),Vector2(1,3.1),
		Vector2(.46,3.3),Vector2(.62,2.5)],lit)
	c.draw_line(wing*Vector2(.12,5),wing*Vector2(.66,4.8),Color("fff3b3"),1.5,true)

static func brass(c: Node2D, bell: Vector2, side: float) -> void:
	var metal := Transform2D(Vector2(side,0),Vector2.DOWN,bell)
	_plane(c,metal,[Vector2(-5,-1),Vector2(-3,-4),Vector2(0,-5),Vector2(3,-4),
		Vector2(1,-1),Vector2(-3,1)],Color("ffdc6a"))
	_plane(c,metal,[Vector2(-5,1),Vector2(1,2),Vector2(4,-3),Vector2(5,1),
		Vector2(3,4),Vector2(-1,5),Vector2(-4,3)],Color("bd5c29"))
	c.draw_line(metal*Vector2(-3,3),metal*Vector2(1,4),Color("f6ab49"),1.5,true)

const Cel = preload("avian_cel.gd")
const Sentry = preload("interruptible_sentry.gd")
const INK := Color("1b1928")
const GOLD := Color("eba846")
const IVORY := Color("fff1c4")

# The three chimes and roots of the tall P05 sentry would suggest a fan
# attack. Keep its masked head, mantle and wing stroke. Finish the short
# crop with grasping toes and one hinged, forward-facing throat bell.
static func perch(c: Node2D, cel: Cel, attack: Sentry, tick: int, charge: float, fall: float) -> void:
	var actor := attack.actor
	var side := float(actor.brain.direction)
	var p := actor.motor.position
	var age := attack.state_time
	var rest := attack.state == &"recovery"
	var hurt := attack.state == &"ruffled"
	var kick := attack.state == &"attack"
	var clip := &"idle"
	var phase := fposmod(tick / 50.4, 1.)
	if fall >= 0.:
		clip = &"death"
		phase = fall
	elif hurt:
		clip = &"hurt"
		phase = minf(age / .28, 1.)
	elif kick:
		clip = &"attack"
		phase = age / actor.definition.attack_duration
	elif rest:
		clip = &"recovery"
		phase = age / actor.definition.recovery_duration
	elif attack.state == &"telegraph":
		clip = &"anticipation"
		phase = charge
	elif absf(actor.motor.position.x - attack.home.x) > 1.:
		clip = &"move"
		phase = fposmod(absf(actor.motor.position.x - attack.home.x) / 36., 1.)
	var frame := cel.select(clip, phase)
	if fall >= 0.:
		p += Vector2(-side * fall * 36., -26. * sin(PI * fall))
		var size := .68 * (1. - smoothstep(.6, 1., fall))
		cel.region_rect.size.x = 66.
		cel.place(p, side, Vector2(43,47), Vector2.ONE * size, -fall * 1.52, tick, .8, fall)
		return
	var twitch := sin(age * 38.) * exp(-age * 4.) if hurt else 0.
	var shift := Vector2(0,0)
	var extent := Vector2(.84, .74)
	if rest:
		shift = Vector2(3.,5.)
		extent.y = .5
	if hurt: shift = Vector2(2. * twitch, 2.)
	if kick: shift = Vector2(-1.5 * sin(phase * PI), -2. * sin(phase * PI))
	# The old bell cords pass behind the face as the wings open and
	# as the head recoils. Stop each cel before those loose ends.
	var edge := 65.
	if rest or kick: edge = 61.
	if frame == 29 or frame == 30: edge = 53.
	cel.region_rect.size = Vector2(edge,60)
	var origin := p + Vector2(shift.x * side, shift.y)
	cel.place(origin, side, Vector2(45.,42.), extent, .05 * twitch, tick, .88, .14 if rest else 0.)
	c.draw_set_transform(p + Vector2(0,16), 0., Vector2(18,2.4))
	c.draw_circle(Vector2.ZERO, 1., Color("1713287b"), true, -1, true)
	c.draw_set_transform(p, 0., Vector2(side, 1.))
	for toe in [-5., 4.]:
		var claw := Vector2(toe, 15.)
		c.draw_line(Vector2(toe * .6,9) + shift, claw, INK, 3.2, true)
		c.draw_line(claw + Vector2(-2,0), claw + Vector2(5,0), INK, 2.7, true)
		c.draw_line(claw + Vector2(0,-1), claw + Vector2(4,-1), GOLD, 1., true)
	if frame != 29 and frame != 30:
		# The lip settles directly over the live (18,-4) seed origin.
		var lip := Vector2(18., -4.) + shift
		if rest: lip.y += 3.
		c.draw_colored_polygon([lip + Vector2(-10.,-7.), lip + Vector2(-3.,-6.),
			lip + Vector2(4.,.5), lip + Vector2(-7.,-1.), lip + Vector2(-10.,-2.)], INK)
		c.draw_colored_polygon([lip + Vector2(-8.,-6.), lip + Vector2(-4.,-5.),
			lip + Vector2(1.,-1.), lip + Vector2(-6.,-2.)], Color("d8a16c"))
		c.draw_colored_polygon([lip + Vector2(-8.,-6.), lip + Vector2(-4.,-5.),
			lip + Vector2(1.,-1.), lip + Vector2(-5.,-4.)], IVORY)
	var hinge := Vector2(7., -3.) + shift
	if rest: hinge += Vector2(-5.,-1.)
	var swing := sin(tick * .17) * .13 + twitch - charge * .87
	var center := hinge + Vector2(0.,7.).rotated(swing)
	c.draw_line(hinge, center, INK, 3., true)
	c.draw_set_transform(p + Vector2(side * center.x, center.y), side * swing,
		Vector2(side,1.) * (1. + charge * .38))
	_throat(c, charge)
	c.draw_set_transform(Vector2.ZERO)

static func _throat(c: Node2D, charge: float) -> void:
	if charge > 0.:
		c.draw_circle(Vector2.ZERO, 13., Color(1., .22, .045, .22 * charge), true, -1, true)
	c.draw_colored_polygon([Vector2(-8,5),Vector2(-6,1),Vector2(-5,-4),Vector2(-2,-7),
		Vector2(2,-7),Vector2(5,-4),Vector2(6,1),Vector2(8,5),Vector2(6,7),Vector2(-6,7)], INK)
	c.draw_colored_polygon([Vector2(-6,4),Vector2(-4,-3),Vector2(-1,-6),Vector2(2,-5),
		Vector2(4,-3),Vector2(5,3),Vector2(6,5),Vector2(-6,5)], Color("7d3020").lerp(Color("c5401e"),charge))
	c.draw_colored_polygon([Vector2(-5,3),Vector2(-4,-3),Vector2(-1,-5),Vector2(2,-4),
		Vector2(3,0),Vector2(5,3),Vector2(-1,2)], Color("d07322").lerp(Color("f58722"),charge))
	c.draw_colored_polygon([Vector2(-4,1),Vector2(-3,-3),Vector2(-1,-5),
		Vector2(2,-4),Vector2(-1,-3),Vector2(-2,1)], IVORY)
	c.draw_line(Vector2(-5,3),Vector2(5,3),Color("572731"),1.6,true)
	c.draw_line(Vector2(-6,4.5),Vector2(6,4.5),GOLD,1.6,true)
	c.draw_line(Vector2(-5,4),Vector2(0,4),IVORY,1.,true)
	c.draw_circle(Vector2(0,6),2.4,INK,true,-1,true)
	c.draw_circle(Vector2(0,6),1.3,GOLD,true,-1,true)
	if charge > 0.:
		c.draw_circle(Vector2(0,-.5), .4 + charge * 3., Color("ff510c").lerp(IVORY,charge), true,-1,true)
		c.draw_arc(Vector2.ZERO, 18. - 8. * charge, -.56, 1.46, 12, Color("bc3829"), 2., true)
