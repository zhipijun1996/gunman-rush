extends Node2D
## P07. All geometry in room space. Warnings sit behind the actors, except
## the narrow contact mark on the tread. No particles advance on wall time.

const INK := Color("432637")
const DARK := Color("213749")
const RED := Color("f45043")
const AMBER := Color("ffb437")
const LIGHT := Color("fff6bc")
const PEARL := Color("fffce7")
const PETAL := Color("ff9992")
const MOSS := Color("3e8072")
const AIR := ["rush", "arc", "plunge", "over"]

var visit: OrdinaryRoomSession
var flock: Node2D
var site: WorldRoomEncounter
var feet := Node2D.new()
var rich := false
var focused := false
var show_pounce := false
var clock := 0.0
var epoch := -1
var tracks := {}
var bursts: Array[Dictionary] = []

func attach(s: OrdinaryRoomSession, variant: String) -> void:
	visit = s
	site = s.encounters[0]
	flock = s.get_node("Flock7")
	flock.self_modulate.a = 0
	site.arena.self_modulate.a = 0
	global_transform = s.room.global_transform
	z_index = -1
	add_child(feet)
	feet.z_index = 11
	feet.draw.connect(_contacts)
	focused = variant == "D"
	show_pounce = OS.get_environment("A07") in ["E","F","G"]
	rich = variant == "C" or focused
	if rich: s.policy.batch_resolved.connect(_damage)

func present(t: float) -> void:
	visible = visit.lifetime.active and visit.controller.active and not site.arena.failed
	if not visible or epoch != visit.lifetime.actor_epoch or t < clock:
		tracks.clear()
		bursts.clear()
		epoch = visit.lifetime.actor_epoch
	var changed := t != clock
	clock = t
	if not visible: return
	if rich and changed:
		for i in range(bursts.size()-1,-1,-1):
			if t-bursts[i].start > (.22 if focused else .66): bursts.remove_at(i)
		for role: String in flock.group:
			if flock._alive(role): _record(flock.group[role])
		for key: int in tracks.keys():
			if t-tracks[key].time > (0. if focused else .22): tracks.erase(key)
	queue_redraw()
	feet.queue_redraw()

func _draw() -> void:
	if rich:
		for tr: Dictionary in tracks.values(): _wake(tr)
		for b in bursts: _scatter(b)
	if not site.battle_active(): return
	var arena := site.arena
	var progress := clampf(1-arena.remaining/arena.warning_seconds,0,1)
	if _incoming():
		_descent(arena.warning_points[2],flock.arrival,arena.remaining > .54)
	for p: Vector2 in arena.warning_points: _bell(p,progress)
	for role: String in flock.group:
		if not flock._alive(role): continue
		var m: Node = flock.group[role]
		if m.phase == "line": _lane(m)
		elif show_pounce and m.phase in ["aim","arc","plunge"]: _pounce(m)

func _incoming() -> bool:
	return flock.arrival.is_finite() and site.arena.warning_points.size() == 3

func _contacts() -> void:
	if not site.battle_active(): return
	if _incoming():
		var tracking := site.arena.remaining > .54
		_target(flock.arrival,AMBER if tracking else RED,tracking,site.arena.remaining)
	for role: String in flock.group:
		if not flock._alive(role): continue
		var m: Node = flock.group[role]
		if m.phase in ["aim","arc","plunge"]:
			_target(m.attack_goal,AMBER if m.pressing else RED,m.phase == "aim",1-m.state_time/m.duration)

