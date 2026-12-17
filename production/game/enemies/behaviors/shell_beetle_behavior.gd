extends EnemyAttackBehavior
## A defensive, weight-bearing animal. Only this behavior moves the shell.
## The room owns durable acceptance of the first alarm and re-entry policy.
signal cue(event: StringName)
const Config = preload("res://game/enemies/species/shell_beetle_definition.gd")
var tucked_left := 0.0
var block_point := Vector2.ZERO
var _contact: DemoContactEmitter
var _horn := CollisionShape2D.new()
var _player_shape: CollisionShape2D
var _rolling: StringName
var clock := 0.0
var pinned := false
var pulse := 0.0
var facing := -1
var _config: Config
var _shell: StaticBody2D
var _shape: CollisionShape2D
var _path: Array[Vector2] = []
var _stride := 0.0
var _remember: Callable
var _remember_dead: Callable
var _descent_tick := -1

func configure(owner_actor: EnemyActor, target: PlayerController, damage_policy: FrameDamagePolicy, scope: DemoLifetime, id: StringName, safe_points: Array[Vector2]) -> void:
	super(owner_actor,target,damage_policy,scope,id,safe_points)
	_config = actor.definition as Config
	actor.process_physics_priority = 200 # Horizontal runs yield to the player's accepted step.
	process_physics_priority = target.process_physics_priority - 1
	actor.motor.remove_from_group(&"grapple_target")
	_shell = actor.motor.get_node("Shell")
	_shape = _shell.get_node("CollisionShape2D")
	_shape.shape = RectangleShape2D.new()
	_horn.shape = RectangleShape2D.new()
	(_horn.shape as RectangleShape2D).size = _config.horn_size
	actor.motor.add_child(_horn)
	_player_shape = target.motor.get_node("CollisionShape2D")
	_contact = DemoContactEmitter.attach(actor.motor,policy,target,id,DamageRequest.Kind.MONSTER,_config.collision_size * 0.5)
	_contact.contact_test_provider = _touches
	_contact.enabled = false
	if policy != null: policy.batch_resolved.connect(_resolved)
	state = &"watch"

# Two flat runs and two descending leaps. All offsets are relative to the
# authored sole, in the same coordinate system as the room's other placements.
func configure_escape(offsets: Array, settled := false, remember := Callable()) -> bool:
	if not Config.valid_escape_path(offsets): return false
	_path.clear()
	for row: Array in offsets:
		_path.append(home + Vector2(row[0],row[1]))
	facing = int(signf(offsets[0][0]))
	_horn.position = _config.horn_rect(facing).get_center()
	bind_memory(settled,remember)
	return true

func bind_memory(settled: bool, remember: Callable, dead := false, remember_dead := Callable()) -> void:
	_remember_dead = remember_dead
	_remember = remember
	reset(settled or dead)
	if dead and not actor.health.terminal: actor.restore_instance_health(0)

func accept_death() -> bool:
	return _remember_dead.is_null() or (_remember_dead.is_valid() and _remember_dead.call() == true)

func reset(settled := false) -> void:
	actor.brain.direction = facing
	tucked_left = 0.0
	_rolling = &""
	_contact.enabled = false
	_horn.disabled = actor.health.terminal
	clock = 0.0
	pulse = 0.0
	pinned = false
	_stride = 0.0
	_descent_tick = -1
	actor.motor.reset_at(_path[3] if settled else home)
	_shell.collision_layer = 1
	_set_one_way(settled)
	_set_state(&"rest" if settled else &"watch")
	state_time = 0.0
	if actor.health.terminal: enter_empty(false)
	cue.emit(&"reset")

