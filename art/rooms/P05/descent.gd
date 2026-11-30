extends "play.gd"
## Return from town and follow the far side of the hill into the forest.

func prepare_take(_room_id: String) -> bool:
	host.enter_room("P06","d005")
	await wait_ticks(24)
	if not await land(958): return false
	if not await walk_to(540) or not await crossing_into("P05","d005"): return false
	return await land(106)

func play_room() -> void:
	var health := host.active.controller.actor_resources.health.current
	mark("descent_start")
	await wait_ticks(48)
	if not await walk_to(426) or not await land(217): return
	await wait_ticks(46)
	still("west_slope")
	if not await walk_to(362) or not await land(311): return
	await wait_ticks(14)
	if not await walk_to(270) or not await land(398): return
	if not await walk_to(197) or not await land(512): return
	still("west_apron")
	await wait_ticks(20)
	if not await walk_to(280) or not await land(626): return
	if not await cross_horizontally("F01","d222",-1) or not await land(746): return
	if not check(health == host.active.controller.actor_resources.health.current, "walk the western slope to the forest without damage"): return
	await wait_ticks(30)
	mark("descent_end")
	await wait_ticks(14)
