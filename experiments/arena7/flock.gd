extends Node2D

# Local to P07. Never write damage, player motion, wave lifecycle or victory.
const MID := 1150.0
const RUN := 596.0
const READY := 1.23
var session: OrdinaryRoomSession
var site: WorldRoomEncounter
var carrier: Node
var group := {}
var wave := -1
var far := 1
var turn := ""
var next_pounce := 0.0
var arrival := Vector2.INF

class Move extends EnemyAttackBehavior:
	var flock: Node2D
	var role := ""
	var phase := "start"
	var side := 1
	var duration := 0.0
	var clear_time := 0.0
	var pressing := false
	var first := true
	var outward := false

	func advance(delta: float) -> bool:
		if not _active() or _actor_epoch != lifetime.actor_epoch:
			_actor_epoch = lifetime.actor_epoch
			cancel()
			return true
		state_time += delta
		flock.advance(self,delta)
		return true

	func begin(next: String, posture: StringName, seconds: float) -> void:
		phase = next
		duration = seconds
		state_time = 0.0
		_set_state(posture)

	func cancel() -> void:
		pressing = false
		phase = "rest"
		duration = 0.65
		state_time = 0
		super.cancel()

	func presentation_state() -> Dictionary:
		var durations := {&"telegraph":.45,&"attack":.6,&"recovery":.75}
		durations[state] = duration
		return {"phase_duration":duration, "phase_durations":durations}

	func face(x: float) -> void:
		actor.brain.direction = 1 if x >= actor.motor.position.x else -1
		locked_direction = Vector2(actor.brain.direction,0)

func attach(s: OrdinaryRoomSession) -> void:
	session = s
	site = s.encounters[0]
	carrier = s.get_node("Carrier7")
	process_physics_priority = -4
	z_index = 10

func _physics_process(dt: float) -> void:
	if not session.lifetime.active or not session.controller.active:
		hide()
		return
	visible = site.battle_active()
	if site.next_wave < site.waves.size() and not site.arena.warning_points.is_empty():
		_place_wave()
	if wave != site.next_wave and site.next_wave > 0:
		wave = site.next_wave
		group.clear()
		next_pounce = 0.0
		turn = "near" if wave == 2 else "press"
		for id: String in site.active_wave:
			var actor: EnemyActor = session.room.enemies[id]
			var old := actor.attack_behavior
			var step := Move.new()
			step.flock = self
			step.role = id.left(-1)
			step.side = far
			group[step.role] = step
			actor.add_child(step)
			step.configure(actor,old.controller,old.policy,old.lifetime,old.source_id,old.protected_points)
			actor.attack_behavior = step
			old.queue_free()
			if step.role != "fly":
				carrier.register_weight(actor.motor)
				actor.motor.floor_snap_length = 5
			step.face(session.player.position.x)
			if step.role == "near":
				step.attack_origin = actor.motor.position
				step.attack_goal = arrival
				step.begin("plunge",&"attack",.22)
				arrival = Vector2.INF
	next_pounce = maxf(0,next_pounce-dt)
	queue_redraw()

func _place_wave() -> void:
	var player := session.player.position
	var arena := site.arena
	if arena.remaining > arena.warning_seconds - .04:
		far = 1 if player.x <= MID else -1
	var points := arena.warning_points
	for i in points.size():
		var id: String = site.waves[site.next_wave][i]
		var p := points[i]
		if arena.remaining > arena.warning_seconds - .04:
			if id.begins_with("fly"): p = Vector2(MID+far*270,520)
			elif id.begins_with("press"): p = Vector2(MID+far*198,606)
			else: p = Vector2(MID-far*218,411)
		if id == "near2":
			# The warning fixes both the perch and the eventual footprint.
			# Commit early enough to bait the stamp and leave before impact.
			if arena.remaining > .54 or arrival == Vector2.INF:
				arrival = _land(clampf(player.x,835,1465))
				p.x = clampf(arrival.x+far*62,855,1445)
		if player.distance_to(p) < 57:
			var side := signf(p.x-MID)
			p.x = MID + side * (300 if absf(player.x-MID) < 227 else 151)
			arena.remaining = maxf(arena.remaining,.35)
		points[i] = p
		site.placements[id].point = [p.x,p.y]
	arena.warning_points = points

