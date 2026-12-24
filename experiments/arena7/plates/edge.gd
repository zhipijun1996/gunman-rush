extends RefCounted
## Collision probe only. Stage the entry and post-combat positions. Submit
## fixture hits via the ordinary queue, then interact and hold right at once.
var submitted := {}
var arrived := -1

func next(t: int, s: OrdinaryRoomSession) -> Dictionary:
	if s.room.room_id != "P07" or t >= 600: return {}
	if t == 0: s.player.reset_at(Vector2(890,604))
	if not s.encounters[0].arena.cleared:
		for id: String in s.room.enemies:
			if submitted.has(id): continue
			var actor: EnemyActor = s.room.enemies[id]
			var hit := DamageRequest.new()
			hit.token = s.lifetime.token()
			hit.source_id = &"edge_fixture"
			hit.event_id = StringName(id)
			hit.target_id = StringName(id)
			hit.health_epoch = actor.health.epoch
			hit.actor_epoch = s.lifetime.actor_epoch
			hit.amount = actor.health.current
			if s.policy.submit(hit): submitted[id] = true
		return {"n":1}
	if arrived < 0:
		arrived = t
		s.player.reset_at(Vector2(1878,604))
		return {"n":8}
	if t-arrived == 8: return {"n":1,"use":true}
	if s.player.position.x >= 2150: return {}
	if t-arrived < 240: return {"n":1,"x":1}
	return {}
