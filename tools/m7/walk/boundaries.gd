# Selective setup for explicit boundary probes only. W is granted before the
# probe, never in the continuous main/back takes.
func m7_setup_probe() -> bool:
	var entries := {
		"P12":["P12","d016"],"P11":["P11","d013"],"P10":["P10","d012"],
		"P06":["P06","d014"],"P07":["P07","d006"],
		"P12_back":["P12","d013"],"P11_back":["P11","d012"],"P10_back":["P10","d012"],
		"locked":["P12","d013"],"no_wall":["P06","d014"],
		"climb":["P06","d006"],"P10_east":["P10","d014"],"reverse":["P06","d006"]
	}
	var entry: Array = entries.get(m7_route,[])
	if entry.is_empty(): return true
	print("M7 SEGMENT isolated door setup ",entry)
	if m7_route in ["climb","P10_east","reverse","locked"] and not gain("W"): return false
	if m7_route in ["P12_back","reverse"] and not gain("town_arrival"): return false
	host.enter_room(entry[0],entry[1])
	await ticks(10)
	return host.active.room.room_id == entry[0] and host.active.state.value.entry == entry[1] and host.last_error.is_empty()

func m7_locked() -> bool:
	if await call("m7_p12_back"): return false
	cue("blocked? " + host.last_error)
	return m7_passages == ["P12/d016/blocked"] and host.last_error == "passage_requirements_unmet" and not host.active.state.has("town_arrival") and await stand(2226)

func m7_launch() -> bool:
	if not await walk(1420) or not await stand(1152): return false
	touch.move(-1)
	touch.jump(true)
	await ticks(13)
	touch.jump(false)
	touch.move(1)
	touch.fire(Vector2.DOWN)
	await ticks(12)
	return true

func m7_climb() -> bool:
	if not await stand(834) or not await walk(2740): return false
	touch.move(-1)
	touch.jump(true)
	await ticks(15)
	touch.jump(false)
	touch.fire(Vector2(1,1))
	await ticks(36)
	if not await m7_launch(): return false
	var kicks := 0
	var t := host.active.controller.traversal
	for frame in 240:
		await physics_frame
		if host.active.player.position.y < 95: break
		if t.state == &"wall_attach" and t.wall_ready:
			touch.jump(true)
			kicks += 1
		else:
			touch.jump(false)
	touch.move(0)
	touch.jump(false)
	cue("wall kicks " + str(kicks))
	if kicks < 2 or not await stand(82) or not await walk(1210): return false
	touch.jump(true)
	return await cross("P10","d014") and await stand(2927)

func m7_no_wall() -> bool:
	if not await stand(82) or not await walk(1358): return false
	await use_chest()
	if host.active.room.physical_action("scatter22_P06").opened(): return false
	await descend()
	if not await walk(1394) or not await stand(1152): return false
	if not await m7_launch(): return false
	for frame in 80:
		await physics_frame
		if host.active.controller.traversal.state == &"wall_attach": return false
		if host.active.player.is_on_floor(): break
	touch.move(0)
	cue("recoil without W")
	return await stand(1152) and await m7_east_road()
