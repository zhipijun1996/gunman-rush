extends Node2D
## Each bell is a one-way commitment. A port change settles its machinery
## without replaying any transient events. Only a fresh attempt winds it back.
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
	queue_redraw()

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
	queue_redraw()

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

const INK := Color("253246")
const WOOD := Color("87513d")
const COPPER := Color("d16c35")
const GOLD := Color("ffb23c")
const CREAM := Color("fff5bd")
const MINT := Color("99fdec")
const RED := Color("f45a35")
const BLUE := Color("20a8af")

func _draw() -> void:
	var view := Rect2(room.camera.position-Vector2(400,225),Vector2(800,450))
	if room.atlas or view.intersects(_bridge_rect.grow(60)):
		_draw_bridge()
	for board in _shortcut:
		if room.atlas or view.intersects(board.rect.grow(180)):
			_draw_shortcut(board.rect)
	for s in bells.values():
		var rect: Rect2 = s.board.rect
		if room.atlas or view.intersects(rect.grow(185)):
			_draw_dock(s)
		if room.atlas or view.grow(175).has_point(s.pos):
			_draw_station(s)
		if s.state == BLOWING and (room.atlas or view.grow(355).has_point(s.wave)):
			_draw_gust(s)

func _spar(a: Vector2,b: Vector2,w: float,c: Color = WOOD) -> void:
	draw_line(a,b,INK,w+3,true)
	draw_line(a,b,c,w,true)
	draw_line(a+Vector2(0,-w*0.3),b+Vector2(0,-w*0.3),Color(CREAM,0.35),1.5,true)

func _sails(hub: Vector2, age: float, accent: Color, size := 1.0) -> void:
	var unfurl := smoothstep(0.0,0.34,age)
	var angle := -0.58 + maxf(0.0,age - 0.16)*2.05
	for j in 4:
		draw_set_transform(hub,angle + j*PI/2,Vector2.ONE*size)
		_spar(Vector2.ZERO,Vector2(54,0),3)
		var w := lerpf(4,18,unfurl)
		var sail := PackedVector2Array([Vector2(17,1),Vector2(51,1),Vector2(47,w),Vector2(32,w*0.86)])
		draw_colored_polygon(sail,CREAM)
		draw_polyline(sail,WOOD,1.4,true)
		draw_colored_polygon(PackedVector2Array([Vector2(41,1),Vector2(51,1),Vector2(47,w),Vector2(38,w*0.92)]),accent)
		draw_line(Vector2(9,0),Vector2(32,w*0.86),WOOD,1,true)
	draw_set_transform(Vector2.ZERO)
	draw_circle(hub,9*size,INK,true,-1,true)
	draw_circle(hub,6*size,GOLD,true,-1,true)
	draw_circle(hub,3*size,WOOD,true,-1,true)

