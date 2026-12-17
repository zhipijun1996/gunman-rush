func m7_well_up() -> bool:
	if not await stand(2226) or not await walk(1106): return false
	if not await jump(977,2056,Vector2.DOWN,14): return false
	if not await jump(1115,1870,Vector2.DOWN,14): return false
	if not await jump(970,1706,Vector2.DOWN,14): return false
	return await jump(1115,1550,Vector2.DOWN,14)

func m7_p12() -> bool:
	if not await m7_well_up(): return false
	cue("well")
	await ticks(24)
	if not await walk(1910) or not await stand(1722): return false
	if not await p12_enter_tower() or host.active.state.has("heart_inspected"): return false
	if not await walk(640) or not await use_site("heart_inspected") or not host.active.state.has("heart_inspected"): return false
	cue("inspection")
	if not await p12_leave_tower() or not await walk(1784): return false
	if not await jump(1660,1550,Vector2.DOWN,14): return false
	await ticks(70)
	cue("east")
	if not await walk(1280): return false
	touch.fire(Vector2.RIGHT)
	await ticks(14)
	if not await walk(1050) or not await stand(1550): return false
	cue("well again")
	await ticks(18)
	if not await walk(454) or not await stand(1550): return false
	await ticks(38)
	cue("west")
	if not await walk(289): return false
	await descend()
	if not await stand(1714): return false
	if not await walk(584) or not await stand(1870): return false
	if not await jump(321,1714,Vector2(.64,1),17): return false
	if not await jump(238,1550,Vector2.DOWN,14): return false
	return await side("P11","d013",-1)

func m7_p12_back() -> bool:
	if not await walk(960) or not await stand(1550): return false
	await descend()
	if not await stand(1706) or not await walk(1055): return false
	await descend()
	if not await stand(1870) or not await walk(1050): return false
	await descend()
	if not await stand(2056) or not await walk(1120) or not await stand(2226): return false
	return await use_vertical_door("P08","d016")
