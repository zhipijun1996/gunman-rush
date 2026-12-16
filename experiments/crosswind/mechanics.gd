extends Node2D
## P07 keeps the production enemy, contact and damage clocks. The room owns
## placement, the rest cycle and the final interaction.
const CLEAR_FLAG := "encounter_P07_clear"
var room
var enemies: Array[EnemyActor] = []
var waves: Array[int] = []
var hits := 0
var lost_hp := 0.0
var deaths := 0
var hurt_left := 0.0
var events: Array[Dictionary] = []
var flags := {}
var cleared: bool:
	get: return flags.get(CLEAR_FLAG, false)
var gate_rect: Rect2
var console: Vector2
var radius := 64.0
var gates: Array[Rect2] = [Rect2(900,372,44,234),Rect2(1949,319,44,199)]
var slots: Array[Rect2] = [gates[0],Rect2(1390,603,270,32)]
var _doors: Array[StaticBody2D] = []
var _shells: Array[StaticBody2D] = []
var _gate: StaticBody2D
var _stage: Node2D
var _policy: FrameDamagePolicy
var _retry_left := 0.0

func setup(host: Node2D) -> void:
	room = host
	var door: Array = room.layout.exits[1]
	gate_rect = Rect2(room.size_world.x - 12, door[1], 12, door[2] - door[1])
	_gate = room.add_box(gate_rect)
	_gate.collision_mask = 0
	for rect in gates:
		var door_body: StaticBody2D = room.add_box(rect)
		door_body.collision_mask = 0
		_doors.append(door_body)
	var station: Array = room.layout.get("console",[2100,494])
	console = Vector2(station[0],station[1])
	room.actor.interact_requested.connect(_interact)

func reset(fresh: bool) -> void:
	hurt_left = 0.0
	_retry_left = 0.0
	if fresh or not is_instance_valid(_stage):
		if is_instance_valid(_stage):
			_policy.lifetime.end()
			_stage.free()
		enemies.clear()
		waves.clear()
		hits = 0
		lost_hp = 0.0
		deaths = 0
		events.clear()
		flags.clear()
		_stage = Node2D.new()
		add_child(_stage)
		_policy = FrameDamagePolicy.new()
		_policy.lifetime = DemoLifetime.new()
		_stage.add_child(_policy)
		_policy.register_player_controller(room.actor)
		_policy.register_target(&"player",room.actor.actor_resources.health,true)
		_policy.player_fatal.connect(_fatal)
		_policy.batch_resolved.connect(_record_batch)
		for shell in _shells: shell.free()
		_shells.clear()
		for i in 2:
			_doors[i].collision_layer = 1
			_place(i)
	else:
		# A fatal batch ends its lifetime. Keep each instance's HP, position
		# and embedded state, but invalidate attacks aimed at the previous life.
		var previous := _policy.lifetime
		previous.end()
		_policy.lifetime = DemoLifetime.new()
		_policy.lifetime.epoch = previous.epoch
		_policy.lifetime.actor_epoch = previous.actor_epoch
		for enemy in enemies:
			enemy.encounter_lifetime = _policy.lifetime
			if enemy.attack_behavior:
				enemy.attack_behavior.lifetime = _policy.lifetime
				enemy.cancel_attacks()
	_policy.protect_player()
	_gate.collision_layer = 0 if cleared else 1
	queue_redraw()

