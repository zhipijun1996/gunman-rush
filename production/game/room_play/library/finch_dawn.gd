extends "res://rooms/plains/p07/beasts/plumage.gd"
## The native diver dives diagonally. These two level out before the strike.
## Re-anchor its successive cels to the eye, leaving the motor and timer alone.
const Dive = preload("fixed_dive.gd")
const Cel = preload("avian_cel.gd")
var resting := false

func paint_dive(c: Node2D, cel: Cel, tick: int, b: Dive, face: float) -> void:
	var swift := b.state == &"strike"
	var alert := b.state == &"ready"
	resting = b.state == &"rest"
	var age := tick - b.since
	var clip := &"idle"
	var phase := fposmod(tick / 50.4, 1.)
	var struck := tick - b.hit < 12 and not swift
	if struck:
		clip = &"hurt"
		phase = (tick - b.hit) / 12.
	elif alert:
		clip = &"anticipation"
		phase = age / float(b.tuning.warning_frames)
	elif swift:
		clip = &"attack"
		phase = 1. - b.actor.motor.position.distance_to(b.stop) / absf(b.home.x - b.stop.x)
	elif resting:
		clip = &"recovery"
		phase = age / float(b.tuning.rest_frames)
	elif b.state in [&"return",&"dip"]:
		clip = &"move"
		phase = fposmod(tick / 16., 1.)

	var frame := cel.select(clip, phase)
	var socket := Vector2(MOTH[2*frame], MOTH[2*frame+1]) + Vector2(.5,.5)
	var extent := Vector2(1.17,1.17)
	var pivot := Vector2(46.,39.)
	var tilt := 0.
	if swift:
		tilt = -.37
		pivot = socket - Vector2(12.,-3.).rotated(-tilt) / extent
	elif alert:
		tilt = -.18 * phase
		pivot.y += 4. * phase
	elif resting and not struck:
		pivot.y -= 1.
		tilt = .08
	var p := b.actor.motor.position
	var sun := lerpf(.94, .48, smoothstep(950.,1850.,p.y))
	cel.place(p, face, pivot, extent, tilt, tick, sun, .28 if resting else 0.)
	visible = not struck
	if struck: return
	_mantle(c)
	if swift: _lance(c)
	# Keep P07's enamel eye and copper sculling wing in the same socket,
	# scaled inside the ivory primaries. Read the real wind-up and strike.
	position = socket - pivot
	scale = Vector2(.76,.78)
	moth = true
	power = smoothstep(0.,.91,phase) if alert else 0.
	flex = phase if swift else -1.
	beat = sin(tick * .41) * (1. - smoothstep(.64,1.,power))
	wind = face * (.04 + .09 * maxf(0.,sin(tick * .06 - p.x * .019)))
	self_modulate = Color(1.,.98,.94).lerp(Color(.7,.83,1.),1. - sun)
	self_modulate.a = 1. - cel.feedback.flash_strength() if cel.feedback else 1.
	queue_redraw()

func _draw() -> void:
	if not resting:
		super()
		return
	# The copper wing tucks away and the lid drops on recovery.
	draw_line(Vector2(-3,-1),Vector2(3,1),INK,3.,true)
	draw_line(Vector2(-2,0),Vector2(2,1),IVORY,1.,true)

# Scalloped lower cape. The dark mass under the mask fills the 36-wide
# contact disc, separate from the thin primaries and the trailing streamers.
static func _mantle(c: Node2D) -> void:
	c.draw_colored_polygon([Vector2(-16,0),Vector2(-7,-7),Vector2(6,-6),Vector2(14,1),
		Vector2(12,9),Vector2(6,14),Vector2(-1,17),Vector2(-9,16),Vector2(-6,13),
		Vector2(-13,12),Vector2(-17,8)], INK)
	c.draw_colored_polygon([Vector2(-15,1),Vector2(-5,-5),Vector2(12,1),Vector2(10,8),
		Vector2(4,13),Vector2(-6,15),Vector2(-3,11),Vector2(-12,10)], Color("16415a"))
	c.draw_colored_polygon([Vector2(-13,3),Vector2(-4,-4),Vector2(8,-2),Vector2(3,5),
		Vector2(-6,9),Vector2(-11,9),Vector2(-6,6)], Color("227578"))
	c.draw_line(Vector2(-11,8),Vector2(2,3),BRASS,1.35,true)
	c.draw_colored_polygon([Vector2(-8,12),Vector2(2,6),Vector2(-3,13)], Color("67a79b"))
	c.draw_colored_polygon([Vector2(6,1),Vector2(11,3),Vector2(6,10),Vector2(2,12)], Color("cf6d3a"))
	c.draw_line(Vector2(8,4),Vector2(5,9),BRASS,2.2,true)
	c.draw_line(Vector2(8,4),Vector2(7,6),IVORY,1.4,true)

static func _lance(c: Node2D) -> void:
	# Tip at +33, hot seam through the live +25 sweep.
	c.draw_colored_polygon([Vector2(9,-8),Vector2(17,-7),Vector2(33,0),Vector2(16,6),
		Vector2(9,4),Vector2(12,0)], INK)
	c.draw_colored_polygon([Vector2(13,-4),Vector2(18,-5),Vector2(30,0),Vector2(14,4)], Color("ea5527"))
	c.draw_colored_polygon([Vector2(13,-5),Vector2(17,-5),Vector2(29,0),Vector2(18,-2)], IVORY)
	c.draw_line(Vector2(19,0),Vector2(30,0),Color("fffda6"),2.3,true)
	c.draw_circle(Vector2(25,0),2.2,Color("fff5c5"),true,-1,true)

static func flower(c: Node2D, goal: Vector2, tick: int) -> void:
	# Only the petals stir. The seed head stays on the flight line.
	c.draw_set_transform(goal)
	c.draw_polyline([Vector2(0,24),Vector2(2,14),Vector2(0,3)], Color("213c40"), 3., true)
	c.draw_line(Vector2(0,21),Vector2(2,14), Color("75a572"),1.,true)
	c.draw_colored_polygon([Vector2(1,19),Vector2(-7,16),Vector2(-12,10),Vector2(-3,12)],Color("205254"))
	c.draw_colored_polygon([Vector2(-2,16),Vector2(-11,11),Vector2(-4,13)],Color("8dac64"))
	c.draw_colored_polygon([Vector2(2,16),Vector2(5,10),Vector2(12,7),Vector2(9,12)],Color("326657"))
	c.draw_colored_polygon([Vector2(4,13),Vector2(6,10),Vector2(11,8)],Color("ddc66b"))
	var bend := sin(tick * .09) * .11
	for i in 5:
		c.draw_set_transform(goal, i * TAU / 5. + bend)
		c.draw_colored_polygon([Vector2(0,2),Vector2(-7,-6),Vector2(-4,-11),Vector2(2,-12),
			Vector2(6,-9),Vector2(5,-3)],Color("762439"))
		c.draw_colored_polygon([Vector2(0,2),Vector2(-5,-6),Vector2(-4,-10),Vector2(0,-9),
			Vector2(4,-10),Vector2(5,-7)],Color("eb4330"))
		c.draw_colored_polygon([Vector2(0,0),Vector2(-3,-9),Vector2(1,-7),Vector2(4,-9)],Color("ff9450"))
	c.draw_set_transform(Vector2.ZERO)
	c.draw_circle(goal,4.4,Color("a83216"),true,-1,true)
	c.draw_circle(goal,3.3,BRASS,true,-1,true)
	c.draw_circle(goal - Vector2(.5,.8),2.,IVORY,true,-1,true)
