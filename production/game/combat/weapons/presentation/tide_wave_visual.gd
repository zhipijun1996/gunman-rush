extends RefCounted
## Brass chime, white crest, then translucent green wind. All coordinates are
## in aim space and all timing comes from an accepted action or impact.
const INK := Color("103044")
const DEEP := Color("10606e")
const SEA := Color("10cbba")
const FOAM := Color("acfff2")
const HOT := Color("fffde6")
const SUN := Color("ffce59")

static func _spark(c: Node2D, at: Vector2, size: Vector2, tint: Color) -> void:
	var x := Vector2.RIGHT * size.x
	var y := Vector2.DOWN * size.y
	var d := Vector2.ONE * minf(size.x, size.y) * .25
	c.draw_colored_polygon(PackedVector2Array([at - x, at - d, at - y, at + Vector2(d.x,-d.y),
		at + x, at + d, at + y, at + Vector2(-d.x,d.y)]), tint)

static func _ring(c: Node2D, at: Vector2, radius: Vector2, start: float, arc: float, width: float, tint: Color) -> void:
	var curve := PackedVector2Array()
	for i: int in 25:
		curve.append(at + radius * Vector2.from_angle(start + arc * i / 24.0))
	c.draw_polyline(curve, tint, width)

static func charge(c: Node2D, muzzle: Vector2, axis: Vector2, progress: float) -> void:
	var t := clampf(progress, 0, 1)
	c.draw_set_transform(muzzle + axis * 7, axis.angle())
	var r := 6.0 + 20.0 * (1.0 - t * t)
	var radius := Vector2(.38, 1) * r
	for side: float in [0.0, PI]:
		var turn := side + t * 3.7
		_ring(c, Vector2.ZERO, radius, turn, 2.32, 3, Color(INK,.76))
		_ring(c, Vector2.ZERO, radius, turn, 2.32, 1.6, FOAM)
		_spark(c, radius * Vector2.from_angle(turn + 2.32), Vector2(3,5), SUN)
	for i: int in 10:
		var u := fposmod(i * .618 + t * 1.6, 1.0)
		var dir := Vector2.from_angle(i * 2.4 + t * .65)
		var from := dir * (5 + 36 * (1 - u)) * Vector2(1,.75)
		if from.x < -12: continue
		c.draw_line(from, from - dir * (2 + u * 7), Color(HOT if i%2 else SEA, sin(PI*u)), 2)
	var core := Vector2.RIGHT * 2
	c.draw_circle(core, 6 + t*6, Color(SEA,.32))
	c.draw_circle(core, 3 + t*5, INK)
	c.draw_circle(core, 2 + t*5, SUN)
	_spark(c, core, Vector2(5 + t*8, 5 + t*t*11), HOT)
	c.draw_set_transform(Vector2.ZERO)

static func launch(c: Node2D, muzzle: Vector2, axis: Vector2, t: float) -> void:
	c.draw_set_transform(muzzle, axis.angle())
	var fade := 1.0 - t
	var expand := 1.0 - fade * fade * fade
	var center := Vector2.RIGHT * (6 + 11 * expand)
	var span := Vector2(.37,1) * (6 + 24 * expand)
	_ring(c, center, span, 0, TAU, 3.2, Color(DEEP,fade))
	_ring(c, center, span, 0, TAU, 1.8, Color(HOT,fade))
	for i: int in 8:
		var dir := Vector2.from_angle((i - 3.5) * .42)
		var tip := center + dir * (9 + (20 + sin(i*3.3)*11) * expand)
		c.draw_line(tip - dir * fade * 14, tip, Color(FOAM if i%3 else SUN,fade), 2)
	if t < .47:
		_spark(c, center, Vector2(13,24)*(1-t), Color(HOT,1-t))
	c.draw_set_transform(Vector2.ZERO)

# The front and its displaced edge share their Y values, including when a
# wing is cut off. A strip can never grow past a surviving collision sample.
static func _band(c: Node2D, front: PackedVector2Array, widths: PackedFloat32Array,
		lead: float, back: float, light: Color, shade: Color) -> void:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for i: int in front.size():
		points.append(front[i] + Vector2.RIGHT * lead * widths[i])
		colors.append(light)
	for i: int in range(front.size()-1,-1,-1):
		points.append(front[i] + Vector2.RIGHT * back * widths[i])
		colors.append(shade)
	c.draw_polygon(points, colors)

