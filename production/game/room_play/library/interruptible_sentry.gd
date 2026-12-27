extends "bird_contact.gd"
## Horizontal sentry. Face the player until aim locks, recoil on firing.
## A committed nonlethal hit interrupts the warning even during hit stun.
const DEFAULTS := {
	"range":345.0, "height":180.0, "below":100.0, "track":0.85,
	"warning":1.1, "interruption":1.0, "recovery":1.3,
	"recoil":120.0, "recoil_speed":660.0, "duration":0.21, "return_speed":52.0,
	"projectile_speed":310.0, "distance":365.0, "radius":9.0
}
var tuning: Dictionary
var interrupted := 0

func prepare(owner_actor: EnemyActor, params: Dictionary, _bounds: Rect2) -> void:
	tuning = params
	var spec := owner_actor.definition
	spec.initial_direction = -1
	spec.activation_range = tuning.range
	spec.telegraph_duration = tuning.warning
	spec.recovery_duration = tuning.recovery
	spec.attack_duration = tuning.duration
	spec.attack_speed = tuning.recoil_speed
	spec.return_speed = tuning.return_speed
	spec.projectile_speed = tuning.projectile_speed
	spec.projectile_lifetime = tuning.distance / tuning.projectile_speed
	spec.projectile_muzzle_pivot = Vector2.ZERO
	spec.projectile_muzzle_reach = 18

func bind_hits() -> void:
	actor.damageable.damaged.connect(_struck)

# Inside the outer ink of the breast and head. Exclude the bell, tail,
# throat glow and flapping wing. Recovery lowers the bird on its feet.
func _overlaps_body(start: Vector2, finish: Vector2, half: Vector2) -> bool:
	var resting := state == &"recovery"
	var breast := Vector2(0, 4 if resting else -1)
	if super(start - breast, finish - breast, half): return true
	var head := Vector2(10, 5) if resting else Vector2(5, -5 if state == &"ruffled" else -8)
	head.x *= actor.brain.direction
	return _swept_disc(start - head, finish - head, half, 10)

func _struck(_context: Dictionary) -> void:
	if actor.health.terminal: return
	actor.motor.stop()
	if state == &"telegraph": interrupted += 1
	_set_state(&"ruffled")

func _can_engage() -> bool:
	var sep := controller.motor.position - actor.motor.position
	return absf(sep.x) <= actor.definition.activation_range and absf(sep.y + 2) <= tuning.height and sep.y < tuning.below

func _turn() -> void:
	var dx := controller.motor.position.x - actor.motor.position.x
	if absf(dx) > 1: actor.brain.direction = 1 if dx > 0 else -1
	locked_direction = Vector2(actor.brain.direction, 0)

func _spit() -> void:
	_launch_volley(actor.motor.global_position + Vector2(0, -4), tuning.radius)
	attack_goal = actor.motor.position - locked_direction * tuning.recoil
	attack_goal.x = clampf(attack_goal.x, tuning.patrol[0], tuning.patrol[1])
	_set_state(&"attack")

func advance(delta: float) -> bool:
	if not _active(): return true
	if lifetime.actor_epoch != _actor_epoch:
		_actor_epoch = lifetime.actor_epoch
		cancel()
	state_time += delta
	var motor := actor.motor
	var spec := actor.definition
	if state == &"ruffled":
		if state_time >= tuning.interruption: _set_state(&"idle")
	elif state == &"attack":
		var dx := attack_goal.x - motor.position.x
		motor.move_attack(Vector2(move_toward(0, dx, spec.attack_speed * delta), 0), true, delta)
		if absf(dx) < 1 or state_time >= spec.attack_duration: _set_state(&"recovery")
	elif state == &"recovery":
		if state_time >= spec.recovery_duration: _set_state(&"idle")
	elif not _can_engage():
		_set_state(&"idle")
		var dx := home.x - motor.position.x
		if absf(dx) > 1:
			actor.brain.direction = 1 if dx > 0 else -1
			motor.move_attack(Vector2(move_toward(0, dx, spec.return_speed * delta), 0), true, delta)
	elif state == &"idle":
		_turn()
		_set_state(&"telegraph")
	elif state == &"telegraph":
		if state_time < tuning.track: _turn()
		if state_time >= spec.telegraph_duration: _spit()
	return true

func report() -> Dictionary:
	var x := 0.0
	for seed in _projectiles:
		if is_instance_valid(seed) and not seed.spent: x = seed.position.x
	return {"seeds":_serial, "interrupted":interrupted, "seed_x":x, "facing":actor.brain.direction}
