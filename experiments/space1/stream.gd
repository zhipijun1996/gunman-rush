extends Node2D
## The time origin for each fruit is the instant it leaves the upper lip.
## World coordinates only. The stream and both curtains are purely visual.

const INK := Color("#101d2a")
const BARK := Color("#243541")
const ORANGE := Color("#fb803e")
const LIGHT := Color("#ffdc93")
const WATER := Color("#6ec0c6")
const FOAM := Color("#c1f4ec")
const WHITE := Color("#f0fff4")
const DEPTH := 17.0
const INTERVAL := 0.82
const FLIGHT := 1.65
const DRIFT := 238.0
const DROP := 0.52
const PHASE := 0.31
const WHOLE_SLOT := 1

var room
var water := PackedVector2Array()
var tree := PackedVector2Array()
var roots: Array[Rect2] = []
const STRANDS := 7
var bends := PackedFloat32Array()
var brim: Vector2
var pool: Vector2
var outlet: Vector2
var t := 0.0
var last_tick := -1

func setup(host) -> void:
	room = host
	for p in room.plan.stream:
		water.append(Vector2(p[0], p[1]))
	for p in room.plan.branches:
		tree.append(Vector2(p[0], p[1]))
	for p in room.plan.roots:
		roots.append(Rect2(p[0], p[1], p[2], p[3]))
	bends.resize(roots.size() * STRANDS)
	for i in range(1, water.size()):
		if water[i].y - water[i - 1].y > 180.0:
			brim = water[i - 1] - Vector2(0, DEPTH)
			pool = water[i] - Vector2(0, DEPTH)
	outlet = water[-2] - Vector2(0, DEPTH)
	queue_redraw()

func _physics_process(delta: float) -> void:
	if room == null or room.atlas or last_tick == room.tick: return
	var here: Vector2 = room.player.position
	if last_tick >= room.tick: bends.fill(0.0)
	# Only strands touching the courier move. Their tips part around the
	# shoulders, then settle individually behind the courier in either direction.
	for i in roots.size():
		var gate := roots[i]
		var strength := 1.0 - smoothstep(0, 29, absf(here.y - clampf(here.y, gate.position.y, gate.end.y)))
		for j in STRANDS:
			var slot := i * STRANDS + j
			var dx := gate.position.x + gate.size.x * (j + .5) / STRANDS - 9 - here.x
			var touch := 1.0 - smoothstep(6, 54, absf(dx))
			var target := (1.0 if dx >= 0 else -1.0) * 48 * touch * strength
			var rate := 32.0 if absf(target) > absf(bends[slot]) else 14.0
			bends[slot] = lerpf(bends[slot], target, 1.0 - exp(-rate * delta))
	last_tick = room.tick
	t = last_tick * delta
	queue_redraw()

func _draw() -> void:
	if room == null: return
	_tree()
	_channel(water[0].x, brim.x)
	_channel(pool.x, outlet.x)
	_fall(brim, pool)
	# Horizontal waterline just above the edge of the receiving shelf.
	draw_line(brim + Vector2(0, 1), brim + Vector2(192, 1), WHITE, 5)
	draw_line(brim + Vector2(4, 14), brim + Vector2(122, 14), FOAM, 3)
	_fall(outlet, water[-1] + Vector2(-15, 90))
	# Run-out on the dry bank ends in a wedge beneath the spray.
	draw_colored_polygon(PackedVector2Array([pool, pool + Vector2(62, 0), pool + Vector2(105, DEPTH),
		pool + Vector2(0, DEPTH)]), WATER)
	_splash(pool, t, 1.0)
	# Crossing zero places a shell at the lip. Include the cohorts upstream
	# and downstream as well, so restarting always shows a populated stream.
	var wave := (t + PHASE) / INTERVAL
	for k in range(-7, 8):
		var index := floori(wave) + k
		_drift((wave - index) * INTERVAL, index)
	for i in roots.size():
		_curtain(roots[i], i * STRANDS)

