extends RefCounted
## P03. The host owns facing, the warning dial, contact, hit rays and disappearance.
const Dive = preload("fixed_dive.gd")
const INK := Color("321d38")
const SHADE := Color("562546")
const COAT := Color("963455")
const READY := Color("c53835")
const REST := Color("72587c")

static func paint(canvas: Node2D, tick: int, b: Dive) -> void:
	var swift := b.state == &"strike"
	var alert := b.state == &"ready"
	var rest := b.state == &"rest"
	var coat := READY if swift or alert else (REST if rest else COAT)
	var light := Color("ff8251") if swift or alert else (Color("cfa19d") if rest else Color("f07c73"))

	# The wrist leads the tips through the old 26-unit stroke. Tuck into the
	# wind as the dial closes, then let the primaries fall under the shoulder.
	var beat := tick * .41
	var lift := .5 - .5 * sin(beat)
	var lead := -.12 * cos(beat)
	var age := b.tick - b.since
	if alert:
		var tuck := smoothstep(0., 6., age + 6. - b.tuning.warning_frames)
		lift = lerpf(lift, .19, tuck)
		lead *= 1. - tuck
	elif swift:
		lift = .19
		lead = 0.
	elif rest:
		lift = lerpf(.19, -.19, smoothstep(0., 4., age))
		lead = 0.
	elif b.state == &"return":
		var open := smoothstep(0., 4., age)
		lift = lerpf(-.19, lift, open)
		lead *= open

	_tail(canvas, coat, lift)
	_body(canvas, coat, light)
	_wing(canvas, coat, light, lift, lead)
	_eye(canvas, rest, alert or swift)
	_beak(canvas, swift, rest)

static func _tail(c: Node2D, coat: Color, lift: float) -> void:
	var a := Vector2(-35, -7 + lift * 2)
	var b := Vector2(-36, 6 + lift * 2)
	c.patch([Vector2(-9,-2), a, Vector2(-28,0), b, Vector2(-27,8), Vector2(-8,9)], INK)
	c.patch([Vector2(-12,0), a + Vector2(5,3), Vector2(-24,1), Vector2(-28,2), Vector2(-14,6)], "774567")
	c.patch([Vector2(-13,4), b + Vector2(5,-1), Vector2(-23,7), Vector2(-16,7)], coat)
	c.patch([Vector2(-17,4), b + Vector2(6,-1), Vector2(-21,4)], "da786a")

static func _body(c: Node2D, coat: Color, light: Color) -> void:
	# Keep the dark 36-unit contour and the warm breast beneath the eye.
	c.draw_circle(Vector2.ZERO, 18, INK, true, -1, true)
	c.draw_circle(Vector2.ZERO, 16, coat, true, -1, true)
	c.patch([Vector2(-15,-5), Vector2(-7,0), Vector2(6,4), Vector2(13,8),
		Vector2(8,14), Vector2(-1,16), Vector2(-9,13), Vector2(-15,6)], SHADE)
	c.patch([Vector2(-12,-9), Vector2(-5,-15), Vector2(0,-16), Vector2(7,-14),
		Vector2(12,-10), Vector2(7,-8), Vector2(-2,-11), Vector2(-7,-12)], light)
	c.patch([Vector2(-5,-13.8), Vector2(-1,-15.5), Vector2(3,-15), Vector2(6,-13.5),
		Vector2(0,-14)], "ffe3a1")
	c.patch([Vector2(-9,-7), Vector2(-4,-11), Vector2(0,-10), Vector2(-5,-9)], light)
	# The wing casts a scalloped shadow into the lower sweep of the bib.
	c.patch([Vector2(-5,-4), Vector2(11,-5), Vector2(15,3), Vector2(13,9),
		Vector2(8,14), Vector2(2,16), Vector2(-5,14), Vector2(-9,10)], "d97657")
	c.patch([Vector2(-3,-4), Vector2(11,-4), Vector2(14,4), Vector2(12,10),
		Vector2(7,14), Vector2(3,15), Vector2(-2,13), Vector2(-5,9),
		Vector2(-3,10), Vector2(-6,5)], "ffbc69")
	c.patch([Vector2(-1,-2), Vector2(12,1), Vector2(13,7), Vector2(10,11),
		Vector2(5,13), Vector2(2,12), Vector2(4,11), Vector2(-1,10),
		Vector2(-3,7), Vector2(0,8), Vector2(-2,4)], "ffedab")
	c.patch([Vector2(1,2), Vector2(11,3), Vector2(12,7), Vector2(8,10),
		Vector2(5,10), Vector2(6,9), Vector2(2,8), Vector2(0,5), Vector2(3,6)], "fff8d3")
	c.patch([Vector2(-8,-5), Vector2(-1,-4), Vector2(0,3), Vector2(-2,9),
		Vector2(-6,12), Vector2(-10,9)], "682342a8")