func _draw_station(s: Dictionary) -> void:
	var p: Vector2 = s.pos
	var d: int = s.dir
	var accent := RED if d < 0 else BLUE
	var hub := p + Vector2(86*d,-89)
	var release := smoothstep(0.0,0.32,s.age)
	var idle: bool = s.state == READY
	var glow := 0.5+0.5*sin(_clock*5)
	draw_set_transform(p,0,Vector2(d,1))
	_spar(Vector2(61,40),Vector2(86,-87),7)
	_spar(Vector2(107,40),Vector2(86,-87),7)
	_spar(Vector2(69,-3),Vector2(99,-3),5)
	_spar(Vector2(42,39),Vector2(42,-67),9)
	_spar(Vector2(43,-28),Vector2(18,-54),6)
	_spar(Vector2(-19,-55),Vector2(51,-55),8)
	for x in [-11,42]:
		draw_line(Vector2(x,-62),Vector2(x,-48),INK,9)
		draw_line(Vector2(x,-61),Vector2(x,-49),accent,6)
		draw_line(Vector2(x,-61),Vector2(x,-59),CREAM,6)
	var brake := PackedVector2Array([Vector2(0,-33),Vector2(26+release*13,-36+release*37),Vector2(48,-52),Vector2(86,-89)])
	draw_polyline(brake,INK,4,true)
	draw_polyline(brake,GOLD,1.8,true)
	draw_circle(Vector2(47,-53),6,INK,true,-1,true)
	draw_circle(Vector2(47,-53),3.5,GOLD,true,-1,true)
	draw_line(Vector2(0,-52),Vector2(0,-31),INK,5)
	_sails(hub,s.age,accent)
	var swing := sin(17.0*s.age)*exp(-2.6*s.age)
	var pivot := p - Vector2(0,33)
	draw_set_transform(pivot,0.62*d*swing,Vector2(d,1))
	draw_circle(Vector2(0,2),6,INK,true,-1,true)
	draw_circle(Vector2(0,2),3,GOLD,true,-1,true)
	var skirt := PackedVector2Array([Vector2(-24,43),Vector2(-17,34),Vector2(-15,18),Vector2(-11,11),Vector2(-6,7),Vector2(6,7),Vector2(11,11),Vector2(15,18),Vector2(17,34),Vector2(24,43),Vector2(24,48),Vector2(-24,48),Vector2(-24,43)])
	draw_colored_polygon(skirt,COPPER)
	draw_colored_polygon(PackedVector2Array([Vector2(-21,43),Vector2(-13,29),Vector2(-12,16),Vector2(-6,8),Vector2(1,8),Vector2(3,30),Vector2(10,43)]),GOLD)
	draw_colored_polygon(PackedVector2Array([Vector2(-14,21),Vector2(14,21),Vector2(15,28),Vector2(-15,28)]),accent)
	draw_line(Vector2(-14,21),Vector2(14,21),CREAM,1.7)
	draw_line(Vector2(-10,18),Vector2(-7,13),CREAM,3,true)
	draw_line(Vector2(-23,44),Vector2(23,44),GOLD,4,true)
	draw_polyline(skirt,INK,3,true)
	draw_line(Vector2(-23,42),Vector2(23,42),CREAM,1.9)
	var tongue := Vector2(-14*swing,57)
	draw_line(Vector2(0,47),tongue,INK,5,true)
	if idle:
		draw_circle(tongue,13+5*glow,Color(GOLD,0.24))
	draw_circle(tongue,8,INK,true,-1,true)
	draw_circle(tongue,5.5,CREAM if idle else accent,true,-1,true)
	draw_circle(tongue-Vector2(1,2),2,Color.WHITE)
	draw_set_transform(Vector2.ZERO)
	if idle:
		var offset: Vector2 = room.player.position - p
		if absf(offset.y-22) <= 30 and offset.x*d >= 14 and offset.x*d <= REACH:
			var a := p+Vector2((13+6*glow)*d,24)
			var b := a+Vector2(16*d,0)
			_spar(a,b,2.0,CREAM)
			for dy in [-1,1]:
				_spar(a+Vector2(-1*d,0),a+Vector2(6*d,5*dy),2.0,CREAM)
		else:
			for dx in [-1,1]:
				var a := p+Vector2(15*dx,24)
				_spar(a,a+Vector2((4+glow*5)*dx,0),2.0,CREAM)
	elif s.age < 1.15:
		for i in 3:
			var t := clampf((s.age-i*0.15)/0.85,0,1)
			if t <= 0 or t >= 1: continue
			draw_arc(p,24+117*t,0,TAU,72,Color(CREAM,1-t),3.5*(1-t),true)
		if s.age < 0.13:
			draw_line(s.origin,s.hit,CREAM,3,true)

func _draw_gust(s: Dictionary) -> void:
	var distance: float = maxf(0.0,s.age-START)*s.speed
	var fade: float = smoothstep(0.0,0.27,s.age)*(1.0-s.hoist/HOIST)
	if fade <= 0.0: return
	for j in 5:
		var ribbon := PackedVector2Array()
		for k in 25:
			var run := maxf(0.0,distance-k*(5.0+j*0.86)-j*4.0)
			var y := (j-2)*8.0 + sin(k*0.23+5*j+s.age*7)*6
			ribbon.append(_on_route(s,run)+Vector2(0,y))
		draw_polyline(ribbon,Color(BLUE,0.3*fade),5,true)
		draw_polyline(ribbon,Color(CREAM if j%2 else Color.WHITE,0.84*fade),1.9,true)
	for j in 27:
		var t := fposmod(j*0.48+s.age*0.97,1)
		var loc := _on_route(s,maxf(0.0,distance+t*231-195))
		var offset := Vector2(15*sin(j*47.0+t*11),37*sin(j*52.0+t*7))
		var leaf := Vector2.from_angle(j+t*6)*5
		draw_line(loc+offset-leaf,loc+offset+leaf,Color(GOLD if j%3 else MINT,fade*sin(PI*t)),3,true)

func _pulley(p: Vector2, angle: float, accent: Color) -> void:
	draw_circle(p,12,INK,true,-1,true)
	draw_circle(p,9,WOOD,true,-1,true)
	draw_arc(p,8,0,TAU,32,accent,2.5,true)
	for i in 3:
		var tip := Vector2.from_angle(angle + i*TAU/3)
		draw_line(p,p+tip*8,accent,2,true)
	draw_circle(p,3,CREAM,true,-1,true)

func _draw_dock(s: Dictionary) -> void:
	var rect: Rect2 = s.board.rect
	var d: int = s.dir
	var t := smoothstep(0,HOIST,s.hoist)
	var end := rect.get_center() - Vector2(0,rect.size.y/2)
	var axle := end + Vector2(-32*d,-7)
	var accent := RED if d < 0 else BLUE
	var y := 80*(1-t)
	var tip := end + Vector2(-32*d,y+6)
	var foot := Vector2(axle.x-9*d,room.layout.oneway[0][1])
	var timber := Color("82604bba")
	draw_line(foot,axle,timber,7,true)
	draw_line(foot+Vector2(-20*d,0),axle+Vector2(0,16),timber,4,true)
	draw_line(foot+Vector2(16*d,0),axle+Vector2(0,64),timber,4,true)
	_spar(axle+Vector2(-1*d,18),axle,6)
	draw_line(axle+Vector2(9*d,0),tip+Vector2(9*d,0),WOOD,4,true)
	draw_line(axle+Vector2(9*d,0),tip+Vector2(9*d,0),GOLD,1.5,true)
	_pulley(axle,t*d*7,accent)
	# A folded package has no bright horizontal walkable edge.
	if t < 1:
		draw_set_transform(tip,(1.0-t)*d*1.30,Vector2(d,1))
		for i in 3:
			var p := Vector2(-8+15*i+12*i*t,-7)
			draw_rect(Rect2(p,Vector2(24,13)),INK)
			draw_rect(Rect2(p+Vector2(1,1),Vector2(21,10)),WOOD)
			draw_line(p+Vector2(6,0),p+Vector2(6,12),accent,4)
		draw_set_transform(Vector2.ZERO)
	else:
		_deck(rect,accent)

