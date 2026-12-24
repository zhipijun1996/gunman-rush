func m7_p10_ride() -> bool:
	if not await stand(2000) or not await walk(974): return false
	cue("grille")
	await ticks(16)
	if not await walk(819): return false
	var actor := host.active.player
	for i in 620:
		await physics_frame
		if actor.position.x < 300 and actor.position.y < 2190 and actor.is_on_floor():
			cue("west")
			return true
	return false

func m7_p10() -> bool:
	if not await m7_p10_ride(): return false
	if not await walk(608) or not await stand(2130): return false
	await use_chest()
	if host.active.acquisition.active: await host.active.acquisition.finished
	if not host.active.state.value.receipts.has("wr_P12_primary"): return false
	cue("CAP01")
	await ticks(32)
	if not await walk(822): return false
	for i in 350:
		await physics_frame
		var p := host.active.player.position
		if p.y > 2620 or (p.y >= 2472 and p.x < 613): break
	if not await walk(566): return false
	await descend()
	if not await stand(2792): return false
	cue("sill")
	return await walk(841) and await cross("P06","d014") and await stand(82)

func m7_p10_back() -> bool:
	if not await m7_p10_ride(): return false
	if not await stand(1870): return false
	cue("crest")
	if not await walk(681): return false
	touch.jump(true)
	await ticks(15)
	touch.fire(Vector2.DOWN)
	await ticks(61)
	touch.jump(false)
	cue("hook")
	if not await stand(1870): return false
	if not await jump(981,2000,Vector2.LEFT,9): return false
	cue("east")
	return await side("P11","d012",1)
