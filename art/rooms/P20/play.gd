extends "../P19/play.gd"
## Real touch inputs continue the same fresh P02 → P19 trip into the tool hollow.

func play_room() -> void:
	if not await reach_lower_drain(): return
	mark("approach")
	if not await walk_to(141) or not await crossing_into("P20","d331"): return
	if not await land(60): return
	still("arrival")
	# The landing faces the light on the east wall. Below it the watercourse
	# turns back toward the wheel and the glint under the broken nozzle.
	if not await walk_to(506) or not await land(162): return
	still("decision")
	if not await walk_to(394) or not await land(269): return
	if not await walk_to(278) or not await land(387): return
	still("relic")
	if not await take_major_reward("gear","TG03"): return
	if not check(host.active.state.value.gear_ids.carried.count("TG03")==1,"collect TG03 from the silt bed"): return
	await wait_ticks(18)
	if not await walk_to(325) or not await vault(396,269): return
	if not await walk_to(415) or not await vault(502,162): return
	if not await walk_to(532) or not await vault(449,60): return
	if not await walk_to(390): return
	touch.jump(true)
	if not await crossing_into("P19","d331"): return
	if not await land(float(host.active_doc.exits.d331.spawn[1])): return
	await wait_ticks(10)
	still("return")
	mark("returned")