func _place(i: int) -> void:
	var body := EnemyFactory.create_for_behavior(&"fan_sentry")
	var enemy := body.get_node("Actor") as EnemyActor
	var d := enemy.definition
	d.health_definition.max_health = 1
	d.health_definition.initial_current = 1
	d.collision_size = Vector2(40,32) if i == 0 else Vector2(32,40)
	d.telegraph_duration = .62
	d.recovery_duration = .35
	d.attack_speed = 730
	d.patrol_speed = 475
	var id: StringName = &"P07_horizontal" if i == 0 else &"P07_vertical"
	body.name = id
	body.position = Vector2(264,318) if i == 0 else Vector2(1678,309)
	body.get_node("Presentation").free()
	var view := preload("cast/feedback.gd").new()
	view.name = "Presentation"
	body.add_child(view)
	_stage.add_child(body)
	var flight := preload("cast/flight.gd").new()
	enemy.attack_behavior = flight
	enemy.add_child(flight)
	enemy.bind_encounter(room.actor,_policy,_policy.lifetime,id,[])
	flight.configure(enemy,room.actor,_policy,_policy.lifetime,id,[])
	_policy.bind_damageable(id,enemy.damageable,enemy.health)
	var touch := DemoContactEmitter.attach(body,_policy,room.actor,id,DamageRequest.Kind.MONSTER,d.collision_size*.5)
	flight.prepare(self,i,touch)
	enemy.defeated.connect(_release.bind(i))
	enemies.append(enemy)
	waves.append(i+1)

func _release(enemy: EnemyActor, i: int) -> void:
	_doors[i].collision_layer = 0
	var shell := Rect2(enemy.motor.global_position-Vector2(27,9),Vector2(54,12))
	enemy.attack_behavior.shell = shell
	_shells.append(room.add_box(shell,true))

func remaining(wave := 0) -> int:
	var count := 0
	for i in enemies.size():
		if (wave == 0 or waves[i] == wave) and not enemies[i].health.terminal:
			count += 1
	return count

func at_console() -> bool:
	return console.distance_to(room.player.position) <= radius

func can_confirm() -> bool:
	return not cleared and room.actor.active and not room.actor.actor_resources.health.terminal \
		and waves.has(1) and waves.has(2) and remaining() == 0 and at_console()

func _interact() -> void:
	if not can_confirm(): return
	flags[CLEAR_FLAG] = true
	_gate.collision_layer = 0
	events.append({"tick":room.tick,"kind":"confirm","id":CLEAR_FLAG})
	GameAudio.cue(self,&"confirm")
	queue_redraw()

func _record_batch(results: Array[DamageResult]) -> void:
	# Host priority 200 has incremented tick before production commit at 1000.
	for result in results:
		if result.hp_lost <= 0: continue
		var player_hit := result.request.target_id == &"player"
		var id := result.request.source_id if player_hit else result.request.target_id
		var kind := "defeat" if result.lethal else "hit"
		if player_hit:
			hits += 1
			lost_hp += result.hp_lost
			hurt_left = .3
			kind = "hurt"
		events.append({"tick":room.tick-1,"kind":kind,"id":String(id),
			"hp":result.health.current,"amount":result.hp_lost})
		if player_hit and result.lethal:
			events.append({"tick":room.tick-1,"kind":"death","id":"player"})
	if not results.is_empty(): queue_redraw()

func _fatal() -> void:
	deaths += 1
	room.actor.die()
	_retry_left = .65

func _physics_process(delta: float) -> void:
	# Host does not advance a dead player.
	if _retry_left <= 0: return
	_retry_left -= delta
	if _retry_left > 0: return
	var wall: bool = room.actor.traversal.wall_enabled
	var hook: bool = room.actor.traversal.hook_enabled
	room.restart(room.port,false)
	room.gear(wall,hook)
	events.append({"tick":room.tick,"kind":"respawn","id":"player"})

func advance(delta: float) -> void:
	hurt_left = maxf(0,hurt_left - delta)
	if not room.art: queue_redraw()