static func paint(c: Node2D, shot: PlayerProjectile) -> void:
	var samples := shot.tide_wave.front
	if samples.is_empty(): return # Still in the barrel.
	var angle := shot.direction.angle()
	var front := PackedVector2Array()
	var widths := PackedFloat32Array()
	for world: Vector2 in samples:
		var p := c.to_local(world).rotated(-angle)
		front.append(p)
		# Even a severed tip narrows to a point. Keep the blade thick at its centre.
		var edge := mini(front.size()-1, samples.size()-front.size())
		var taper := smoothstep(-.28, minf(2.8, samples.size()*.35), edge)
		widths.append(.13 + .87*taper)
	c.draw_set_transform(Vector2.ZERO, angle)
	var distance := shot.traveled_distance
	var span := front[-1].y - front[0].y
	if span > .5:
		var open := clampf(distance / 45, .15, 1)
		var wake := minf(distance*.74, 101)
		var curl := widths.duplicate()
		for i: int in curl.size():
			curl[i] *= .86 + .18*sin(i*2.7 + shot._age*18)
		_band(c, front, widths, 7, 0, Color(FOAM,0), Color(FOAM,.61))
		_band(c, front, curl, 0, -wake, Color(INK,.98), Color(DEEP,0))
		_band(c, front, curl, 0, -wake*.72, Color(SEA,.93), Color(SEA,0))
		_wind(c, front, shot._age, distance)
		_band(c, front, widths, -20*open, -23*open, Color(FOAM,.9), Color(SEA,.38))
		_band(c, front, widths, 4, -19*open, INK, Color(DEEP,.74))
		_band(c, front, widths, 2, -18*open, FOAM, SEA)
		_band(c, front, widths, 1, -12*open, SUN, Color("f3a232"))
		_band(c, front, widths, 0, -9*open, HOT, HOT)
	else:
		c.draw_circle(Vector2.ZERO, 4, DEEP)
	var pivot := Vector2.LEFT * minf(15, distance*.55)
	_spark(c, pivot, Vector2(minf(19,distance*.65),6), HOT)
	c.draw_set_transform(Vector2.ZERO)

static func _wind(c: Node2D, front: PackedVector2Array, age: float, distance: float) -> void:
	# Roll the strongest streamers back along the inside of the crest.
	for side: int in [0, -1]:
		var p := front[side]
		if absf(p.y)<16: continue
		var bow := minf(distance*.63, 72 + 10 * sin(21 * age + side))
		var curve := PackedVector2Array()
		for j: int in 13:
			var t := float(j)/12
			var lift := .16*sin(t*PI) + .07*sin(t*TAU+age*17)*sin(t*PI)
			curve.append(p + Vector2(-bow*t, -p.y * (.07+lift+.16*t)))
		c.draw_polyline(curve, Color(DEEP,.81), 4)
		c.draw_polyline(curve, Color(FOAM,.95), 2)
		_spark(c, curve[-1],Vector2(6,3),SUN)
	for i: int in 15:
		var t := fposmod(age * 3.85 + i * .382, 1)
		var u := (.04 + .92 * fposmod(i * .577,1)) * (front.size()-1)
		var k := floori(u)
		var p := front[k].lerp(front[k+1],u-k)
		var length := minf(distance*.7, 121)
		var tail := p - Vector2.RIGHT * length * (.17 + t*.83)
		var bend := Vector2(0,-p.y * t * (.34 + .11*sin(i*7.6)))
		var tip := tail + Vector2.RIGHT * minf(31,length * .17) + bend*.55
		var tint := SUN if i % 4 == 0 else FOAM
		var opacity := .85 * sin(t*PI)
		c.draw_line(tail+bend, tip, Color(DEEP,opacity*.63),3)
		c.draw_line(tail+bend, tip, Color(tint,opacity),1.55)
		if i % 4 == 0:
			_spark(c, tail+bend, Vector2(6,3), Color(HOT,opacity))

static func contact(c: Node2D, at: Vector2, axis: Vector2, t: float) -> void:
	c.draw_set_transform(at,axis.angle())
	var fade := 1.0 - t
	var expand := 1.0 - fade*fade
	for side: float in [0.0,PI]:
		var turn := side + 1.1*t
		var radius := Vector2(.58,1) * (7+expand*24)
		_ring(c, Vector2.ZERO, radius, turn, 2.4, 3, Color(DEEP,fade))
		_ring(c, Vector2.ZERO, radius, turn, 2.4, 1.6, Color(FOAM,fade))
	for i: int in 11:
		var dir := Vector2.from_angle(PI+(i-5)*.34)
		var point := dir * (4 + expand * (27+11*sin(i*4.71)))
		c.draw_line(point,point-dir*fade*13,Color(SUN if i%2 else FOAM,fade),2)
	if t < .5:
		_spark(c,Vector2.ZERO,Vector2(18,29)*(1-t),Color(HOT,1-t*2))
	c.draw_set_transform(Vector2.ZERO)