# A struck brass bell. The outer pair of sound waves folds into the lip.
func _bell(p: Vector2, u: float) -> void:
	var tint := AMBER.lerp(RED,smoothstep(.47,.76,u))
	var r := 11.0+2*sin(PI*u)
	for side: float in [-1.,1.]:
		var ang := 0.0 if side > 0 else PI
		for i in 2:
			var radius := 17+(1-u)*11+i*5
			var w := .57-i*.2
			draw_arc(p,radius,ang-w,ang+w,12,INK,4,true)
			draw_arc(p,radius,ang-w,ang+w,12,LIGHT if i else tint,2,true)
	draw_circle(p-Vector2(0,r-1),4,INK,true,-1,true)
	draw_circle(p-Vector2(0,r-1),2,AMBER,true,-1,true)
	draw_circle(p+Vector2(0,9),5,INK,true,-1,true)
	draw_circle(p+Vector2(0,9),3,LIGHT,true,-1,true)
	draw_circle(p,r,INK,true,-1,true)
	draw_arc(p,r-2,PI,TAU,20,tint,2.5,true)
	var rim := PackedVector2Array([p+Vector2(-r+2,0),p+Vector2(-r-1,8),p+Vector2(r+1,8),p+Vector2(r-2,0)])
	draw_colored_polygon(rim,INK)
	draw_polyline(rim,INK,5,true)
	draw_polyline(rim,tint,2,true)
	draw_line(p-Vector2(0,6),p+Vector2(0,1),PEARL,3,true)
	draw_circle(p+Vector2(0,4),1.45,PEARL,true,-1,true)

func _descent(p: Vector2, goal: Vector2, tracking: bool) -> void:
	var end := goal + Vector2(0,4)
	var d := p.direction_to(end)
	var tint := AMBER if tracking else RED
	var length := p.distance_to(end)
	var x := fposmod(clock*64,17)+16
	while x < length-14:
		var a := p+d*x
		var b := a+d*9
		draw_line(a,b,INK,4,true)
		draw_line(a,b,tint,2,true)
		x += 17
	_arrow(end,d,tint,1.25)

# Continue the bell's descent into the actual plunge. For the leapers,
# trace the remaining section of Flock._jump, keeping the beads anchored
# at the footprint as the source crouches, takes off and catches up.
func _pounce(m: Node) -> void:
	var goal: Vector2 = m.attack_goal
	var at: Vector2 = m.actor.motor.position
	var tint := AMBER if m.pressing else RED
	var leap: Vector2 = goal - (m.attack_origin if m.phase == "arc" else at)
	var lift := 104.0 if m.pressing else lerpf(106,174,smoothstep(100,320,absf(leap.x)))
	if m.phase == "plunge": lift = 0.
	var left := 1.0 if m.phase != "arc" else 1.-clampf(m.state_time/m.duration,0.,1.)
	var direction := (goal-at + Vector2.DOWN*4.*lift*left*left).normalized()
	var length := 0.0
	var source := at + Vector2.UP*10.
	var next := 15.0
	var last := goal
	for i in range(1,33):
		var u := i/32.
		var point := goal.lerp(at,u) + Vector2.UP*(4.*lift*left*left*u*(1.-u))
		var step := last.distance_to(point)
		while next < length+step:
			var bead := last.lerp(point,(next-length)/step)
			var shine := pow(.5+.5*cos(next*.058+clock*9.),5.)
			next += 11.
			# Keep the rising strand off the face. Merge the two strands
			# near a vertical jump so they don't flicker over one another.
			var alpha := smoothstep(19.,28.,bead.distance_to(source))
			if point.y > last.y: alpha *= smoothstep(4.,19.,absf(goal.x-at.x))
			if alpha < .01: continue
			draw_circle(bead,2.3+.5*shine,Color(INK,.87*alpha),true,-1,true)
			draw_circle(bead,1.38+.45*shine,Color(tint.lerp(LIGHT,shine),alpha),true,-1,true)
		length += step
		last = point
	if length > 31.: _arrow(goal+direction*3.,direction,tint,1.)

func _arrow(tip: Vector2, dir: Vector2, tint: Color, scale_by: float) -> void:
	var wing := dir.orthogonal()*6*scale_by
	var tail := tip-dir*6*scale_by
	var path := PackedVector2Array([tail+wing,tip,tail-wing])
	draw_polyline(path,INK,5*scale_by,true)
	draw_polyline(path,tint,2.3*scale_by,true)

