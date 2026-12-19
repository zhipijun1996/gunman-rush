func m7_p08() -> bool:
	if not await stand(850) or not await walk(520) or not await walk(986): return false
	touch.interact()
	await ticks(44)
	if host.active.state.has("town_arrival") or not await stand(850): return false
	cue("locked")
	if not await walk(733) or not await use_site("town_arrival"): return false
	if not host.active.state.has("town_arrival"): return false
	cue("Mira")
	if not await walk(990): return false
	touch.interact()
	await ticks(124)
	if not await stand(54) or not await walk(1000): return false
	return await use_vertical_door("P12","d016")

# Also usable after a physical d016 crossing from a redesigned P12.
func m7_p08_back() -> bool:
	if not await stand(54) or not await walk(984): return false
	touch.interact()
	await ticks(64)
	touch.jump(true)
	await ticks(8)
	touch.jump(false)
	touch.fire(Vector2.LEFT)
	await ticks(59)
	if not await stand(850): return false
	cue("street")
	await ticks(54)
	if not await walk(733) or not host.active.content_sites.near("town_arrival"): return false
	if not await walk(1074): return false
	touch.interact()
	await ticks(125)
	if not await stand(1659): return false
	cue("yard dock")
	if not await walk(1000): return false
	await descend()
	if not await cross("P21","d400"): return false
	cue("yard")
	if not await use_vertical_door("P08","d400") or not await stand(1659): return false
	touch.interact()
	await ticks(125)
	return await stand(850) and await walk(300)

# Isolated P08 lab, using the original P12 for the on-foot inspection round trip.
func m7_p08_loop() -> bool:
	if not await m7_p08(): return false
	if not await p12_south_to_shore() or not await p12_shore_to_bridge(): return false
	if not await p12_bridge_to_door() or not await p12_enter_tower(): return false
	if not await walk(640) or not await use_site("heart_inspected"): return false
	if not await p12_leave_tower() or not await p12_door_to_shore(): return false
	if not await p12_return_south() or not await use_vertical_door("P08","d016"): return false
	return await m7_p08_back()
