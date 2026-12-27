extends "bird_contact.gd"
## A diver guards a fixed landing, visible together with its target before
## the dip. In addition to its body, the swept beak can hit once per flight.
signal chime(pitch: float)
const DEFAULTS := {
	"range":240.0, "above":75.0, "below":166.0, "dip_speed":400.0,
	"warning_frames":33, "rest_frames":84, "speed":440.0, "return_speed":235.0
}
var tuning: Dictionary
var frame_bounds: Rect2
var camera: Vector2
var previous: Vector2
var face: float
var stop: Vector2
var since := 0
var tick := -1
var hit := -100
var bit := false

func prepare(owner_actor: EnemyActor, params: Dictionary, bounds: Rect2) -> void:
	tuning = params
	frame_bounds = bounds.grow_individual(-400, -225, -400, -225)
	attack_goal = FixedWorldProvider.point(params.target) - Vector2(0, 24)
	face = signf(attack_goal.x - owner_actor.motor.position.x)
	stop = attack_goal - Vector2(face * 28, 0)
	var spec := owner_actor.definition
	spec.initial_direction = int(face)
	spec.activation_range = tuning.range
	spec.collision_size = Vector2(36, 36)
	spec.telegraph_duration = tuning.warning_frames / 60.0
	spec.recovery_duration = tuning.rest_frames / 60.0
	spec.attack_speed = tuning.speed
	spec.return_speed = tuning.return_speed
	# The rest phase itself owns the response to a hit. Never stack generic
	# recoil or hit stun on this fixed flight path. Keep shared feedback intact.
	owner_actor.damage_feedback = owner_actor.damage_feedback.duplicate()
	owner_actor.damage_feedback.enemy_knockback_seconds = 0

func bind_hits() -> void:
	camera = controller.motor.position
	previous = camera
	var shape := CircleShape2D.new()
	shape.radius = actor.definition.collision_size.x * .5
	actor.motor.get_node("CollisionShape2D").shape = shape
	actor.damageable.damaged.connect(_struck)
	_set_state(&"wait")

# Keep the committed flight clock independent of the new room tick. The
# target's previous position belongs to this visit, never to the old one.
func flight_snapshot() -> Dictionary:
	return {"age":tick - since,"bit":bit}

func restore_region_state(saved: Dictionary) -> bool:
	if not super(saved): return false
	var flight: Dictionary = saved.get("flight",{})
	since = tick - int(flight.get("age",0))
	bit = flight.get("bit",false)
	return true

func _struck(_context: Dictionary) -> void:
	hit = tick
	if actor.health.terminal:
		_change(&"down")
	elif state in [&"ready", &"dip", &"wait"]:
		_change(&"rest")

func _change(next: StringName) -> void:
	since = tick
	_set_state(next)

func cancel() -> void:
	if is_instance_valid(actor):
		_change(&"down" if actor.health.terminal else &"rest")

func _can_engage() -> bool:
	var offset := controller.motor.position - attack_goal
	var center := camera.clamp(frame_bounds.position, frame_bounds.end)
	var view := Rect2(center - Vector2(400,225), Vector2(800,450))
	return absf(offset.x) < actor.definition.activation_range and offset.y - 24 >= -tuning.above \
		and offset.y - 24 <= tuning.below and view.has_point(actor.motor.position) and view.has_point(attack_goal)

func _repositioned() -> void:
	super()
	previous = controller.motor.position

func _sweep(start: Vector2, end: Vector2) -> void:
	if _protected(controller.motor.global_position): return
	if controller.traversal != null and controller.traversal.protects_contact(actor.motor): return
	var offset := Vector2(face * 25, 0)
	var a := start + offset - previous
	var b := end + offset - controller.motor.position
	var bounds := AABB(Vector3(-18,-24,-1), Vector3(36,48,2))
	if bounds.intersects_segment(Vector3(a.x,a.y,0), Vector3(b.x,b.y,0)) == null: return
	var request := DamageRequest.new()
	request.token = lifetime.token()
	request.actor_epoch = lifetime.actor_epoch
	request.health_epoch = controller.actor_resources.health.epoch
	request.event_id = "%s_%d" % [source_id, _serial]
	request.source_id = source_id
	request.target_id = &"player"
	request.hit_direction = Vector2(face, 0)
	request.contact = true
	bit = policy.submit(request)

func advance(delta: float) -> bool:
	if not _active(): return true
	tick += 1
	if _actor_epoch != lifetime.actor_epoch:
		_actor_epoch = lifetime.actor_epoch
		previous = controller.motor.position
		cancel()
	camera = camera.lerp(controller.motor.position, .12)
	state_time += delta
	var age := tick - since
	var p := actor.motor.position
	match state:
		&"wait":
			if _can_engage(): _change(&"dip")
		&"dip":
			p.y = move_toward(p.y, attack_goal.y, tuning.dip_speed * delta)
			if p.y == attack_goal.y:
				_change(&"ready")
				chime.emit(1.75)
		&"ready":
			if age == 16: chime.emit(2.05)
			if age >= tuning.warning_frames:
				_serial += 1
				bit = false
				_change(&"strike")
		&"strike":
			var next := p.move_toward(stop, actor.definition.attack_speed * delta)
			if not bit: _sweep(p, next)
			p = next
			if p == stop: _change(&"rest")
		&"rest":
			if age >= tuning.rest_frames: _change(&"return")
		&"return":
			p = p.move_toward(home, actor.definition.return_speed * delta)
			if p == home: _change(&"wait")
	actor.motor.position = p
	previous = controller.motor.position
	return true

func report() -> Dictionary:
	return {"uid":source_id, "state":state, "hp":actor.health.current, "x":actor.motor.position.x,
		"y":actor.motor.position.y, "contact":bit}
