extends Node2D
## Field beetle. Pin its carapace for a high start, or draw it into the hollow.
## It always yields to the player. Nothing moving can shove or crush them.
const PERCH := Vector2(2100,1380)
const STONE := Vector2(1818,1680)
const WARN := 0.72
const RADIUS := 22.0
const HEIGHT := 42.0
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
				if room.remember("beetle"): _set_phase(REAR)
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
