extends "res://tests/plains_p06.gd"
## Isolate the nest on a two-bell test slot. The main P06 route earns both
## bells and the starting 47 gold by touch. Here we vary the save boundary.

func test_label() -> String:
	return "PLAINS P06 COINS"

func same_fan(expected: Dictionary) -> bool:
	var actual := loose_gift()
	if actual.size() != expected.size(): return false
	for id: String in expected:
		if not actual.has(id) or actual[id].amount != 1 or actual[id].room != "P06": return false
		var a := PlainsLootMotion.restore(actual[id],0)
		var b := PlainsLootMotion.restore(expected[id],0)
		if not a.position.is_equal_approx(b.position) or a.loot_settled != b.loot_settled: return false
	return true

func route() -> void:
	if not verify(await preload("plains_start_input.gd").take_ground_gun(host),"take the P01 weapon"): return
	if not await enter_from_south(): return
	before_rescue = host.active.state.candidate()
	before_rescue.services.gold = 47
	before_rescue.story_hosts["P06/bell_L"] = "done"
	before_rescue.story_hosts["P06/bell_R"] = "done"
	if not await partial(): return
	if not await untouched(): return
	if not await interrupted(): return
	if not await old_purse(): return
	before_rescue.services.owned["B01"] = 1
	before_rescue.services.equipped = ["B01"]
	if not await reopen_fixture(false) or not await reach_nest() or not await wait_for_fan(): return
	await ticks(14)
	if not verify(issued(),"the magnet respects the shared pickup delay"): return
	await ticks(12)
	verify(paid() and loose_gift().is_empty(),"B01 pulls all five coins through ordinary pickup")

func partial() -> bool:
	if not await reopen_fixture(false) or not await reach_nest() or not await wait_for_fan(): return false
	var state := host.active.state
	var ids := loose_gift().keys()
	var revision := state.revision
	for unit: Dictionary in loose_gift().values():
		if not verify(FixedWorldProvider.point(unit.position)==assembly.ferry.beak(),"emit at the raised beak"): return false
	state.storage.blocked = true
	await ticks(110)
	state.storage.blocked = false
	if not verify(state.error=="write_blocked" and issued() and state.revision==revision,"blocked contact leaves the coins intact"): return false
	await ticks(40)
	var remaining := loose_gift()
	if not verify(remaining.size()>0 and remaining.size()<5 and state.value.services.gold==52-remaining.size(),"standing still takes just the nearby coins"): return false
	if not verify(await walk(934) and await stand(1390),"step off the nest onto the returned basket"): return false
	await drop()
	if not verify(await stand(1638) and await walk(845),"descend below the nest"): return false
	await drop()
	if not verify(await cross("P05","d005") and await stand(106),"leave through d005 without sweeping the far side"): return false
	remaining = loose_gift()
	if not verify(not remaining.is_empty(),"leave some drops behind"): return false
	await stop_host()
	await start_host()
	if not verify(host.active.room.room_id=="P05" and same_fan(remaining),"Continue preserves uncollected units on the other side"): return false
	touch.jump(true)
	if not verify(await cross("P06","d005") and await stand(1638),"return from P05"): return false
	if not verify(same_fan(remaining) and host.active.services.ledger().gold==52-remaining.size(),"re-entry conserves both drops and balance"): return false
	if not await reach_nest(true) or not verify(await sweep_gift() and gifts.is_empty(),"take the remaining coins without another fan"): return false
	for id: String in ids:
		if not verify(host.active.state.value.receipts.has("income:pickup:"+id),"one pickup receipt per issued ID"): return false
	return true

func untouched() -> bool:
	if not await reopen_fixture(true) or not await reach_nest(): return false
	var state := host.active.state
	state.storage.blocked = true
	await drop()
	await ticks(25)
	state.storage.blocked = false
	if not verify(state.error=="write_blocked" and gifts.is_empty() and loose_gift().is_empty(),"no scatter on failed legacy offer"): return false
	if not await wait_for_fan(): return false
	await ticks(135)
	var count := 0
	var nest: Rect2 = assembly.ferry.nest
	for unit: Dictionary in host.active.room.loot.pickups:
		if unit.source!=HOME: continue
		count += 1
		var radius := PlainsLootMotion.radius(unit)
		if not verify(unit.loot_settled and unit.loot_bounces>0 and not unit.loot_returning
			and is_equal_approx(unit.position.y+radius,nest.position.y)
			and unit.position.x>=nest.position.x+radius and unit.position.x<=nest.end.x-radius,
			"land and bounce on the nest after the player leaves"): return false
	if not verify(count==5 and issued() and gifts==[5],"all coins wait at the nest"): return false
	if not verify(host.active.checkpoint(),"save the settled fan"): return false
	var remaining := loose_gift()
	await stop_host()
	await start_host()
	if not verify(same_fan(remaining) and await stand(1638),"restore the five exact resting positions"): return false
	if not await reach_nest(true): return false
	return verify(await sweep_gift() and gifts.is_empty(),"collect a restored fan without replaying the release")

func interrupted() -> bool:
	if not await reopen_fixture(false) or not await reach_nest(): return false
	for i in 100:
		if assembly.ferry.offer_age >= 0.0: break
		await physics_frame
	if not verify(assembly.ferry.offer_age>=0.0 and unpaid(),"the birds meet before the upstroke"): return false
	if not await die(): return false
	if not verify(unpaid() and loose_gift().is_empty(),"death before release leaves no partial grant"): return false
	if not await enter_from_south() or not await reach_nest(): return false
	return await wait_for_fan()

func old_purse() -> bool:
	var state := host.active.state
	var old := host.active.services.earned_candidate(before_rescue.duplicate(true),HOME,5)
	old.story_hosts[HOME] = "done"
	if not verify(state.commit(old,state.revision),"seed the original direct-payment receipt without pickup IDs"): return false
	await stop_host()
	await start_host()
	if not verify(paid() and await stand(1638),"resume a paid legacy rescue"): return false
	if not await reach_nest(true): return false
	await ticks(120)
	return verify(gifts.is_empty() and paid() and loose_gift().is_empty(),"an old purse never generates a second payment")
