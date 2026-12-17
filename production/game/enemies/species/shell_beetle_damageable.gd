extends Damageable
## Only spatial player impacts can find the exposed body. No area status,
## auto-target, grapple or contact reward from this traversal creature.
func can_receive_effects() -> bool:
	return false

func receive_damage(context: Dictionary) -> bool:
	var actor := get_parent().get_node("Actor") as EnemyActor
	var behavior := actor.attack_behavior
	if not active or behavior == null or not behavior._active(): return false
	var event_id := str(context.get("event_id",""))
	var amount := float(context.get("amount",0))
	var point: Variant = context.get("hit_point")
	if event_id.is_empty() or _events.has(event_id) or not is_finite(amount) or amount <= 0: return false
	if context.get("target_actor_id") != actor_id or context.get("target_epoch") != damage_epoch: return false
	if context.get("source_faction") != &"player" or context.get("source_actor_id") == actor_id: return false
	if not point is Vector2 or not point.is_finite(): return false
	if behavior.guarded(point):
		_events[event_id] = true
		behavior.block(point)
		return false
	if amount >= health and not behavior.accept_death(): return false
	return super.receive_damage(context)