func _surface(x: float) -> float:
	for i in range(1, water.size()):
		var a := water[i - 1]
		var b := water[i]
		if x < b.x or b.y - a.y > 180: continue
		return remap(x, b.x, a.x, b.y, a.y) - DEPTH + sin(x * .047 + t * 6) * 1.2
	return pool.y

func _channel(source: float, end: float) -> void:
	var line := PackedVector2Array()
	for j in ceili((source - end) / 12.0) + 1:
		var x := maxf(end, source - 12.0 * j)
		line.append(Vector2(x, _surface(x)))
	var bed := line.duplicate()
	for j in line.size():
		bed.append(line[-1 - j] + Vector2(0, DEPTH + 1.5))
	draw_colored_polygon(bed, WATER)
	draw_polyline(line, FOAM, 4)
	var span := source - end
	for i in floori(span / 86.0):
		var x := end + fposmod(131 * i + 23 * sin(i) - t * (90 + (i % 3) * 24), span)
		var right := minf(x + 19 + (i % 4) * 7, source)
		var h := 6.0 + 5 * (i % 2)
		draw_line(Vector2(x, _surface(x) + h), Vector2(right, _surface(right) + h), FOAM, 2.4)

# Tangent to the water at the lip, almost vertical on arrival.
func _bend(a: Vector2, b: Vector2, f: float) -> Vector2:
	return Vector2(lerpf(a.x, b.x, 1 - pow(1 - f, 3.1)), lerpf(a.y, b.y, f * f))

func _fall(a: Vector2, b: Vector2) -> void:
	var curtain := PackedVector2Array()
	var outer := PackedVector2Array()
	var scale := minf(1, (b.y - a.y) / 480)
	for i in 37:
		var f := i / 36.0
		var p := _bend(a, b, f)
		var normal := (_bend(a, b, minf(1, f + .005)) - _bend(a, b, maxf(0, f - .005))).normalized().orthogonal()
		var w := smoothstep(0, .56, f) * scale
		var edge := p + normal * (3 + w * (24 + 3 * sin(22 * f - 8 * t))) * -1
		outer.append(edge)
		curtain.append(p + normal * (DEPTH + 1 + w * (11 + 3 * sin(33 * f - 9 * t))))
	for i in outer.size(): curtain.append(outer[-1 - i])
	draw_colored_polygon(curtain, WATER)
	draw_polyline(outer, FOAM, 3.0)
	for i in 19:
		var f := fposmod(i * .381966 + t * (.69 + i % 4 * .06), 1.0)
		var side := [-32.0, -14.0, -8.0, 3.0, 19.0, 34.0][i % 6] as float
		var points := PackedVector2Array()
		for j in 6:
			var u := maxf(0.0, f - j * (.009 + .004 * (i % 3)))
			var p := _bend(a, b, u)
			p.x += side * scale * smoothstep(.03, .42, u)
			points.append(p)
		if f > .03:
			draw_polyline(points, WHITE if i % 3 == 0 else FOAM, (2.5 if absf(side) > 25 else 6.0) * smoothstep(0, .21, f))

func _splash(origin: Vector2, time: float, size: float) -> void:
	# Triangulate before shrinking the spray. World-space subpixel vertices
	# otherwise collapse together in the last frames of the splash.
	if size < .025: return
	draw_set_transform(origin, 0.0, Vector2.ONE * size)
	var crest := PackedVector2Array()
	for i in 15:
		var x := (i - 7) / 7.0
		var h := (1 - x * x) * (15 + (i % 2) * (24 + 10 * sin(3.2 * i + time * 17)))
		crest.append(Vector2(x * 93, 5 - h))
	draw_colored_polygon(crest, FOAM)
	for i in range(2, 14, 2):
		draw_circle(crest[i] + Vector2(0, 4), (9 + 3 * sin(time * 11 + i)), FOAM)
	draw_line(Vector2(-72, 6), Vector2(70, 6), WHITE, 3)
	for i in 11:
		var f := fposmod(.39 * i + time * 1.8, 1.0)
		var reach := (70 + i % 4 * 13) * (-1 if i % 2 else 1)
		var p := Vector2(reach * (.25 + f * .75), -(29 + i % 4 * 11) * 4 * f * (1 - f))
		draw_circle(p, (2.2 + i % 3), FOAM)
	draw_set_transform(Vector2.ZERO)

