extends Node2D
## Each bell commits once. Re-entry settles its machinery without replaying transients.
signal bell_struck(side: String)
signal dock_raised(side: String)
signal shortcut_raised
signal bridge_opened

enum { READY, BLOWING, DOCKED }
enum { CLOSED, WINDWARD, UNLATCHING, OPEN }
const START := 0.2
const RELEASE := 0.58
const HOIST := 0.45
const EXTEND := 0.55
const REACH := 160.0

var room
var bells := {}
var bell_count := 0
var bridge_state := CLOSED
var shortcut_open := false
var _bridge: CollisionShape2D
var _bridge_rect: Rect2
var _bridge_time := 0.0
var _shortcut: Array[Dictionary] = []
var _extension := 0.0
var _clock := 0.0

func _point(pair: Array) -> Vector2:
	return Vector2(pair[0], pair[1])

func _board(spec: Array) -> Dictionary:
	var rect := Rect2(spec[0],spec[1],spec[2],spec[3])
	var body: StaticBody2D = room.add_box(rect, true)
	return {"rect":rect, "shape":body.get_node("CollisionShape2D")}

func setup(host) -> void:
	room = host
	var a := _point(room.layout.bridge[0])
	var b := _point(room.layout.bridge[1])
	_bridge_rect = Rect2(a,Vector2(b.x-a.x,13))
	_bridge = room.add_box(_bridge_rect).get_node("CollisionShape2D")
	for side in ["R","L"]:
		var spec: Dictionary = room.layout[side]
		var path: Array[Vector2] = []
		for pair in spec.path:
			path.append(_point(pair))
		bells[side] = {
			"pos":_point(spec.bell), "path":path, "board":_board(spec.dock),
			"dir":-1 if side == "R" else 1, "state":READY,
			"speed":302.0 if side == "R" else 190.0,
		}
	for board in room.layout.shortcut:
		_shortcut.append(_board(board))
	room.actor.shoot_ability.shot_fired.connect(_on_shot)
	reset(true)

func reset(fresh := false) -> void:
	_clock = 0.0
	bell_count = 0
	for s in bells.values():
		var on: bool = not fresh and s.state != READY
		s.state = DOCKED if on else READY
		s.age = 5.0 if on else 0.0
		s.hoist = HOIST if on else 0.0
		s.wave = s.path[-1] if on else s.pos
		s.board.shape.disabled = not on
		if on: bell_count += 1
	bridge_state = OPEN if bells.R.state == DOCKED else CLOSED
	_bridge.disabled = bridge_state == OPEN
	_bridge_time = 1.0 if _bridge.disabled else 0.0
	shortcut_open = bell_count == 2
	_extension = EXTEND if shortcut_open else 0.0
	for board in _shortcut:
		board.shape.disabled = not shortcut_open

func _on_shot(aim: Vector2, _packet: int) -> void:
	# Use the accepted event before the controller moves the body this tick.
	var origin: Vector2 = room.player.position
	for side in bells:
		var s: Dictionary = bells[side]
		if s.state != READY or -aim.x*s.dir < 0.57: continue
		var dx: float = s.pos.x - origin.x
		if -dx*s.dir < 14.0 or absf(dx) > REACH: continue
		var hit := origin + aim*(dx/aim.x)
		if absf(hit.y - s.pos.y) > 30.0: continue
		var ray := PhysicsRayQueryParameters2D.create(origin,hit,1,[room.player.get_rid()])
		if not get_world_2d().direct_space_state.intersect_ray(ray).is_empty(): continue
		if not room.remember("bell_" + side): return
		s.state = BLOWING
		s.origin = origin
		s.hit = hit
		bell_count += 1
		bell_struck.emit(side)
		return

func advance(dt: float) -> void:
	_clock += dt
	for side in bells:
		var s: Dictionary = bells[side]
		if s.state == READY: continue
		s.age += dt
		if s.state == DOCKED: continue
		# Pace the gust by horizontal distance so it stays with a running player.
		s.wave = _on_route(s, maxf(0.0, s.age-START)*s.speed)
		if s.wave == s.path[-1]:
			s.hoist = minf(HOIST, s.hoist + dt)
			if s.hoist == HOIST:
				s.board.shape.disabled = false
				s.state = DOCKED
				dock_raised.emit(side)
	_advance_bridge(dt)
	if not shortcut_open and bells.L.state == DOCKED and bells.R.state == DOCKED:
		_extension = minf(EXTEND, _extension + dt)
		if _extension == EXTEND:
			shortcut_open = true
			for board in _shortcut:
				board.shape.disabled = false
			shortcut_raised.emit()

func _on_route(s: Dictionary, distance: float) -> Vector2:
	var path: Array[Vector2] = s.path
	for i in range(1,path.size()):
		var span := absf(path[i].x-path[i-1].x)
		if distance < span:
			return path[i-1].lerp(path[i],distance/span)
		distance -= span
	return path[-1]

func _advance_bridge(dt: float) -> void:
	if bridge_state == CLOSED and bells.R.wave.x <= _bridge_rect.end.x:
		bridge_state = WINDWARD
	if bridge_state == WINDWARD and bells.R.wave.x <= _bridge_rect.position.x:
		bridge_state = UNLATCHING
	if bridge_state == UNLATCHING or bridge_state == OPEN:
		_bridge_time += dt
	if bridge_state == UNLATCHING and _bridge_time >= RELEASE:
		bridge_state = OPEN
		_bridge.disabled = true
		_bridge_time = 0.0
		bridge_opened.emit()