func _alive(role: String) -> bool:
	return group.has(role) and is_instance_valid(group[role]) and not group[role].actor.health.terminal

func _top() -> float:
	return carrier.center_top()

func _land(x: float) -> Vector2:
	x = clampf(x,832,1468)
	var d := absf(x-MID)
	if d >= 120:
		return Vector2(MID+signf(x-MID)*maxf(d,136),606)
	return Vector2(clampf(x,1047,1253),_top()-16)

func advance(m: Move, dt: float) -> void:
	if m.role == "fly":
		_flight(m,dt)
	else:
		_jump(m,dt)

func _jump(m: Move, dt: float) -> void:
	var body := m.actor.motor
	var at := body.position
	var target := session.player.position.x
	var other := "press" if m.role == "near" else "near"
	if m.phase == "plunge":
		var u := minf(1,m.state_time/m.duration)
		m.attack_goal = _land(m.attack_goal.x)
		var goal := m.attack_origin.lerp(m.attack_goal,u*u)
		if not body.move_attack(goal-at,false,dt) or u >= 1:
			m.begin("rest",&"recovery",.3)
			body.velocity = Vector2.ZERO
		return
	if m.phase == "arc":
		var t := minf(1,m.state_time/m.duration)
		m.attack_goal = _land(m.attack_goal.x)
		var aim := m.attack_origin.lerp(m.attack_goal,t)
		var reach := absf(m.attack_origin.x-m.attack_goal.x)
		var height := 104.0 if m.pressing else lerpf(106,174,smoothstep(100,320,reach))
		aim.y -= 4*t*(1-t)*height
		var moved := body.move_attack(aim-at,false,dt)
		if t >= 1 or (not moved and t > .65):
			m.begin("hold" if m.pressing else "rest",&"recovery",.76)
			body.velocity = Vector2.ZERO
		return
	body.velocity = Vector2(0,180)
	body.move_and_slide()
	body.velocity = Vector2.ZERO
	if m.phase == "aim":
		if not m.pressing: m.attack_goal = _land(target)
		m.face(m.attack_goal.x)
		if m.state_time >= m.duration:
			m.attack_origin = body.position
			m.begin("arc",&"attack",clampf(absf(m.attack_goal.x-at.x)/485,.56,.58))
			m.first = false
			if not m.pressing:
				next_pounce = 1.02
				turn = other
		return
	var flying := _alive("fly")
	var plane: Move = group.fly
	if m.phase == "rest" and m.state_time < m.duration: return
	if m.phase == "hold":
		if flying and plane.phase in ["drop","line","rush"] and m.state_time < 4: return
		m.pressing = false
		m.begin("rest",&"recovery",.32)
		return
	if not body.is_on_floor(): return
	if m.role == "press" and flying and plane.phase in ["drop","line"] and _top() <= 612 and not _on_deck(at.x):
		m.pressing = true
		m.attack_goal = _land(MID+60*signf(at.x-MID))
		m.face(m.attack_goal.x)
		m.begin("aim",&"telegraph",.44)
		return
	if m.role == "near" and m.first and m.state_time < .48: return
	if next_pounce > 0 or (_alive(other) and group[other].phase in ["arc","aim"] and not group[other].pressing): return
	if turn == other and _alive(other) and group[other].phase != "hold" and not group[other].pressing and group[other].state_time < 1.1: return
	if flying and (plane.phase == "rush" or (plane.phase == "line" and plane.clear_time > .28)): return
	m.pressing = false
	m.attack_goal = _land(target)
	m.face(target)
	m.begin("aim",&"telegraph",.55)

func _on_deck(x: float) -> bool:
	return absf(x-MID) < 120

