extends Node2D
## Two independent downhill runs. Only the bridge and docked shells collide.
## In-room progress survives changing entrances, including interrupted rolls.
enum { WAITING, ROCKING, ROLLING, FLYING, LANDED, TAKEN }
enum { SOLID, STRESSED, CRACKING, BROKEN }
const RADIUS := 32.0
const WINDUP := 0.32
const RELEASE := 0.53
const FLIGHT := 0.78
const GRAVITY := 2260.0
const CAP := Vector2(88, 10)

var room
var shells := {}
var small_count := 0
var big_count := 0
var bridge_state := SOLID
var _clock := 0.0
var _left: Vector2
var _right: Vector2
var _bridge: CollisionPolygon2D
var _time_on_bridge := 0.0
var _items: Array[Vector2] = []
var _picked := {}
var _effects: Array[Dictionary] = []

func _point(pair: Array) -> Vector2:
	return Vector2(pair[0], pair[1])

func setup(host) -> void:
	room = host
	for pair in room.layout.items:
		_items.append(_point(pair))
	_left = _point(room.layout.bridge[0])
	_right = _point(room.layout.bridge[1])
	var body := StaticBody2D.new()
	_bridge = CollisionPolygon2D.new()
	var depth := Vector2(0, 13)
	_bridge.polygon = PackedVector2Array([_left, _right, _right + depth, _left + depth])
	body.add_child(_bridge)
	add_child(body)
	for side in ["R","L"]:
		var spec: Dictionary = room.layout[side]
		var path: Array[Vector2] = []
		for pair in spec.path:
			path.append(_point(pair) - Vector2(0, RADIUS))
		var dock := _point(spec.dock)
		var platform: StaticBody2D = room.add_box(Rect2(dock - Vector2(CAP.x/2,0), CAP), true)
		shells[side] = {
			"path":path, "dock":dock, "reward":_point(spec.reward),
			"cap":platform.get_node("CollisionShape2D"), "dir":-1 if side=="R" else 1,
			"state":WAITING
		}
	reset(true)

func reset(fresh := false) -> void:
	_clock = 0.0
	_effects.clear()
	if fresh:
		_picked.clear()
		small_count = 0
		big_count = 0
	for s in shells.values():
		if fresh or s.state == WAITING:
			s.merge({"state":WAITING, "pos":s.path[0], "gem":s.path[0], "angle":0.0,
				"age":0.0, "speed":0.0, "air":0.0, "segment":0, "bump":0.0}, true)
			s.cap.disabled = true
		else:
			s.state = TAKEN if s.state == TAKEN else LANDED
			s.age = 2.0
			s.pos = s.dock + Vector2(0,RADIUS)
			s.gem = s.reward
			s.angle = 0.0
			s.bump = 0.0
			s.cap.disabled = false
	bridge_state = SOLID if shells.R.state == WAITING else BROKEN
	_bridge.disabled = bridge_state == BROKEN
	_time_on_bridge = 2.0 if _bridge.disabled else 0.0
	room.collected = big_count > 0
	queue_redraw()

func _touch(p: Vector2, at: Vector2, radius: float) -> bool:
	var bounds := Rect2(p - Vector2(12,18), Vector2(24,36))
	return (at - at.clamp(bounds.position, bounds.end)).length_squared() <= radius*radius

func advance(dt: float) -> void:
	_clock += dt
	var p: Vector2 = room.player.position
	for i in range(_effects.size()-1,-1,-1):
		_effects[i].t += dt
		if _effects[i].t >= 0.55: _effects.remove_at(i)
	for i in _items.size():
		if not _picked.has(i) and _touch(p,_items[i],10):
			_picked[i] = true
			small_count += 1
			_burst(_items[i], 0.55)
	for s in shells.values():
		_advance_shell(s,p,dt)
	if bridge_state >= STRESSED:
		_time_on_bridge += dt
		if bridge_state == CRACKING and _time_on_bridge >= RELEASE:
			bridge_state = BROKEN
			_bridge.disabled = true
			_time_on_bridge = 0.0
	queue_redraw()

func _burst(at: Vector2, strength: float) -> void:
	_effects.append({"pos":at,"t":0.0,"power":strength})