# The opening between the talons shrinks while following the player.
# Once committed, the mark stays put in x and rides the real deck in y.
func _target(goal: Vector2, tint: Color, tracking: bool, remaining: float) -> void:
	var p := goal + Vector2(0,15)
	var w := 16.0 + (10*clampf(remaining,0,1) if tracking else 0.0)
	var rim := PackedVector2Array([p+Vector2(-w-4,-8),p+Vector2(-w,0),p+Vector2(w,0),p+Vector2(w+4,-8)])
	feet.draw_polyline(rim,INK,5,true)
	feet.draw_polyline(rim,tint,2.7,true)
	feet.draw_line(p-Vector2(10,1),p+Vector2(10,-1),LIGHT,1,true)
	for side: float in [-1.,1.]:
		var a := p+Vector2(side*(w+4),-8)
		feet.draw_line(a,a+Vector2(-side*3,5),LIGHT,1.5,true)
	if not tracking:
		var point := p+Vector2.DOWN*5
		feet.draw_colored_polygon(PackedVector2Array([p+Vector2(-5,1),point,p+Vector2(5,1)]),INK)
		feet.draw_line(p,point-Vector2.DOWN,tint,2)

func _lane(m: Node) -> void:
	var at: Vector2 = m.actor.motor.position
	var d := Vector2(m.side if m.outward else -m.side,0)
	var p := at+d*20
	# On the first line tick the behavior may still have the drop goal.
	var goal: Vector2 = m.attack_goal
	var length := (goal-p).dot(d)
	if length < 12: return
	var u := clampf(m.clear_time/m.duration,0,1)
	var tint := AMBER.lerp(RED,smoothstep(.64,.76,u))
	draw_line(p,goal,Color(RED,.11+.14*u),8,true)
	draw_line(p,goal,Color(INK,.96),3.8,true)
	draw_line(p,goal,tint,2,true)
	var x := fposmod(m.clear_time*124+24,96)
	while x < length-22:
		if x > 10:
			draw_line(p+d*(x-10),p+d*x,LIGHT,1.4,true)
			_arrow(p+d*x,d,tint,.73)
		x += 96
	_arrow(goal-d*2,d,tint,1.18)
	if u == 0:
		draw_line(goal+Vector2.UP*8,goal+Vector2.DOWN*8,INK,5,true)
		draw_line(goal+Vector2.UP*8,goal+Vector2.DOWN*8,LIGHT,2,true)
	else:
		var span := 1.16*u
		draw_arc(at,30,d.angle()-span,d.angle()+span,28,INK,5,true)
		draw_arc(at,30,d.angle()-span,d.angle()+span,28,tint,2.5,true)

# Sampling the resolved motion also catches blocked jumps, rushes
# cancelled by the rising deck, and late changes in the height of a target.
func _record(m: Node) -> void:
	var key := m.get_instance_id()
	if not tracks.has(key):
		tracks[key] = {"phase":"","path":[],"time":clock}
	var tr: Dictionary = tracks[key]
	var p: Vector2 = m.actor.motor.position
	if m.phase != tr.phase:
		if m.phase == "arc" and not focused:
			_burst(p+Vector2.DOWN*15,"spring",-m.locked_direction)
		elif tr.phase in ["arc","plunge"] and m.phase in ["hold","rest"]:
			if absf(p.y-m.attack_goal.y) < 10:
				_burst(p+Vector2.DOWN*15,"press" if m.phase == "hold" else "stamp",Vector2.UP)
		elif tr.phase == "rush" and not focused:
			_burst(p,"brake",m.locked_direction)
		if focused or m.phase in AIR: tr.path.clear()
		tr.phase = m.phase
	tr.time = clock
	# D reserves the paired strokes and leading bow for an active rush.
	# A plunge can look grounded one tick before it enters recovery.
	if m.phase == "rush" or (not focused and m.phase in AIR):
		tr.path.append({"p":p,"t":clock})
	while not tr.path.is_empty() and clock-tr.path[0].t > .22:
		tr.path.pop_front()

func _damage(batch: Array[DamageResult]) -> void:
	if not is_instance_valid(flock) or not visit.lifetime.active: return
	for hit in batch:
		if hit.hp_lost <= 0: continue
		for m: Node in flock.group.values():
			if not is_instance_valid(m) or m.source_id != hit.request.target_id: continue
			var p: Vector2 = m.actor.motor.position
			var d := hit.request.hit_direction.normalized()
			if d == Vector2.ZERO: d = visit.player.position.direction_to(p)
			_burst(p,"fall" if hit.lethal else "hit",d)

func _burst(p: Vector2, kind: String, d: Vector2) -> void:
	bursts.append({"p":p,"kind":kind,"dir":d,"start":clock})

