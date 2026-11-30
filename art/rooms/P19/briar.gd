extends "play.gd"
## Repeat the last drop after a real thorn hit, then come back through d331.

func play_room() -> void:
	if not await reach_lower_drain(): return
	var health := host.active.controller.actor_resources.health
	var hp := health.current
	await wait_ticks(16)
	mark("briar_start")
	touch.move(-1)
	for frame in 80:
		await physics_frame
		if health.current < hp: break
	touch.move(0)
	if not check(health.current == hp-1, "thorn contact costs exactly one point"):return
	still("thorn_hit")
	await wait_ticks(65)
	if not await land(484): return
	still("near_retry")
	if not await walk_to(73) or not await land(540) or not await walk_to(101): return
	if not await walk_to(141) or not await crossing_into("P20","d331") or not await land(60):return
	mark("lower_berth")
	await wait_ticks(15)
	touch.jump(true)
	if not await crossing_into("P19","d331") or not await land(632):return
	await wait_ticks(16)
	if not check(host.active.controller.actor_resources.health.current==hp-1,"the inside route avoids more damage"):return
	still("return_sill")
	mark("briar_end")
