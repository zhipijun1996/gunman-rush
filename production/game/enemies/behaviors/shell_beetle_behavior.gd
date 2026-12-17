extends EnemyAttackBehavior
## A harmless, weight-bearing animal. Only this behavior moves the shell.
## The room owns durable acceptance of the first alarm and re-entry policy.
signal cue(event: StringName)
const Config = preload("res://game/enemies/species/shell_beetle_definition.gd")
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
var _descent_tick := -1

func configure(owner_actor: EnemyActor, target: PlayerController, damage_policy: FrameDamagePolicy, scope: DemoLifetime, id: StringName, safe_points: Array[Vector2]) -> void:
	super(owner_actor,target,damage_policy,scope,id,safe_points)
	_config = actor.definition as Config
	actor.process_physics_priority = 200 # Horizontal runs yield to the player's accepted step.
	process_physics_priority = target.process_physics_priority - 1
	actor.motor.remove_from_group(&"grapple_target")
	_shell = actor.motor.get_node("Shell")
	_shape = _shell.get_node("CollisionShape2D")
	var hull: CollisionShape2D = actor.motor.get_node("CollisionShape2D")
	hull.position.y = -_config.collision_size.y * 0.5
	_shape.shape = RectangleShape2D.new()
	state = &"watch"

# Two flat runs and two descending leaps. All offsets are relative to the
# authored sole, in the same coordinate system as the room's other placements.
func configure_escape(offsets: Array, settled := false, remember := Callable()) -> bool:
	if not Config.valid_escape_path(offsets): return false
	_path.clear()
	for row: Array in offsets:
		_path.append(home + Vector2(row[0],row[1]))
	facing = int(signf(offsets[0][0]))
	actor.brain.direction = facing
	bind_memory(settled,remember)
	return true

func bind_memory(settled: bool, remember: Callable) -> void:
	_remember = remember
	reset(settled)

func reset(settled := false) -> void:
	clock = 0.0
	pulse = 0.0
	pinned = false
	_stride = 0.0
	actor.motor.reset_at(_path[3] if settled else home)
	_shell.collision_layer = 1
	_set_one_way(settled)
	_set_state(&"rest" if settled else &"watch")
	state_time = 0.0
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

func duration() -> float:
	match state:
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
	if state not in [&"hop", &"drop"] or not actor.is_physics_processing(): return
	advance(delta)
	_descent_tick = Engine.get_physics_frames()

func advance(delta: float) -> bool:
	if _descent_tick == Engine.get_physics_frames() or _path.is_empty() or not _active(): return true
	clock += delta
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
			var hop := state == &"hop"
			var t := minf(1.0, state_time / duration())
			var start := _path[0 if hop else 2]
			var end := _path[1 if hop else 3]
			actor.motor.global_position = start + (end - start) * Vector2(t,t*t)
			_shell.force_update_transform()
			if t >= 1.0:
				pulse = 1.0
				if not hop: _set_one_way(true)
				_set_state(&"dash" if hop else &"rest")
				cue.emit(&"land" if hop else &"rest")
	actor.motor.velocity = (actor.motor.global_position - before) / delta
	return true

func _run(delta: float) -> void:
	var first := state == &"run"
	var here := actor.motor.global_position
	var rim := _path[0 if first else 2].x
	var next := move_toward(here.x,rim,_config.patrol_speed * delta)
	var player_shape: CollisionShape2D = controller.motor.get_node("CollisionShape2D")
	var half: Vector2 = player_shape.shape.get_rect().size * 0.5
	var p := player_shape.global_position
	# Sweep the entire leading edge. After takeoff, only a rider above the
	# one-way surface can halt the second run. Never carry or push the player.
	var span := _config.collision_size.x * 0.5 + half.x + controller.motor.safe_margin
	var overlap := p.x >= minf(here.x,next) - span and p.x <= maxf(here.x,next) + span
	var gap := p.y + half.y - (here.y - _config.collision_size.y)
	var was_pinned := pinned
	pinned = overlap and (absf(gap) <= 1.0 or (first and gap >= 0 and p.y - half.y < here.y))
	if pinned != was_pinned: cue.emit(&"pin" if pinned else &"run")
	if pinned:
		state_time -= delta
		return
	actor.motor.global_position.x = next
	_stride += absf(next - here.x)
	if _stride >= _config.stride:
		_stride = fmod(_stride, _config.stride)
		cue.emit(&"step")
	if next == rim:
		_set_one_way(true,true)
		_set_state(&"hop" if first else &"drop")
		cue.emit(state)
