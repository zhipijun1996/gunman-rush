class_name ChimeTargetBehavior
extends EnemyAttackBehavior
## Re-forming practice creature. Same real hit/health pipeline, no combat attack.
var reform_age := 0.0

func configure(owner_actor: EnemyActor, target: PlayerController, damage_policy: FrameDamagePolicy, scope: DemoLifetime, id: StringName, safe_points: Array[Vector2]) -> void:
	super(owner_actor, target, damage_policy, scope, id, safe_points)
	actor.damageable.damaged.connect(_on_practice_hit)

func _on_practice_hit(context: Dictionary) -> void:
	if not context.get("skill_attack", false) or context.get("source_faction") != &"player": return
	var room := actor.motor.get_parent() as FixedWorldRoom
	if room == null: return
	var hoist := room.element_runtime.nodes.get("tuning_hoist") as WorldMovingPlatform
	if hoist != null and hoist.element_can_receive("set_active", true):
		hoist.element_restore(hoist.element_propose("set_active", true))

func advance(delta: float) -> bool:
	if not _active(): return true
	state_time += delta
	var phase := state_time * 1.3
	var desired := home + Vector2(sin(phase)*actor.definition.patrol_half_width,sin(phase*.73)*4)
	actor.motor.move_attack(desired-actor.motor.global_position,false,delta)
	return true
func _physics_process(delta: float) -> void:
	if not is_instance_valid(actor) or not actor.health.terminal: return
	reform_age += delta
	if reform_age >= actor.definition.recovery_duration:
		reform_age = 0.0
		actor.reset(&"practice_reform")
		state_time = 0.0