func _drift(age: float, index: int) -> void:
	var whole := posmod(index, 4) == WHOLE_SLOT
	var branch := tree[2 if whole else 3]
	var upstream := (branch.x - brim.x) / DRIFT
	var birth := age + upstream
	var p: Vector2
	var angle := 0.0
	if birth < -DROP:
		return
	if birth < 0:
		var u := 1 + birth / DROP
		p = branch.lerp(Vector2(branch.x, _surface(branch.x) - 6), u * u)
		_fruit(p, u, 1.18 - .18 * u)
		return
	if birth < .32:
		_splash(Vector2(branch.x, _surface(branch.x)), birth, .56 * (1 - birth / .32))
	if age < 0:
		p.x = brim.x - age * DRIFT
		p.y = _surface(p.x) - 6 + 1.6 * sin(6 * age + index)
		angle = .15 * sin(7 * age + index)
	elif age < FLIGHT:
		var f := age / FLIGHT
		p = _bend(brim, pool, f)
		p.x -= 34 * sin(PI * f)
		p.y -= 6 + 68 * 4 * f * (1 - f)
		angle = -.12 - TAU * pow(f, 1.75)
		for i in 3:
			var u := maxf(0, f - .017 * (i + 1))
			var tail := _bend(brim, pool, u) - Vector2(34 * sin(PI * u), 5 + 68 * 4 * u * (1 - u))
			draw_circle(tail, 3.3 - .65 * i, FOAM)
	else:
		var elapsed := age - FLIGHT
		if whole:
			_roll(elapsed)
			return
		p = pool + Vector2(-DRIFT * elapsed, -6)
		if p.x < outlet.x:
			var u := (outlet.x - p.x) / 134.0
			if u > 1: return
			p = _bend(outlet, water[-1] + Vector2(-15, 90), u)
			angle = -3 * u
		else:
			p.y = _surface(p.x) - 6 - 22 * sin(PI * minf(1, elapsed / .4))
			angle = .17 * sin(8 * age) - .32 * maxf(0, 1 - elapsed * 3)
	if whole: _fruit(p, angle, 1)
	else: _shell(p, angle)

func _roll(elapsed: float) -> void:
	var gate := roots[1]
	var x := pool.x + elapsed * 161
	if x > gate.end.x + 65: return
	var bounce := maxf(0, 1 - elapsed / .8)
	var y := gate.end.y - 12 - 17 * bounce - 86 * bounce * absf(sin(elapsed * PI / .58))
	_fruit(Vector2(x, y), elapsed * 12, clampf((gate.end.x + 65 - x) / 44, .01, 1))

func _shell(p: Vector2, angle: float) -> void:
	draw_set_transform(p, angle, Vector2.ONE * 1.19)
	var peel := PackedVector2Array([Vector2(-17,-6), Vector2(-5,-2), Vector2(3,-3), Vector2(17,-8),
		Vector2(12,2), Vector2(6,7), Vector2(-2,9), Vector2(-9,6), Vector2(-17,-6)])
	draw_colored_polygon(peel.slice(0, -1), ORANGE)
	draw_polyline(peel, INK, 2.6)
	draw_line(Vector2(-9,-1), Vector2(5,0), LIGHT, 3.0)
	draw_set_transform(Vector2.ZERO)