func _set_one_way(enabled: bool, moving := false) -> void:
	# The player's entire body must clear the underside for a drop-through
	# exception to expire. Use only the ridge once lowered, with room below
	# for a standing player. Do not let a descending shell take that exception
	# away to another floor before the player has cleared it.
	var size := _config.collision_size
	var height := 2.0 if enabled else size.y
	(_shape.shape as RectangleShape2D).size = Vector2(size.x,height)
	_shell.position.y = -size.y + height * 0.5
	_shape.one_way_collision = enabled
	if enabled and not moving:
		if not _shell.is_in_group(&"one_way_platform"): _shell.add_to_group(&"one_way_platform")
	elif _shell.is_in_group(&"one_way_platform"):
		_shell.remove_from_group(&"one_way_platform")

func guarded(point: Vector2) -> bool:
	return tucked_left > 0 or actor.motor.to_local(point).y < -_config.exposed_height

func block(point: Vector2) -> void:
	block_point = point
	cue.emit(&"block")

func withdraw(point: Vector2) -> void:
	block_point = point
	tucked_left = _config.tuck_seconds
	_contact.enabled = false
	_horn.disabled = true
	_set_one_way(true,state in [&"hop",&"drop"])
	actor.motor.stop()
	cue.emit(&"tuck")

func _touches(origin: Vector2, _previous: Vector2, at: Vector2, half: Vector2) -> bool:
	# Test after the controller has resolved the current ridge. Landing
	# margins and shallow diagonal grazes stay above the exposed band.
	var player := Rect2(at - origin - half, half * 2)
	var size := _config.collision_size
	var sides := Rect2(-size.x * 0.5, -_config.exposed_height, size.x, _config.exposed_height)
	# A sliding ridge can leave a few pixels of a departing rider's heel
	# beside its trailing edge. Never trim the horn or solid stop surfaces.
	if _shape.one_way_collision:
		sides = sides.grow_individual(-4,0,-4,0)
	return player.intersects(sides.grow(controller.motor.safe_margin + 0.1)) or player.intersects(_config.horn_rect(facing))

func _clear() -> bool:
	# A shallow overlap is safe for landing but still blocks re-expansion
	# of the upper solid body. A rider exactly on the top can stay there.
	var offset := _player_shape.global_position - actor.motor.global_position
	var player := Rect2(offset + _player_shape.shape.get_rect().position, _player_shape.shape.get_rect().size)
	var size := _config.collision_size
	var body := Rect2(-size.x * 0.5, -size.y, size.x, size.y)
	player = player.grow_individual(1,1,1,0)
	return not player.intersects(body) and not player.intersects(_config.horn_rect(facing))

func _resolved(results: Array[DamageResult]) -> void:
	for result in results:
		if result.request.contact and result.request.source_id == source_id and result.hp_lost > 0:
			cue.emit(&"contact")

func enter_empty(announce: bool) -> void:
	_contact.enabled = false
	_horn.disabled = true
	tucked_left = 0
	_rolling = &"run" if state in [&"watch",&"rear"] else state
	state = &"empty"
	_set_one_way(true,_rolling != &"rest")
	if announce: cue.emit(&"empty")

func duration() -> float:
	match _rolling if actor.health.terminal else state:
		&"rear": return _config.telegraph_duration
		&"run": return absf(home.x - _path[0].x) / _config.patrol_speed
		&"hop": return _config.hop_seconds
		&"dash": return absf(_path[1].x - _path[2].x) / _config.patrol_speed
		&"drop": return _config.drop_seconds
	return 0.0

func presentation_state() -> Dictionary:
	return {"phase_duration":duration()}

# Cancellation of combat intent has no effect on a noncombat escape.
func cancel() -> void:
	pass

# The falling ridge must already be at this tick's height when the player
# sweeps against it. A slower player keeps falling under their own gravity.
# Consume the actor's normal late step even if this descent ends in a dash.
func _physics_process(delta: float) -> void:
	# A spent shell keeps its momentum down both ledges, even though
	# EnemyActor has stopped ticking. It never walks or attacks again.
	if actor.health.terminal:
		if _rolling in [&"", &"rest"] or not lifetime.active or not controller.active or controller.actor_resources.health.terminal: return
		state_time += delta
		if _rolling in [&"hop", &"drop"]: _fall(_rolling)
		else: _run(delta)
		return
	if state not in [&"hop", &"drop"] or not actor.is_physics_processing(): return
	advance(delta)
	_descent_tick = Engine.get_physics_frames()

