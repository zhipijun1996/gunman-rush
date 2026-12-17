func m7_p12() -> bool:
	if not await p12_south_to_shore() or not await p12_shore_to_bridge(): return false
	if not await p12_bridge_to_door() or not await p12_enter_tower(): return false
	if host.active.state.has("heart_inspected"): return false
	if not await walk(640) or not await use_site("heart_inspected") or not host.active.state.has("heart_inspected"): return false
	cue("inspection")
	if not await p12_leave_tower() or not await p12_door_to_shore(): return false
	if not await walk(561) or not await stand(1872): return false
	await use_chest()
	await ticks(108)
	if not await walk(474) or not await stand(1872): return false
	await use_chest()
	await ticks(108)
	if not await stand(1550) or not await walk(380): return false
	return await side("P11","d013",-1)

func m7_p12_back() -> bool:
	if not await walk(392) or not await jump(587,1872): return false
	if not await walk(790) or not await p12_return_south(): return false
	return await use_vertical_door("P08","d016")