func _advance_shell(s: Dictionary, p: Vector2, dt: float) -> void:
	s.age += dt
	s.bump = move_toward(s.bump,0.0,dt)
	match s.state:
		WAITING:
			var offset: Vector2 = p - s.pos
			if offset.y < 38 and offset.length() < 89:
				s.state = ROCKING
				s.age = 0.0
				_burst(s.pos, 0.85)
		ROCKING:
			s.angle = -s.dir * 0.23 * sin(PI*s.age/WINDUP)
			if s.age >= WINDUP:
				s.state = ROLLING
				s.speed = 46.0
				s.age = 0.0
		ROLLING:
			_roll(s,dt)
			if s.dir < 0:
				if bridge_state == SOLID and s.pos.x <= _right.x:
					bridge_state = STRESSED
					_time_on_bridge = 0.0
				if bridge_state == STRESSED and s.pos.x < _left.x - RADIUS:
					bridge_state = CRACKING
					_time_on_bridge = 0.0
		FLYING:
			var t := minf(1.0,s.age / FLIGHT)
			var origin: Vector2 = s.pos - Vector2(0,8)
			s.gem = origin.lerp(s.reward,t) - Vector2(0,4*t*(1-t)*166.0)
			if t >= 1.0:
				s.state = LANDED
				s.age = 0.0
				_burst(s.reward,0.9)
	if s.state <= ROLLING:
		var lift: float = sin(PI*s.bump/0.26) * (6.0 + 0.3*s.segment)
		s.gem = s.pos + Vector2(sin(s.angle)*7, 5.0 + cos(s.angle)*4 - lift)
	elif s.state <= LANDED and _touch(p,s.gem,16):
		s.state = TAKEN
		big_count += 1
		room.collected = true
		_burst(s.gem,1.65)

func _roll(s: Dictionary, dt: float) -> void:
	var path: Array[Vector2] = s.path
	var last := path.size()-1
	var step := dt
	var limit := 240.0
	if s.dir < 0:
		limit = lerpf(221,381,smoothstep(1090,1470,s.pos.x))
	s.speed = move_toward(s.speed,limit,dt*(285 if s.dir < 0 else 570))
	# Paths alternate horizontal runs and ballistic drops from each lip.
	# Tight steps need the shell to turn the corner before dropping straight.
	while dt > 0 and s.segment < last:
		var start := path[s.segment]
		var end := path[s.segment+1]
		var span := end - start
		var duration: float
		var spent: float
		if span.y > 0:
			duration = sqrt(2*span.y/GRAVITY)
			spent = minf(dt,duration-s.air)
			s.air += spent
			var u: float = s.air/duration
			var progress: float = 1.0 - pow(1.0-u,4) if absf(span.x) < 2*RADIUS else u + 0.28*u*(1-u)
			s.pos = start + Vector2(span.x*progress,span.y*u*u)
			if s.air < duration: break
			s.air = 0.0
			s.bump = 0.26
			_burst(end + Vector2(0,RADIUS),0.65)
		else:
			duration = s.pos.distance_to(end)/s.speed
			spent = minf(duration,dt)
			s.pos = s.pos.move_toward(end,spent*s.speed)
			if spent < duration: break
		s.pos = end
		s.segment += 1
		dt -= spent
	s.angle += s.dir * s.speed * step / RADIUS
	if s.segment == last:
		s.state = FLYING
		s.age = 0.0
		s.angle = 0.0
		s.cap.disabled = false
		s.gem = s.pos - Vector2(0,8)
		_burst(s.dock,1.15)

const INK := Color("162438")
const GOLD := Color("ffb343")
const PEARL := Color("fff5b8")
const COPPER := Color("c68651")
const MINT := Color("81e3d6")

func _draw() -> void:
	_draw_bridge()
	for s in shells.values():
		_draw_shell(s)
	for i in _items.size():
		if _picked.has(i): continue
		var p := _items[i]
		var phase := _clock * 3.8 + i * 1.2
		_draw_pearl(p + Vector2(0,1.7*sin(phase)),5.4)
		var t := fposmod(_clock*1.25 + i*0.37, 1.0)
		draw_circle(p + Vector2(3*sin(phase),7+t*16),1.25,Color(PEARL,0.7*sin(PI*t)))
	for effect in _effects:
		_draw_burst(effect)

func _draw_pearl(p: Vector2, r: float) -> void:
	for i in range(1,4):
		draw_circle(p,r*(1.3 + 0.56*i),Color(GOLD,0.062))
	draw_circle(p,r + 1.4,INK,true,-1,true)
	draw_circle(p,r,GOLD,true,-1,true)
	draw_circle(p - Vector2.ONE*r*0.14,0.73*r,Color("ffdb6a"),true,-1,true)
	draw_circle(p - Vector2.ONE*r*0.30,0.32*r,Color.WHITE,true,-1,true)
	if r > 8:
		draw_arc(p,r-0.4,-PI,PI,46,PEARL,1.6,true)

