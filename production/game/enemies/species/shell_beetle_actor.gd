extends EnemyActor

func reset(policy: StringName = &"legacy_test") -> void:
	super.reset(policy)
	# Shots sweep all layers. Keep one receiver just outside the solid
	# platform so an incoming round cannot pick terrain instead of armour.
	var hull: CollisionShape2D = motor.get_node("CollisionShape2D")
	hull.position.y = -definition.collision_size.y * 0.5
	(hull.shape as RectangleShape2D).size = definition.collision_size + Vector2(2,2)

# Generic hit stun or knockback would displace the supporting surface.
func _accepted_hit(context: Dictionary) -> void:
	if health.terminal or _restoring_instance: return
	attack_behavior.withdraw(context.hit_point)

func _on_death() -> void:
	if attack_behavior: attack_behavior.enter_empty(not _restoring_instance)
	super._on_death()

# The weapon commit may request a second, skill-specific impact. The
# beetle has already withdrawn and cannot be moved off the escape path.
func apply_skill_impact(_unit: Vector2, _stagger_seconds: float, _stagger_cooldown: float, _knockback_speed: float, _knockback_seconds: float) -> void:
	pass