func _wake(tr: Dictionary) -> void:
	var samples: Array = tr.path
	if samples.size() < 2: return
	var rush: bool = tr.phase == "rush"
	var soft: bool = tr.phase == "over"
	var fade := 1-smoothstep(0,.2,clock-samples[-1].t)
	var strength := fade*(.42 if soft else 1.)
	var n := samples.size()
	# Peel the wake off the shoulder. A short plunge can travel less than
	# one body length during the first few ticks.
	var leading: Vector2 = samples[-1].p
	var keep_clear := 22.0 if rush else 30.0
	while n > 1 and leading.distance_to(samples[n-1].p) < keep_clear:
		n -= 1
	if n < 2: return
	# Broken, offset strokes carry two different lengths of afterimage.
	for side: float in [-1.,1.]:
		var line := PackedVector2Array()
		for i in n:
			var pos: Vector2 = samples[i].p
			var before: Vector2 = samples[maxi(0,i-1)].p
			var after: Vector2 = samples[mini(n-1,i+1)].p
			var normal := before.direction_to(after).orthogonal()
			var lag: float = clock-samples[i].t
			var drift := 6*sin(lag*20+clock*13+side)*lag*4
			line.append(pos+normal*side*(10+lag*39+drift))
		_stroke(line,7.5 if rush else 5.,Color(INK,.32*strength))
		_stroke(line,4. if rush else 3.,Color(PETAL if side == 1 else AMBER,.76*strength))
		_stroke(line,1.55,Color(PEARL,.98*strength))
		if n > 6:
			var a := line[2]+Vector2(0,-5*side)
			var b := line[5]+Vector2(0,-4*side)
			draw_line(a,b,Color(LIGHT,.76*strength),1.35,true)
	if rush:
		var head := leading
		var d: Vector2 = samples[0].p.direction_to(head)
		var bow := PackedVector2Array()
		for i in 13:
			var u := (i-6)/6.
			bow.append(head+d*(30-16*u*u)+d.orthogonal()*u*22)
		_stroke(bow,3.5,Color(RED,.8*strength))
		_stroke(bow,1.5,Color(PEARL,strength))

# Taper with the opacity of a single brush stroke. Separate antialiased
# lines would leave little dots where the individual segments meet.
func _stroke(line: PackedVector2Array, width: float, color: Color) -> void:
	if color.a < .015: return
	var colors := PackedColorArray()
	for i in line.size():
		var u := (i+.3)/(line.size()-.4)
		colors.append(Color(color,color.a*minf(1.,sin(PI*u)*1.27)))
	draw_polyline_colors(line,colors,width,true)

func _scatter(b: Dictionary) -> void:
	var time := clock-float(b.start)
	var p: Vector2 = b.p
	var d: Vector2 = b.dir
	if focused:
		if b.kind in ["stamp","press"]:
			_footfall(p,time,b.kind == "press")
		else:
			_sparks(p,d,time,b.kind == "fall")
		return
	var ground: bool = b.kind in ["stamp","press","spring"]
	var force := 1.
	match b.kind:
		"spring", "brake": force = .66
		"press", "fall": force = 1.26
	var u := clampf(time/.28,0,1)
	var open := 1-(1-u)*(1-u)
	var seed_angle := p.x*.043+float(b.start)*34
	if ground:
		var floor_y: float = flock.carrier.center_top()-1 if b.kind == "press" else p.y
		var footprint := Vector2(p.x,floor_y)
		for side: float in [-1.,1.]:
			var ring := PackedVector2Array()
			for i in 11:
				var v := i*.1
				var radius := (9+open*47)*force
				ring.append(footprint+Vector2(side*radius*(.32+v*.68),-2-4*sin(PI*v)-14*v*v*v*open))
			_stroke(ring,6,Color(INK,.42*(1-u)))
			_stroke(ring,4,Color(AMBER,.97*(1-u)))
			_stroke(ring,1.9,Color(PEARL,1-u))
		if b.kind == "press" and time < .42:
			# Follow the moving tread, leaving the chaff airborne.
			for side: float in [-1.,1.]:
				var a := footprint+Vector2(side*14,4)
				var tip := a+Vector2(0,9+time*49)
				draw_line(a,tip,Color(AMBER,.85*(1-time/.42)),2,true)
	elif time < .14:
		for i in 7:
			var ray := Vector2.from_angle(seed_angle+i*TAU/7)
			var a := p+ray*(6+open*18)
			var end := a+ray*(9+11*sin(i*3.5)*.7)*force
			draw_line(a,end,Color(RED,1-u),4*(1-u),true)
			draw_line(a,end,Color(PEARL,1-u),2*(1-u),true)

	var wind := 17+23*pow(.5+.5*cos((b.start-p.x/200+.7)*TAU/5.5),3.)
	for i in int(10*force):
		var j := seed_angle+i*2.39
		var life := .43+.19*sin(j)
		if time >= life: continue
		var step := time/life
		var side := -1 if i%2 else 1
		var speed := (93+46*sin(12*j))*force
		var v := Vector2(side*speed,-(66+93*absf(cos(j))))
		if ground:
			v.x += d.x*36
		else:
			v = (d.rotated(j)*.84+d*.66)*speed-Vector2(0,75)
		var q := p+v*time+Vector2(wind,166)*time*time
		if ground and q.y > p.y: continue
		var hue: Color = [LIGHT,MOSS,PETAL,AMBER][i%4]
		_chaff(q,j+side*time*8,(1-.48*step)*(3.7+1.3*sin(j*9)),Color(hue,1-smoothstep(.42,1.,step)))