func _flight(m: Move, dt: float) -> void:
	var body := m.actor.motor
	var at := body.position
	var blocked := _top() <= RUN+16.5
	var finish := MID+m.side*317 if m.outward else MID-m.side*317
	if m.phase != "over" and absf(at.x-MID) < 133 and _top() < at.y+22:
		# The rising deck caught the crossing. Break off above it.
		m.attack_origin = at
		m.attack_goal = Vector2(MID+m.side*237,510)
		m.begin("over",&"idle",.87)
	match m.phase:
		"start","rest":
			if m.phase == "rest" and m.state_time < m.duration: return
			m.side = 1 if at.x > MID else -1
			m.outward = blocked and not _alive("press") and (session.player.position.x-MID)*m.side > 264
			m.face(MID+m.side*317 if m.outward else MID)
			m.begin("drop",&"idle",.4)
			m.attack_goal = Vector2(MID+m.side*(168 if m.outward else 272),RUN)
		"drop":
			body.move_attack((m.attack_goal-at).limit_length(220*dt),false,dt)
			if at.distance_to(m.attack_goal) < 2 or m.state_time > .95:
				body.velocity = Vector2.ZERO
				m.clear_time = 0
				m.begin("line",&"telegraph",READY)
		"line":
			m.clear_time = 0 if blocked and not m.outward else m.clear_time+dt
			m.attack_goal = Vector2(MID+m.side*119 if blocked and not m.outward else finish,RUN)
			if blocked and not m.outward and m.state_time > (2.65 if _alive("press") else .84):
				if (session.player.position.x-MID)*m.side < 120:
					m.attack_origin = at
					m.attack_goal = Vector2(MID-m.side*250,510)
					m.begin("over",&"idle",1.27)
				else:
					m.begin("rush",&"attack",.38)
			elif m.clear_time >= READY:
				m.begin("rush",&"attack",.91)
		"rush":
			var target := Vector2(finish,RUN)
			if not body.move_attack((target-at).limit_length(680*dt),false,dt) or absf(at.x-finish)<2 or m.state_time >= m.duration:
				body.velocity = Vector2.ZERO
				m.begin("rest",&"recovery",.78)
		"over":
			var t := minf(1,m.state_time/m.duration)
			var aim := m.attack_origin.lerp(m.attack_goal,t)-Vector2(0,105*sin(t*PI))
			body.move_attack(aim-at,false,dt)
			if t >= 1: m.begin("rest",&"recovery",.28)

func telemetry() -> Dictionary:
	var out := {}
	for key: String in group:
		if not _alive(key): continue
		var m: Move = group[key]
		out[str(m.source_id)] = {"role":key,"phase":m.phase,"state":m.state,"state_time":m.state_time,"goal":[m.attack_goal.x,m.attack_goal.y],"clear":m.clear_time,"pressing":m.pressing}
	return out

func _draw() -> void:
	if arrival.is_finite() and site.arena.warning_points.size() == 3:
		var at := to_local(session.room.to_global(site.arena.warning_points[2]))
		var p := to_local(session.room.to_global(arrival+Vector2(0,15)))
		var ink := Color("#ffe292") if site.arena.remaining > .54 else Color("#ff7658")
		draw_dashed_line(at,p,Color("#422737"),5,8)
		draw_dashed_line(at,p,ink,2,8)
		for c: Color in [Color("#422737"),ink]:
			var width := 5 if c != ink else 2
			draw_polyline(PackedVector2Array([p+Vector2(-9,-19),p+Vector2(0,-9),p+Vector2(9,-19)]),c,width)
			draw_line(p-Vector2(19,0),p+Vector2(19,0),c,width)
	for key: String in group:
		if not _alive(key): continue
		var m: Move = group[key]
		var goal := to_local(session.room.to_global(m.attack_goal))
		if m.phase == "line":
			var at := to_local(m.actor.motor.global_position)
			var tint := Color("#ffdfa0") if m.clear_time < .89 else Color("#ff7153")
			var start := at+Vector2(-17*m.side,0)
			draw_line(start,goal,Color("#532e34"),3)
			draw_line(start,goal,tint,1.5)
			draw_circle(goal,3,tint)
			draw_arc(at,22,-PI/2,TAU*m.clear_time/READY-PI/2,40,tint,2)
		if m.phase in ["aim","arc","plunge"]:
			var p := goal+Vector2(0,15)
			var tint := Color("#ffd376") if m.pressing else Color("#ff7957")
			var w := 16 + (1-m.state_time/m.duration)*10 if m.phase == "aim" else 16.0
			for c: Color in [Color("#482b30"),tint]:
				draw_polyline(PackedVector2Array([p+Vector2(-w,-6),p+Vector2(-w,0),p+Vector2(w,0),p+Vector2(w,-6)]),c,4 if c != tint else 2)