func _draw_bug(i: int) -> void:
	var enemy := enemies[i]
	var bug = enemy.attack_behavior
	var pos := enemy.motor.global_position
	if enemy.health.terminal:
		var shell: Rect2 = bug.shell
		draw_rect(shell,Color("65838f"))
		draw_line(shell.position, shell.position + Vector2(shell.size.x,0),Color("adede6"),3)
		return
	var axis: Vector2 = bug.locked_direction
	var across := Vector2.DOWN if i == 0 else Vector2.RIGHT
	var hot: bool = bug.aligned and bug.state != &"idle"
	var accent := Color("fff4a9") if hot else Color("72c7bc")
	draw_rect(gates[i],Color("926b65"))
	draw_rect(slots[i],accent.darkened(.42))
	for step in 5:
		var tooth := slots[i].position + across * (24 + step*(46 if i==0 else 54))
		draw_polyline(PackedVector2Array([tooth-across*11,tooth+axis*11,tooth+across*11]),accent,4)
	var warning := 0.0
	if bug.state == &"telegraph":
		warning = minf(1.0,bug.state_time/enemy.definition.telegraph_duration)
		draw_dashed_line(pos,bug.attack_goal,Color("ffe29a"),1.5+warning,9)
		draw_line(bug.attack_goal-across*18,bug.attack_goal+across*18,Color.WHITE,4)
	if bug.state == &"attack":
		draw_line(pos,pos-axis*55,Color("f8a275"),6)
		warning = 1.0
	var tint := Color.WHITE if bug.armor_left > 0 else Color("e27957")
	if not bug.awake: tint = tint.darkened(.32)
	for side: int in [-1,1]:
		var wing := pos - axis*18 + across*side*(27-17*warning)
		draw_line(pos,wing,tint.lightened(.2),5)
	var points := PackedVector2Array([pos+axis*20,pos+across*16,
		pos-axis*20+across*10,pos-axis*20-across*10,pos-across*16])
	draw_colored_polygon(points,tint)
	draw_circle(pos,11,Color("48272b"))
	if bug.embedded:
		draw_circle(pos,8,Color("fff0a5"))
		draw_arc(pos,15,0,TAU,24,Color("fff0a5"),2)
	elif bug.awake:
		draw_circle(pos+axis*4,3+warning*3,Color.WHITE)

func _draw() -> void:
	if not room or room.art: return
	for i in enemies.size(): _draw_bug(i)
	var ready := remaining() == 0
	var glow := Color("73e6da") if cleared else Color("ffe096") if ready else Color("ee816e")
	if not cleared:
		draw_rect(gate_rect,glow)
		for i in int(gate_rect.size.y/20):
			var corner := gate_rect.position + Vector2(0,i*20)
			draw_line(corner,corner + Vector2(12,12),Color("293543"),4)
	draw_line(console,console + Vector2(0,20),Color("a1a9b0"),4)
	draw_circle(console,12,Color("202938"))
	draw_circle(console,10,glow,false,2)
	for wave in [1,2]:
		draw_circle(console + Vector2(4 * (wave * 2 - 3),0),2.7,
			Color("73e6da") if remaining(wave) == 0 else glow)
	if can_confirm():
		# A player jumping through the prompt must never hide it with their HP.
		var badge := console + Vector2(0,-68)
		if absf(room.player.position.x - badge.x) < 30 and room.player.position.y < badge.y + 51:
			badge.x += 38 if room.player.position.x <= badge.x else -38
		draw_circle(badge,14,Color("172333"))
		draw_circle(badge,14,glow,false,1.5)
		draw_string(ThemeDB.fallback_font,badge+Vector2(-12,6),"W",HORIZONTAL_ALIGNMENT_CENTER,24,17,glow)
	var health: HealthState = room.actor.actor_resources.health
	var point: Vector2 = room.player.position + Vector2(-17,-39)
	draw_rect(Rect2(point-Vector2(2,2),Vector2(7*health.capacity+3,9)),Color("131f2c"))
	for i in int(health.capacity):
		var pip := Rect2(point + Vector2(i*7,0),Vector2(6,5))
		if i < health.current:
			draw_rect(pip,Color("ff9a79"))
		else:
			draw_rect(pip,Color("8f9fad"),false,1)
			if i == int(health.current) and hurt_left > 0:
				draw_rect(pip,Color(1,.94,.61,hurt_left/.3))
	if hurt_left > 0:
		draw_arc(room.player.position,24 + 32 * (.3-hurt_left),0,TAU,24,Color(1,.44,.32,hurt_left/.3),2)