func _fruit(p: Vector2, angle: float, size: float) -> void:
	draw_set_transform(p, angle, Vector2.ONE * size)
	draw_circle(Vector2.ZERO, 13, INK)
	draw_circle(Vector2.ZERO, 10.6, ORANGE)
	draw_circle(Vector2(-4,-4), 2.6, LIGHT)
	draw_line(Vector2(0,-11), Vector2(4,-17), INK, 3)
	draw_set_transform(Vector2.ZERO)

func _tree() -> void:
	var base := tree[0]
	var fork := base + Vector2(-67, -114)
	var knot := fork + Vector2(-88, -41)
	var high := knot + Vector2(18, -31)
	draw_polyline(PackedVector2Array([base, base + Vector2(-20,-63), fork, knot, tree[2] - Vector2(0,11)]), BARK, 15)
	draw_polyline(PackedVector2Array([fork, high, tree[1] - Vector2(0,9)]), BARK, 11)
	draw_line(high, high + Vector2(28,-41), BARK, 8)
	draw_polyline(PackedVector2Array([base + Vector2(-25,-68), tree[3] - Vector2(0,14), tree[3] + Vector2(-23,8)]), BARK, 9)
	_fruit(tree[1], sin(t * 2.6) * .13, 1.25)
	for j in [2, 3]:
		var tip := tree[j] as Vector2
		var when := (t + PHASE + (tip.x - brim.x) / DRIFT + DROP) / INTERVAL
		var since := when - floorf(when)
		var idx := posmod(floori(when), 4)
		if j == 2: since += posmod(idx - WHOLE_SLOT, 4)
		elif idx == WHOLE_SLOT: since += 1.0
		var ripe := smoothstep(.18, .84, since)
		if ripe > .02: _fruit(tip, .16 * sin(4 * t), ripe * 1.18)

func _curtain(gate: Rect2, offset: int) -> void:
	var width := gate.size.x / STRANDS
	for i in STRANDS:
		var anchor := gate.position + Vector2((i + .5) * width, -2)
		var lean := bends[offset + i]
		var shift := lean / 48.0
		var short := [6.0, 14.0, 8.0, 17.0, 9.0, 12.0, 21.0][i] as float
		var height := gate.size.y - short - 15 * shift * shift
		var strip := PackedVector2Array()
		var edge := PackedVector2Array()
		for j in 16:
			var u := j / 15.0
			var x := -sin(TAU * u + .21 * i) * 9 - 9 * pow(u, 8)
			var p := anchor + Vector2(x + lean * u * (2 - u), u * height)
			var w := width * (.67 - .10 * u) * (1 - pow(u, 13)) + 2.5
			strip.append(p - Vector2(w, 0))
			edge.append(p + Vector2(w, 0))
		for j in edge.size(): strip.append(edge[-j - 1])
		draw_colored_polygon(strip, INK if i % 2 == 0 else BARK)
		if i in [0, 3, 6]:
			# Match the three curls at shoulder height even under the shorter
			# ceiling. Keep them attached to the displaced edge of each strand.
			var start := _strand_point(strip, height, 82) + Vector2(1, -1)
			var bend := _strand_point(strip, height, 27) + Vector2(-22, 4 * shift - (9 if i == 3 else 0))
			var tip := bend + Vector2(-8 + 12 * shift, -17 - 8 * absf(shift))
			var hook := PackedVector2Array()
			for j in 11:
				hook.append(start.bezier_interpolate(start + Vector2(19,26), bend + Vector2(23,2), bend, j / 10.0))
			for j in range(1, 11):
				hook.append(bend.bezier_interpolate(bend + Vector2(-14,3), tip + Vector2(-15,-1), tip, j / 10.0))
			draw_polyline(hook, ORANGE, 5)
			draw_circle(tip, 2.5, ORANGE)

func _strand_point(edge: PackedVector2Array, height: float, above_tip: float) -> Vector2:
	var k := 15.0 * (1.0 - above_tip / height)
	var j := floori(k)
	return edge[j].lerp(edge[j + 1], k - j)
