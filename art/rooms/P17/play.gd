extends "../plains_intro/v29/side_play.gd"

func play_room() -> void:
	var session := host.active
	var gold: int = session.services.ledger().gold
	var hp := session.controller.actor_resources.health.current
	if not await walk_to(810) or not await land(257): return
	await wait_ticks(35)
	still("decision")
	await wait_ticks(18)
	# From the exposed abutment the broken midstream pier leads straight to
	# the traveller. The small cash box below can wait until the way back.
	if not await walk_to(825) or not await vault(998,298): return
	if not await vault(1162,264) or not await walk_to(1200): return
	await wait_ticks(20)
	still("traveller")
	await wait_ticks(8)
	if not check(not session.services.ledger().owned.has("G02") and gold==session.services.ledger().gold,"the high line reaches the shelter without taking either item"): return
	if not await take_major_reward("equipment","G02"): return
	if not check(session.services.ledger().owned.get("G02",0)==1,"take the traveller's equipment from its solid stone shelf"): return
	await wait_ticks(25)
	if not await walk_to(1153) or not await vault(1006,298): return
	if not await walk_to(923) or not await land(373): return
	await wait_ticks(15)
	still("small_box")
	await wait_ticks(5)
	if not await open_cash_box("scatter22_P17",7): return
	if not check(session.services.ledger().gold==gold+7,"collect the seven coins separately from the small box"): return
	await wait_ticks(15)
	if not await walk_to(855) or not await vault(805,257): return
	if not await walk_to(743) or not await vault(693,195): return
	if not await walk_to(654) or not await vault(592,128): return
	if not await walk_to(559) or not await vault(497,60): return
	await wait_ticks(8)
	touch.jump(true)
	if not await crossing_into("P04","d010") or not await land(1247): return
	if not check(host.active.controller.actor_resources.health.current==hp and host.active.state.has("discover_p04_old_road_niche"),"return to the discovered roadside opening without taking damage"): return
	await wait_ticks(15)
	mark("returned")
