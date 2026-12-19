extends Node2D
## P11 laboratory. The deck has one real one-way body. The passenger moves
## solely via PlayerMotor's normal floor, jump and recoil handling.
const WEST := Vector2(800, 518)
const LEFT := Vector2(1500, 768)
const RIGHT := Vector2(2600, 768)
const EAST := Vector2(2810, 768)
const AXLE := Vector2(0, 22)
const COPPER := Color("d77346")
const GOLD := Color("ffcc70")
const INK := Color("182330")
const HOLD := 40
const RING := 44

class Deck extends WorldCarrierSurface:
	func _draw() -> void:
		draw_rect(Rect2(-200,-6,400,12), COPPER)
		for i in range(-184,185,16):
			draw_rect(Rect2(i,1,9,2), Color("783f35"))
		draw_rect(Rect2(-200,-6,400,4), GOLD)
		for side in [-1,1]:
			var p := Vector2(186*side,16)
			draw_rect(Rect2(p.x-14,5,28,12), COPPER)
			draw_circle(p,14,COPPER)
			draw_circle(p,8,GOLD)
			draw_circle(p,5,INK)
		var hub := Vector2(0,16)
		draw_colored_polygon(PackedVector2Array([Vector2(-56,6),Vector2(-31,29),
				Vector2(31,29),Vector2(56,6)]), COPPER)
		draw_circle(hub,13,INK)
		draw_circle(hub,9,GOLD)
		draw_circle(hub+Vector2.from_angle(position.x/13)*5,3,INK)

# Each seat carries a real-time visual cue. The clapper trails the contact
# even if the deck has already passed the socket.
var struck := {}
var clock := 0
var deck := Deck.new()
var state := "dock"
var age := 0
var at := EAST
var westbound := true
var ready_to_board := true

func install(session: OrdinaryRoomSession) -> void:
	z_index = -5
	process_physics_priority = -101
	westbound = session.state.value.entry != "d012"
	at = EAST if westbound else WEST
	deck.name = "BellDeck"
	deck.platform_size = Vector2(400,12)
	deck.position = at + Vector2(0,6)
	deck.one_way = true
	deck.controller = session.controller
	add_child(deck)
	# While crossing the crest, retain the landing shelf and deck at the
	# bottom of the view. The ordinary camera handles easing, headroom and
	# reversal. Its follow target is unrestricted below the crest.
	session.camera.zones.zones.append({
		"id":"bell_crest", "profile":"bounded_follow", "priority":1, "zoom":1.4,
		"trigger":[1810,0,500,632], "display":[0,0,3400,1175],
		"anchor":[2060,840], "follow_range":[-1,300]
	})

func _transition(next: String) -> void:
	state = next
	age = 0

func _physics_process(dt: float) -> void:
	clock += 1
	age += 1
	var near := RIGHT if westbound else LEFT
	var far := LEFT if westbound else RIGHT
	var end := WEST if westbound else EAST
	match state:
		"dock":
			if not deck.carries_player():
				ready_to_board = true
			elif ready_to_board:
				struck.clear()
				_transition("approach")
		"approach":
			at = at.move_toward(near,195.0*dt)
			if at == near:
				struck[near] = clock
				_transition("wait" if deck.carries_player() else "through")
		"wait":
			if age >= HOLD or not deck.carries_player():
				_transition("through")
		"through":
			at = at.move_toward(far,300.0*dt)
			if at == far:
				struck[far] = clock
				_transition("ring")
		"ring":
			if age >= RING:
				_transition("climb")
		"climb":
			# Keep the trailer in reach until its ear passes the lower ledge.
			var speed := lerpf(170.0,410.0,smoothstep(50.0,95.0,age))
			if not westbound:
				speed = lerpf(170.0,330.0,smoothstep(0.0,1.0,age*dt))
			at = at.move_toward(end,speed*dt)
			if at == end:
				westbound = not westbound
				ready_to_board = false
				_transition("dock")
	deck.position = at + Vector2(0,6)
	queue_redraw()

func _draw() -> void:
	draw_polyline(PackedVector2Array([WEST+AXLE,LEFT+AXLE,RIGHT+AXLE,EAST+AXLE]),Color("627780"),3)
	for socket in [WEST,EAST]:
		draw_circle(socket+AXLE,10,INK)
		draw_circle(socket+AXLE,10,Color("b89071"),false,3)
	_seat(LEFT)
	_seat(RIGHT)

func _seat(socket: Vector2) -> void:
	var p := socket + AXLE
	var elapsed := clock - int(struck.get(socket,-100))
	var decay := clampf(1.0-elapsed/68.0,0,1)
	var active := at == socket and state in ["wait","ring"]
	var tint := Color("b89071").lerp(GOLD,1.0 if active else decay)
	draw_circle(p,24,INK)
	draw_circle(p,23,tint,false,4)
	draw_circle(p,6,tint)
	if active:
		var remain := 1.0 - float(age)/(HOLD if state=="wait" else RING)
		draw_arc(p,29,PI/2-PI*remain,PI/2+PI*remain,48,Color("fff7b1"),4)
	if elapsed < 19:
		for side in [0.0,PI]:
			draw_arc(p,31+elapsed*1.3,side-.54,side+.54,12,Color(GOLD,1.0-elapsed/19.0),3)
	var incoming := signf(at.x-socket.x)*clampf(1.0-absf(at.x-socket.x)/144.0,0,1)
	# After the swing, the bell stays cocked in the direction of travel
	# until the next boarding, distinguishing a spent seat from an empty one.
	var angle := -incoming*.24
	if struck.has(socket):
		var to_left := westbound if state != "dock" else not westbound
		angle = (sin(elapsed*.24)*decay*.84 + (1.0-decay)*.52) * (1 if to_left else -1)
	draw_set_transform(p+Vector2(0,24),angle)
	draw_line(Vector2.ZERO,Vector2(0,9),tint,4)
	draw_circle(Vector2(0,16),10,COPPER)
	draw_colored_polygon(PackedVector2Array([Vector2(-10,16),Vector2(-14,26),
			Vector2(14,26),Vector2(10,16)]), COPPER)
	draw_circle(Vector2(0,28).rotated(-angle*.35),4,tint)
	draw_line(Vector2(-14,25),Vector2(14,25),tint,4)
	draw_set_transform(Vector2.ZERO)