func _draw_shell(s: Dictionary) -> void:
	var p: Vector2 = s.pos
	var docked: bool = not s.cap.disabled
	if s.state == ROCKING:
		draw_arc(p,34+s.age*50,0,TAU,48,Color(PEARL,1-s.age/WINDUP),2,true)
	if s.state == ROLLING:
		var tangent: Vector2 = (s.path[s.segment+1]-s.path[s.segment]).normalized()
		var cross := tangent.orthogonal()
		for i in [-1,1]:
			var side: Vector2 = p + cross*23*i
			draw_line(side - tangent*59,side - tangent*22,Color(GOLD,0.44),1.5,true)
	var rim := Color("738d98") if docked else Color("ed9045")
	var edge := MINT if docked else Color("ffd077")
	draw_circle(p,32.0,Color(INK,0.80),true,-1,true)
	draw_arc(p,28.2,0,TAU,64,rim,6,true)
	draw_arc(p,31.5,0,TAU,64,edge,1.6,true)
	draw_arc(p,23,0,TAU,64,Color(edge,0.66),1.8,true)
	for j in 5:
		var a: float = s.angle + TAU*j/5
		var u := Vector2.from_angle(a)
		draw_line(p+u*24,p+u*31,INK,2,true)
		draw_arc(p,28.5,a+0.13,a+0.52,10,edge,2.4,true)
	if docked:
		var a: Vector2 = s.dock - Vector2(44,0)
		var b: Vector2 = s.dock + Vector2(44,0)
		draw_colored_polygon(PackedVector2Array([a,b,b+Vector2(-9,10),a+Vector2(9,10)]),Color("359398"))
		draw_line(a+Vector2(0,2),b+Vector2(0,2),MINT,4)
		for j in [-1,1]:
			var hinge := p+Vector2(j*22,-24)
			draw_line(hinge,p,Color("456272"),5,true)
		draw_circle(p,6,MINT,true,-1,true)
		draw_circle(p,3,INK,true,-1,true)
	if s.state == TAKEN: return
	var gem: Vector2 = s.gem
	if s.state == WAITING:
		gem += Vector2(0,sin(_clock*3)*3)
	elif s.state == FLYING:
		for j in range(6,0,-1):
			var t := maxf(0.0,(s.age-j*0.021)/FLIGHT)
			var tail := (p - Vector2(0,8)).lerp(s.reward,t)-Vector2(0,4*t*(1-t)*166)
			draw_circle(tail,10-j,Color(GOLD,0.47-j*0.06))
	elif s.state == LANDED:
		gem += Vector2(0,sin(s.age*4)*3)
		var t := fposmod(s.age,1.25)/1.25
		draw_arc(gem,16+12*t,0,TAU,46,Color(GOLD,0.65*(1-t)),1.6,true)
	_draw_pearl(gem,12.0)

func _draw_bridge() -> void:
	var span := _right - _left
	var depth := Vector2(0,13)
	var broken := bridge_state == BROKEN
	if broken and _time_on_bridge >= 0.84: return
	var stress := 0.0
	if bridge_state == STRESSED:
		stress = clampf((_right.x-shells.R.pos.x)/span.x,0.0,1.0)
	elif bridge_state >= CRACKING:
		stress = 1.0
	var pulse := 0.5+0.5*sin(_clock * 16)
	const SECTIONS := 9
	for j in SECTIONS:
		var mid := _left + span*((j+0.5)/SECTIONS)
		var a := -span/(2*SECTIONS)
		var b := -a
		var alpha := 1.0
		var angle := 0.0
		var stressed := stress > 1.0 - (j+0.5)/SECTIONS
		if broken:
			var t := maxf(0,_time_on_bridge-j*0.013)
			alpha = 1.0 - smoothstep(0.20,0.73,t)
			mid += Vector2(sin(j*6.86)*39*t, 670*t*t-(j%3)*45*t)
			angle = (j%4 - 1.5)*4*t
		draw_set_transform(mid,angle)
		var metal := Color("986351") if stressed else Color("956445")
		var top := COPPER.lerp(PEARL,pulse) if stressed else Color("eab776")
		draw_colored_polygon(PackedVector2Array([a,b,b+depth,a+depth]),Color(metal,alpha))
		draw_line(a+Vector2(0,1.5),b+Vector2(0,1.5),Color(top,alpha),3.0,true)
		draw_line(a+depth,b+depth,Color(COPPER,alpha),1.6,true)
		draw_line(a,a+depth,Color(INK,alpha),1.6,true)
		draw_circle(Vector2(0,8),1.6,Color(top,alpha))
		if stressed:
			var split := PackedVector2Array([a*0.65,Vector2(-2,6),Vector2(-6,9),Vector2(5,12)])
			draw_polyline(split,Color(INK,alpha),3.4,true)
			draw_polyline(split,Color(top,alpha),1.5,true)
			if not broken:
				var t := fposmod(_clock*2.9 + 0.32*j,1.0)
				draw_circle(Vector2(4,16+48*t*t),1.8,Color(PEARL,1-t))
	draw_set_transform(Vector2.ZERO,0.0)

func _draw_burst(effect: Dictionary) -> void:
	var p: Vector2 = effect.pos
	var t: float = effect.t / 0.55
	var size: float = effect.power
	var r := (1.0 - pow(1.0 - t,3)) * 37 * size
	draw_arc(p,r+5,0,TAU,40,Color(PEARL,0.68*(1-t)*(1-t)),2.2,true)
	for j in 9:
		var u := Vector2.from_angle(j*TAU/9 + p.x)
		var tip := p + u*r*(0.95 + (j%3)*0.35) + Vector2(0,25*t*t)
		draw_line(tip-u*(5+size*6)*(1-t),tip,Color(GOLD if j%2 else PEARL,1-t),2.4,true)
