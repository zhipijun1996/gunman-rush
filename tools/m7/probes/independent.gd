
func m7_path() -> bool:
	if not await from_inn_to_tower(): return false
	var expected := ["P12/d016","Z01/d246","P12/d246"]
	if m7_route == "back":
		if not await leave_south(): return false
		expected.append("P08/d016")
	else:
		if not await west_loop(): return false
		expected.append_array(["P11/d013","P10/d012","P06/d014","P07/d006","P08/d007"])
	if not await walk(316) or not await stand(850): return false
	cue("west station")
	return host.active.content_sites.near("tp_P08") and m7_passages == expected and not host.crossing

func from_inn_to_tower() -> bool:
	if not await stand(850) or not await walk(727): return false
	if not await use_site("town_arrival"): return false
	if not await walk(948): return false
	touch.interact()
	await ticks(120)
	if not await stand(54) or not await walk(995): return false
	if not await use_vertical_door("P12","d016") or not await stand(2226): return false
	if not await walk(1100): return false
	for target in [Vector2(965,2056),Vector2(1100,1870),Vector2(984,1706),Vector2(1120,1550)]:
		if not await jump(target.x,target.y,Vector2.DOWN,15): return false
	cue("well top")
	if not await walk(1900) or not await stand(1722) or not await p12_enter_tower(): return false
	if not await walk(652) or not await use_site("heart_inspected"): return false
	cue("observed")
	if not host.active.state.has("heart_inspected") or not await p12_leave_tower(): return false
	if not await walk(1795) or not await jump(1645,1550,Vector2.DOWN,15): return false
	if not await walk(972) or not await stand(1550): return false
	var den: Dictionary = host.active.room.get_node("P12").memory
	cue("crossroads " + str(den))
	return den.east and not den.west

func leave_south() -> bool:
	for target in [Vector2(1057,1706),Vector2(1048,1870),Vector2(1115,2056)]:
		await descend()
		if not await stand(target.y) or not await walk(target.x): return false
	if not await stand(2226): return false
	cue("bottom")
	if not await use_vertical_door("P08","d016") or not await stand(54): return false
	if not await walk(925): return false
	touch.interact()
	await ticks(124)
	if not await stand(850): return false
	cue("back on street")
	return true

func west_loop() -> bool:
	if not await walk(90) or not await stand(1550): return false
	if not await side("P11","d013",-1) or not await stand(750): return false
	if not await walk(2920): return false
	for i in 180:
		var ready := false
		for d: WorldCarrierSurface in host.active.room.get_node("P11").decks:
			if d.position.x > 2700 and absf(d.position.y-820)<4:
				ready = true
				break
		if ready: break
		await physics_frame
	touch.jump(true)
	if not await walk(2764): return false
	touch.jump(false)
	var first := -1
	var went_east := false
	for i in 1200:
		var player := host.active.player
		if player.position.x < 2010 and player.position.y > 618 and player.is_on_floor():
			if first < 0:
				cue("stay aboard")
				first = i
			elif went_east:
				cue("second chance after %d ticks" % (i-first))
				return await catch_west()
		if first >= 0 and (not player.is_on_floor() or not touch.contacts.is_empty()): return false
		if first >= 0 and not went_east and player.position.x > 2700:
			went_east = true
			cue("east again")
		await physics_frame
	return false

func catch_west() -> bool:
	touch.move(-1)
	await ticks(12)
	touch.jump(true)
	await ticks(12)
	touch.fire(Vector2.RIGHT)
	await ticks(7)
	touch.jump(false)
	if not await walk(1580): return false
	for i in 100:
		if host.active.player.is_on_floor() and host.active.player.position.y <= 555: break
		await physics_frame
	cue("west deck")
	if not await walk(1015) or not await stand(530): return false
	if not await jump(712,500,Vector2.RIGHT,13): return false
	if not await walk(72) or not await side("P10","d012",-1): return false
	return await take_upgrade()

func take_upgrade() -> bool:
	if not await stand(2000) or not await walk(835): return false
	for i in 640:
		var player := host.active.player
		if player.position.x < 300 and player.position.y < 2160 and player.is_on_floor(): break
		await physics_frame
	cue("west landing")
	if not await walk(599) or not await stand(2130): return false
	await use_chest()
	if host.active.acquisition.active: await host.active.acquisition.finished
	if not host.active.state.value.receipts.has("wr_P12_primary"): return false
	cue("upgrade")
	await ticks(40)
	if not await walk(824): return false
	for i in 360:
		var p := host.active.player.position
		if p.y > 2620 or (p.y >= 2480 and p.x < 600): break
		await physics_frame
	if not await walk(570): return false
	await descend()
	if not await stand(2792) or not await walk(845): return false
	if not await cross("P06","d014") or not await stand(82): return false
	return await home()

func home() -> bool:
	if not await walk(1400): return false
	await descend()
	if not await stand(1152): return false
	if not await walk(1520) or not await jump(1670,986,Vector2.DOWN,14): return false
	if not await walk(2090) or not await jump(2346,1232): return false
	if not await jump(2585,1032,Vector2(-1,.9),15): return false
	if not await jump(2805,834,Vector2(-1,.9),15): return false
	if not await side("P07","d006",1) or not await stand(484): return false
	if not host.active.room.enemies.is_empty(): return false
	if not await walk(184) or not await jump(515,604): return false
	if not await walk(990) or not await jump(1338,604,Vector2.LEFT,12): return false
	if not await walk(1545) or not await jump(1727,548): return false
	if not await jump(2060,500,Vector2.LEFT,13) or not await walk(2160): return false
	return await side("P08","d007",1)