func advance(delta: float) -> bool:
	if _descent_tick == Engine.get_physics_frames() or _path.is_empty() or not _active(): return true
	clock += delta
	if tucked_left > 0:
		var previous := tucked_left
		tucked_left = maxf(0, tucked_left - delta)
		if previous > _config.peek_seconds and tucked_left <= _config.peek_seconds: cue.emit(&"peek")
		if tucked_left <= 0:
			if not _clear():
				tucked_left = delta
				return true
			_horn.disabled = false
			_contact.enabled = true
			_set_one_way(state not in [&"watch",&"rear",&"run"],state in [&"hop",&"drop"])
			cue.emit(&"emerge")
		if state not in [&"hop",&"drop"]: return true
	elif not _contact.enabled and _clear():
		_contact.enabled = true
	state_time += delta
	pulse = maxf(0.0, pulse - 4.0 * delta)
	var before := actor.motor.global_position
	match state:
		&"watch":
			var offset := controller.motor.global_position - home
			offset.x *= -facing
			if _config.low_sight.has_point(offset) or _config.high_sight.has_point(offset):
				if _remember.is_null() or (_remember.is_valid() and _remember.call() == true):
					_set_state(&"rear")
					cue.emit(state)
		&"rear":
			if state_time >= duration():
				_set_state(&"run")
				_run(0.0)
				if not pinned: cue.emit(&"run")
		&"run", &"dash":
			_run(delta)
		&"hop", &"drop":
			_fall(state)
	actor.motor.velocity = (actor.motor.global_position - before) / delta
	return true

func _fall(phase: StringName) -> void:
	var hop := phase == &"hop"
	var t := minf(1.0, state_time / duration())
	var start := _path[0 if hop else 2]
	var end := _path[1 if hop else 3]
	actor.motor.global_position = start + (end - start) * Vector2(t,t*t)
	_shell.force_update_transform()
	if t >= 1.0:
		pulse = 1.0
		if not hop: _set_one_way(true)
		_next(&"dash" if hop else &"rest",&"land" if hop else &"rest")

func _next(phase: StringName, event: StringName) -> void:
	if actor.health.terminal:
		_rolling = phase
		state_time = 0
	else:
		_set_state(phase)
		cue.emit(event)

func _run(delta: float) -> void:
	var first := (_rolling if actor.health.terminal else state) == &"run"
	var here := actor.motor.global_position
	var rim := _path[0 if first else 2].x
	var next := move_toward(here.x,rim,_config.patrol_speed * delta)
	var half: Vector2 = _player_shape.shape.get_rect().size * 0.5
	var p := _player_shape.global_position
	# Sweep the entire leading edge. After takeoff, only a rider above the
	# one-way surface can halt the second run. Never carry or push the player.
	var span := _config.collision_size.x * 0.5 + half.x + controller.motor.safe_margin
	var overlap := p.x >= minf(here.x,next) - span and p.x <= maxf(here.x,next) + span
	var gap := p.y + half.y - (here.y - _config.collision_size.y)
	var was_pinned := pinned
	pinned = overlap and (absf(gap) <= 1.0 or (first and not actor.health.terminal and gap >= 0 and p.y - half.y < here.y))
	if pinned != was_pinned and not actor.health.terminal: cue.emit(&"pin" if pinned else &"run")
	if pinned:
		state_time -= delta
		return
	actor.motor.global_position.x = next
	_stride += absf(next - here.x)
	if _stride >= _config.stride:
		_stride = fmod(_stride, _config.stride)
		if not actor.health.terminal: cue.emit(&"step")
	if next == rim:
		_set_one_way(true,true)
		var phase := &"hop" if first else &"drop"
		_next(phase,phase)