static func _wing(c: Node2D, coat: Color, light: Color, lift: float, lead: float) -> void:
	var wrist := lift + lead
	var tip := Vector2(-29, -9 - lift * 26)
	var elbow := Vector2(-13 + 3 * lift, -6 - wrist * 13)
	var bow := elbow.lerp(tip, .44) + Vector2(-.5,-1.4)
	var notch := Vector2(-22, -1 - lift * 18)
	var vane := Vector2(-18, 5 - wrist * 11)
	var root := Vector2(-5, -3 - wrist * 3)
	c.patch([Vector2(-3,-3), root, elbow, bow, tip, tip + Vector2(2,5),
		notch, notch + Vector2(-4,0), notch + Vector2(-1,4), vane,
		vane + Vector2(-3,0), Vector2(-16,10 - lift * 4), Vector2(-10,11),
		Vector2(-5,9), Vector2(-2,5)], INK)
	# Expose the blue underside of each successive feather below the gold bar.
	c.patch([notch + Vector2(0,2), vane + Vector2(6,0), Vector2(-9,8),
		Vector2(-14,8 - lift * 4)], "854365")
	c.patch([vane + Vector2(1,1), Vector2(-9,8), Vector2(-14,8 - lift * 4)], "b46b79")
	var shaft := Vector2(-15,1 - wrist * 10)
	c.patch([Vector2(-4,0), root + Vector2(0,2), elbow + Vector2(0,2),
		bow + Vector2(0,2), tip + Vector2(4,3.5), notch + Vector2(3,-1),
		shaft + Vector2(-1,2), Vector2(-10,8), Vector2(-6,7)], coat)
	c.patch([root + Vector2(0,2), elbow + Vector2(0,2), bow + Vector2(0,2),
		elbow + Vector2(-1,4)], light)
	c.patch([Vector2(-7,6), shaft, notch + Vector2(2,0),
		shaft + Vector2(0,3), Vector2(-10,7)], "ffae55")
	c.patch([Vector2(-9,6), shaft + Vector2(0,1), Vector2(-12,6 - wrist * 6)], "ffe394")
	c.patch([Vector2(-5,-1), Vector2(-10,-1 - wrist * 4), Vector2(-8,3),
		Vector2(-10,3), Vector2(-7,6), Vector2(-5,5)], coat)

static func _eye(c: Node2D, rest: bool, intent: bool) -> void:
	var eye := Vector2(6,-5)
	c.draw_circle(eye, 8, INK, true, -1, true)
	if rest:
		c.draw_polyline([Vector2(2,-5), Vector2(6,-3.5), Vector2(11,-5)],
			Color("fff6e5"), 2, true)
		return
	c.draw_circle(eye + Vector2(1,1), 5.7, Color("743548"), true, -1, true)
	c.draw_circle(eye + Vector2(1,-.4), 5.2, Color("22182c"), true, -1, true)
	c.draw_circle(Vector2(8,-5), 3, Color.WHITE, true, -1, true)
	c.draw_circle(Vector2(4,-2), .9, Color("ffcf89"), true, -1, true)
	if intent:
		c.patch([Vector2(-1,-13), Vector2(6,-13), Vector2(14,-8), Vector2(13,-6),
			Vector2(6,-9)], INK)
		c.patch([Vector2(-1,-13), Vector2(6,-14), Vector2(14,-8), Vector2(6,-11)], "ffad58")

static func _beak(c: Node2D, swift: bool, rest: bool) -> void:
	var w := 33 if swift else (21 if rest else 27)
	c.patch([Vector2(12,-7), Vector2(w,0), Vector2(12,7), Vector2(11,0)], INK)
	c.patch([Vector2(14,-4), Vector2(w-3,0), Vector2(14,4)], "ff4a19" if swift else "e77d3d")
	c.patch([Vector2(14,-4), Vector2(w-3,0), Vector2(13,0)], "ff9931" if swift else "fff889")
	c.patch([Vector2(14,-4), Vector2(w-4,0), Vector2(14,-2)], "fffad2")
	if swift:
		c.draw_circle(Vector2(29,0), 3, Color("ffffdd"), true, -1, true)