# The initial compression is broad and low. Keep the two swept tips on
# their own tread, including a normal pounce onto the descending deck.
func _footfall(p: Vector2, time: float, heavy: bool) -> void:
	var u := clampf(time/(.2 if heavy else .16),0,1)
	if u >= 1: return
	var offset_x: float = p.x-flock.MID
	var half_width: float = flock.carrier.center.platform_size.x*.5
	var on_deck: bool = flock._on_deck(p.x)
	if on_deck: p.y = flock.carrier.center_top()-1
	var spread := 1-(1-u)*(1-u)
	var opacity := 1-smoothstep(.18,1,u)
	for side: float in [-1.,1.]:
		var span := 19+spread*(29 if heavy else 20)
		if on_deck:
			span = minf(span,half_width-offset_x*side)
		elif offset_x*side < 0:
			span = minf(span,absf(offset_x)-half_width)
		var start := 6+spread*12
		if span <= start: continue
		var sweep := PackedVector2Array()
		for i in 9:
			var v := i/8.
			sweep.append(p+Vector2(side*lerpf(start,span,v),-1-v*v*(3+6*spread)))
		_stroke(sweep,6-2*u,Color(INK,.68*opacity))
		_stroke(sweep,4-2*u,Color(AMBER,opacity))
		_stroke(sweep,1.8,Color(PEARL,opacity))

# One brief star, then just a few husks carried in the hit direction.
func _sparks(p: Vector2, d: Vector2, time: float, lethal: bool) -> void:
	var u := clampf(time/(.10 if lethal else .083),0,1)
	var force := 1.15 if lethal else 1.
	if u < 1:
		var strength := 1-smoothstep(.28,1,u)
		for i in 5:
			var ray := d.rotated(i*TAU/5)
			var a := p+ray*(10+11*u)
			var end := a+ray*(14 if i == 0 else 10)*force*(1-.48*u)
			draw_line(a,end,Color(RED,strength),3.8-2*u,true)
			draw_line(a,end,Color(PEARL,strength),1.9-u,true)
	for i in (4 if lethal else 2):
		var j := p.x*.043+i*2.39
		var step := time/(.18+.035*sin(j))
		if step >= 1: continue
		var v := d.rotated(j)*77+d*92+Vector2.UP*63
		var q := p+v*time+Vector2.DOWN*228*time*time
		_chaff(q,j+time*8,3.4-step,Color(AMBER if i%2 else LIGHT,1-smoothstep(.3,1,step)))

func _chaff(p: Vector2, angle: float, radius: float, hue: Color) -> void:
	var shaft := Vector2.from_angle(angle)*radius
	var edge := shaft.orthogonal()*.47
	draw_line(p-shaft,p+shaft,Color(DARK,hue.a*.82),2,true)
	draw_colored_polygon(PackedVector2Array([p-shaft,p+edge,p+shaft,p-edge*.48]),hue)
	draw_line(p-shaft*.7,p+edge,Color(PEARL,hue.a),.85,true)
