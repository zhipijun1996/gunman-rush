func m7_p08() -> bool:
	if not await stand(850) or not await walk(500) or not await walk(1480): return false
	if not await use_site("town_arrival") or not host.active.state.has("town_arrival"): return false
	cue("Mira")
	if not await walk(1005) or not await jump(1005,782) or not await use_observation_lift(): return false
	return await use_vertical_door("P12","d016")
