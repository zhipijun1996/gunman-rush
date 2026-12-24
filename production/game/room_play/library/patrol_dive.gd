extends Node2D
## Sensors arm the ordinary diver. Its native sight test, warning, committed
## dive and recovery remain in charge even after the player leaves a sensor.
var player: PlayerMotor
var bird: EnemyActor
var nest: Vector2
var patrol_center: Vector2
var zone: Area2D
var mobile := false
var launched := false

func setup(motor: PlayerMotor, actor: EnemyActor, params: Dictionary, origin: Vector2, saved: Dictionary) -> void:
	player = motor
	bird = actor
	nest = origin
	bird.definition.patrol_half_width = 4
	bird.definition.patrol_speed = 322
	bird.definition.activation_range = 1
	bird.definition.telegraph_duration = .48
	bird.definition.return_speed = 275
	bird.brain.direction = saved.get("direction",params.direction)
	zone = _sensor(self,params.zone)
	zone.body_entered.connect(_enter)
	mobile = params.has("patrol_center")
	if mobile:
		patrol_center = FixedWorldProvider.point(params.patrol_center)
		# Entry sensors re-evaluate the new player. A committed attack finishes
		# its old run before returning to the original perch.
		launched = bird.attack_behavior.home.is_equal_approx(patrol_center)
		if bird.attack_behavior.state == &"idle": _release()
		_sensor(self,params.corridor).body_exited.connect(_leave)
		_sensor(bird.motor,params.proximity).body_entered.connect(_awaken)
	else:
		zone.body_exited.connect(_leave)
	if bird.attack_behavior.state == &"telegraph": bird.definition.activation_range = 520
	bird.attack_behavior.state_changed.connect(_rest)

func _sensor(host: Node2D, raw: Array) -> Area2D:
	var bounds := FixedWorldProvider.rect(raw)
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = player.collision_layer
	area.monitorable = false
	area.position = bounds.get_center()
	area.add_child(WorldHazardGeometry.rectangle_shape(bounds.size))
	host.add_child(area)
	return area

func _idle() -> bool:
	return is_instance_valid(bird) and not bird.health.terminal and bird.attack_behavior.state == &"idle"

func _enter(body: Node2D) -> void:
	if body != player or not _idle(): return
	if mobile:
		launched = true
		bird.attack_behavior.home = patrol_center
	else:
		_awaken(body)

func _awaken(body: Node2D) -> void:
	if body == player and (not mobile or launched) and _idle():
		bird.definition.activation_range = 520

func _rest(state: StringName) -> void:
	if state == &"recovery":
		_release()
	elif state == &"idle" and zone.overlaps_body(player):
		_enter(player)

func _leave(body: Node2D) -> void:
	if body == player and _idle(): _release()

func _release() -> void:
	bird.definition.activation_range = 1
	if mobile:
		launched = false
		bird.attack_behavior.home = nest
