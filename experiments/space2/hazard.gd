extends Node2D
## Shore crab. Pin its carapace for a high start, or draw it into the hollow.
## It always yields to the player. Nothing moving can shove or crush them.
const PERCH := Vector2(2100,1380)
const STONE := Vector2(1818,1680)
const WARN := 0.72
const RADIUS := 22.0
const HEIGHT := 42.0
const INK := Color("12283b")
const DEEP := Color("225269")
const TEAL := Color("359398")
const LIGHT := Color("81e3d6")
const EYE := Color("ffb860")
enum { WATCH, REAR, RUN, HOP, DASH, DROP, REST }
var room
var body: StaticBody2D
var phase := WATCH
var age := 0.0
var clock := 0.0
var pinned := false
var pulse := 0.0

func setup(host) -> void:
	room = host
	body = host.add_box(Rect2(PERCH - Vector2(RADIUS, HEIGHT), Vector2(2 * RADIUS, HEIGHT)))
	z_index = 6
	reset(true)

func reset(fresh := true) -> void:
	_set_phase(WATCH if fresh or phase == WATCH else REST)
	position = PERCH if phase == WATCH else STONE
	clock = 0.0
	pulse = 0.0
	pinned = false
	_sync()

func _set_phase(next: int) -> void:
	phase = next
	age = 0.0
	# Falling shells and the settled stepping stone are safe from below.
	var one_way := phase in [HOP, DASH, DROP, REST]
	body.get_node("CollisionShape2D").one_way_collision = one_way
	if one_way and not body.is_in_group(&"one_way_platform"):
		body.add_to_group(&"one_way_platform")
	elif not one_way and body.is_in_group(&"one_way_platform"):
		body.remove_from_group(&"one_way_platform")

func _sync() -> void:
	body.position = position - Vector2(0, HEIGHT / 2)
	queue_redraw()

func advance(delta: float) -> void:
	var p: Vector2 = room.player.position
	clock += delta
	age += delta
	pulse = maxf(0.0, pulse - delta * 4.0)
	pinned = false
	match phase:
		WATCH:
			if Rect2(1770,1205,555,495).has_point(p):
				_set_phase(REAR)
		REAR:
			if age >= WARN:
				_set_phase(RUN)
		RUN, DASH:
			var rim := 1953.0 if phase == RUN else 1881.0
			var next := maxf(rim, position.x - 268.0 * delta)
			# Stop when ridden or face to face. Resume as soon as they hop.
			var ahead := p.x >= next - RADIUS - 12.1 and p.x < position.x + RADIUS + 12
			var on_top := absf(p.y - (position.y - HEIGHT - 18)) <= 1
			var in_front := p.y >= position.y - HEIGHT - 18 and p.y < position.y + 18
			if ahead and (on_top or (phase == RUN and in_front)):
				pinned = true
			else:
				position.x = next
				if next == rim:
					_set_phase(HOP if phase == RUN else DROP)
		HOP, DROP:
			var hop := phase == HOP
			var t := minf(1.0, age / (0.30 if hop else 0.38))
			var start := Vector2(1953,1380) if hop else Vector2(1881,1500)
			var end := Vector2(1942,1500) if hop else STONE
			position = start + (end - start) * Vector2(t,t*t)
			if t == 1.0:
				_set_phase(DASH if hop else REST)
				pulse = 1.0
	_sync()

func _draw() -> void:
	var warning := age/WARN if phase == REAR else 0.0
	var surge := phase in [RUN,DASH] and not pinned
	var tuck := phase in [HOP,DROP,REST]
	var bob := sin(clock*3.9) if phase == WATCH else 0.0
	var shift := sin(55*clock)*warning*1.5
	var shell := Vector2(shift, bob + warning*3 + pulse*3)
	if phase not in [HOP, DROP]:
		draw_line(Vector2(-25,-1),Vector2(25,-1),Color("0a1b3288"),4,true)
	if not tuck:
		for i in 3:
			var x := -14.0 + i*13
			var kick := sin(clock*39+i*2.5) * (5 if surge else 0)
			var foot := Vector2(x+5+kick,-2-absf(kick))
			var points := PackedVector2Array([Vector2(x,-17),foot+Vector2(-4,-2),foot])
			draw_polyline(points,INK,6,true)
			draw_polyline(points,LIGHT,2,true)
		var tip := Vector2(-32-8*warning,-11-6*warning)
		draw_line(Vector2(-11,-17),tip,INK,8,true)
		draw_line(Vector2(-11,-17),tip,TEAL,4,true)
		draw_colored_polygon(PackedVector2Array([tip+Vector2(-10,-8),tip+Vector2(4,-3),tip+Vector2(3,4),tip+Vector2(-10,2),tip+Vector2(-2,-2)]),LIGHT)
	draw_set_transform(shell)
	var outline := PackedVector2Array([Vector2(-24,-14),Vector2(-23,-29),Vector2(-17,-41),Vector2(8,-42),Vector2(20,-33),Vector2(25,-16),Vector2(17,-7),Vector2(-15,-6),Vector2(-24,-14)])
	if tuck:
		outline[5].y = -4
		outline[6].y = 0
		outline[7].y = 0
	draw_colored_polygon(outline,DEEP)
	draw_polyline(outline,INK,4,true)
	draw_colored_polygon(PackedVector2Array([outline[1],outline[2],outline[3],outline[4],outline[5],Vector2(6,-24)]),TEAL)
	draw_polyline(PackedVector2Array([outline[1],outline[2],outline[3],outline[4]]),LIGHT,3,true)
	for i in 2:
		var x := 3.0+i*7
		draw_line(Vector2(x,-32),Vector2(x+5,-24),LIGHT,1.7,true)
	if not tuck:
		draw_circle(Vector2(-16,-20),6,INK)
		draw_circle(Vector2(-18,-21),3.5+warning*2,EYE)
		draw_circle(Vector2(-19,-22),1.4,Color.WHITE)
	if surge:
		for i in 2:
			draw_line(Vector2(26,-21+i*9),Vector2(39+i*8,-21+i*9),LIGHT,1.5,true)
	if pulse > 0.0:
		for side in [-1,1]:
			draw_line(Vector2(side*(45-pulse*23),-5),Vector2(side*(53-pulse*24),-10),Color(LIGHT,pulse),2,true)
