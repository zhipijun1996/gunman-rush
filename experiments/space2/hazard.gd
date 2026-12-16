extends Node2D
## Field beetle. Pin its carapace for a high start, or draw it into the hollow.
## It always yields to the player. Nothing moving can shove or crush them.
const PERCH := Vector2(2100,1380)
const STONE := Vector2(1818,1680)
const WARN := 0.72
const RADIUS := 22.0
const HEIGHT := 42.0
const INK := Color("17383b")
const DEEP := Color("2b5341")
const TEAL := Color("629446")
const LIGHT := Color("cce78c")
const EYE := Color("fff6c5")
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
			# The escape ledge is just above the beetle's sight line. A runner
			# on the completed ferry can pass without ever luring it down.
			if Rect2(1770,1365,555,335).has_point(p) or Rect2(1856,1310,469,55).has_point(p):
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
	var warning := age / WARN if phase == REAR else 0.0
	var surge := phase in [RUN, DASH] and not pinned
	var tuck := phase in [HOP, DROP, REST]
	var shifting := sin(55.0 * clock) * warning * 1.5
	if phase not in [HOP, DROP]:
		draw_line(Vector2(-25,-1),Vector2(25,-1),Color("16383173"),4)
	if not tuck:
		for i in 3:
			var x := -14.0 + i*13
			var kick := sin(clock*39.0+i*2.5) * (5 if surge else 0)
			var foot := Vector2(x+5+kick,-2-absf(kick))
			var points := PackedVector2Array([Vector2(x,-17),foot+Vector2(-4,-2),foot])
			draw_polyline(points,INK,6)
			draw_polyline(points,LIGHT,2)
		# Both feelers dip toward the empty landing before the rush.
		for i in 2:
			var curl := sin(clock*4.2 + i) * 2.0 if phase == WATCH else 0.0
			var tip := Vector2(-31-7*i-5*warning,-39+11*i+warning*13+curl)
			var line := PackedVector2Array([Vector2(-17,-22),tip+Vector2(6,5),tip])
			draw_polyline(line,INK,4)
			draw_polyline(line,LIGHT,1.5)
			draw_rect(Rect2(tip-Vector2(3,3),Vector2(6,6)),INK)
			draw_rect(Rect2(tip-Vector2(2,2),Vector2(4,4)),EYE)
	var toe := 0 if tuck else -6
	var body_shape := PackedVector2Array([Vector2(-22,-42),Vector2(22,-42),
		Vector2(22,-32),Vector2(25,-15),Vector2(18,toe),Vector2(-18,toe),
		Vector2(-24,-13),Vector2(-22,-29),Vector2(-22,-42)])
	draw_colored_polygon(body_shape,DEEP)
	draw_polyline(body_shape,INK,3)
	# The leaf veins move, the load-bearing rim stays flat and still.
	draw_set_transform(Vector2(shifting,0))
	var wing := PackedVector2Array([Vector2(-10,-39),Vector2(20,-39),Vector2(22,-18),
		Vector2(17,-9),Vector2(-9,-12),Vector2(-13,-26)])
	draw_colored_polygon(wing,TEAL)
	draw_line(Vector2(16,-38),Vector2(-5,-14),LIGHT,2)
	for i in 2:
		var x := 11 - 7 * i
		var y := -32 + 8 * i
		draw_line(Vector2(x,y),Vector2(x+8,y),LIGHT,2)
		draw_line(Vector2(x,y),Vector2(x,y-6),LIGHT,2)
	if not tuck:
		draw_circle(Vector2(-17,-21),7,INK)
		draw_circle(Vector2(-18,-22),4+warning*1.8,EYE)
		draw_rect(Rect2(-22,-24,3,5),INK)
		if warning > 0:
			for i in 2:
				var pos := Vector2(-48-i*11,-18)
				var chevron := PackedVector2Array([pos+Vector2(5,-5),pos,pos+Vector2(5,5)])
				draw_polyline(chevron,Color(INK,warning),5)
				draw_polyline(chevron,Color(EYE,warning),2)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-22,-42,44,5),LIGHT if phase != REST else Color("95f1cb"))
	draw_rect(Rect2(-22,-42,44,2),EYE)
	if surge:
		for i in 2:
			draw_line(Vector2(26,-21+i*9),Vector2(39+i*8,-21+i*9),LIGHT,2)
	if pulse > 0.0:
		for side in [-1,1]:
			draw_line(Vector2(side*(45-pulse*23),-5),Vector2(side*(53-pulse*24),-10),Color(LIGHT,pulse),2)