func _deck(rect: Rect2, accent: Color) -> void:
	var p := rect.position
	var w := rect.size.x
	draw_rect(rect,INK)
	draw_rect(rect.grow(-2),Color("326374"))
	draw_line(p+Vector2(0,1.5),p+Vector2(w,1.5),MINT,3)
	draw_line(p+Vector2(0,4),p+Vector2(w,4),CREAM,1.4)
	for x in range(4,int(w),18):
		draw_line(p+Vector2(x+3,5),p+Vector2(x,rect.size.y-1),accent,3,true)
	draw_arc(p+Vector2(w/2,-1.25*w),1.35*w,1.23,1.91,32,Color(MINT,0.6),1.5,true)

func _draw_shortcut(rect: Rect2) -> void:
	var t := smoothstep(0,EXTEND,_extension)
	var center := rect.position + Vector2(rect.size.x/2,0)
	var hub := center - Vector2(0,48)
	var timber := Color("785741aa")
	for d in [-1,1]:
		var eye := Vector2(hub.x-14+d*36,1033)
		draw_line(eye,hub,timber,5,true)
		draw_line(eye,hub+Vector2(0,31),timber,3,true)
		draw_circle(eye,5,WOOD,true,-1,true)
		draw_circle(eye,2,GOLD,true,-1,true)
	_spar(hub,center,5)
	_sails(hub,0 if _extension <= 0 else minf(bells.R.age,bells.L.age),GOLD,0.71)
	for s in bells.values():
		var d: int = s.dir
		var anchor := center - Vector2(d*(rect.size.x/2-16),0)
		var axle := anchor - Vector2(0,48)
		var accent := BLUE if d > 0 else RED
		var loose: bool = s.state == DOCKED
		var spin: float = s.age if loose else 0.0
		draw_line(axle,(Vector2(1955,1033) if d>0 else Vector2(2172,1098)),timber,4,true)
		_spar(anchor,axle,5)
		draw_line(axle,hub,INK,3,true)
		draw_line(axle,hub,CREAM if loose else COPPER,1.3,true)
		_pulley(axle,spin*d*2.3,accent)
		var cord := axle + Vector2(10*d,-3)
		var tail := anchor + Vector2(10*d,-5) if not loose else axle + Vector2(d*(27+sin(spin*5)*5),11)
		_spar(cord,tail,2.3,accent)
		draw_line(tail-Vector2(4,0),tail+Vector2(4,0),GOLD,6)
		if not shortcut_open:
			var n := int(ceil(rect.size.x/36))
			for j in n:
				var mid := anchor + Vector2(d*j*lerpf(1.0,rect.size.x/(2*n),t),4+j*2*(1-t))
				draw_set_transform(mid,(1-t)*1.25*d)
				draw_rect(Rect2(-9,-5,18,10),INK)
				draw_rect(Rect2(-8,-4,16,8),WOOD)
				draw_line(Vector2(2,-4),Vector2(2,4),accent,3)
			draw_set_transform(Vector2.ZERO)
	if shortcut_open:
		_deck(rect,GOLD)

func _draw_bridge() -> void:
	var p := _bridge_rect.position
	var width := _bridge_rect.size.x
	var open := bridge_state == OPEN
	const N := 10
	for i in N:
		var w := width/N
		var mid := p+Vector2((i+0.5)*w,6.5)
		var d := 1 if i < N/2 else -1
		var t := smoothstep(0,0.39,_bridge_time) if open else 0.0
		var angle := t*d*(1 if i%2 else -1)*1.4
		var lit: bool = not open and bells.R.wave.x < mid.x
		if open:
			mid = mid.lerp(p+Vector2(0 if d>0 else width,11+min(i,N-1-i)*9),t)
		draw_set_transform(mid,angle)
		draw_rect(Rect2(-w/2,-6.5,w,13),INK)
		draw_rect(Rect2(-w/2+1,-5,w-2,10),COPPER if lit else WOOD)
		draw_line(Vector2(-w/2,-5),Vector2(w/2,-5),WOOD if open else (CREAM if lit else GOLD),3)
		draw_circle(Vector2(0,1),1.8,GOLD)
		if lit:
			var bounce := 4*sin(18*_clock+i)+4
			for j in [-1,1]:
				draw_line(Vector2(0,19+bounce),Vector2(j*6,13+bounce),GOLD,2.5,true)
	draw_set_transform(Vector2.ZERO)
