extends "res://tests/plains_p07.gd"
## Lose the second wave against the station shutter. On retry use the other
## firing lane, decline the win and try to leave with the stick still held.

func play() -> void:
	if not await approach() or not await begin_fight() or not await take_wave_one(): return
	var session := host.active
	var rest: Dictionary = session.state.value.rest.duplicate(true)
	var cycle: int = session.state.value.cycle
	if not await drive([[68,1]]): return
	if not check(pressed_east and sealed() and fight.next_wave == 2, "east shutter blocks retreat during the second formation"): return
	t.move(0)
	for frame in 2400:
		await physics_frame
		if not session.lifetime.active: break
		if not sealed() and not session.controller.actor_resources.health.terminal:
			check(false,"no release while an enemy still lives")
			return
	if not check(session.controller.actor_resources.health.terminal and fight.arena.failed and raised(), "contact death abandons and releases the arena"): return
	for frame in 700:
		await physics_frame
		if host.active != session and not host.crossing and host.active.controller.active: break
	if not check(host.active != session and not host.crossing and host.active.room.room_id == rest.room and host.active.player.position.distance_to(FixedWorldProvider.point(rest.point)) < 3 and host.active.state.value.cycle == cycle+1,"respawn at the actual saved rest point"): return
	if not check(not host.active.state.has(WON) and not host.active.state.value.receipts.has(WON) and host.active.services.ledger().gold == 0, "no reward or receipt on death"): return
	if not await start_at_p06(): return
	if not check(await walk(140) and await cross("P06",-1,"d006") and await land(852), "leave before committing on a new visit"): return
	if not await enter_vestibule(): return
	var items: Dictionary = host.active.room.element_runtime.nodes
	if not check(items.middle.sink == 0 and items.west_lift.sink == 0 and items.east_lift.sink == items.east_lift.max_sink and fight.next_wave == 0, "reset all decks and both formations"): return
	if not await begin_fight(): return
	if not await drive([[40,-1]]): return
	if not check(pressed_west and sealed(), "push the west shutter with a real body"): return
	t.jump(true)
	for frame in 76:
		if frame == 21: t.fire(Vector2.DOWN)
		await physics_frame
		observe()
		if host.active.player.position.x < west.bounds.end.x:
			check(false,"west shutter blocks recoil escape")
			return
	t.move(0)
	t.jump(false)
	if not check(sealed() and fight.next_wave == 1 and host.active.room.enemies.size() == 2, "recoil cannot clear west gate and retry starts with wave one"): return
	if not await clear_from_west(): return
	await reject_and_return()

func clear_from_west() -> bool:
	var s := host.active
	for frame in 1800:
		if fight.next_wave == 1 and fight.arena.remaining > 0:
			if frame % 20 == 0: t.interact()
			t.move(-1)
		else:
			t.move(0)
			if frame % 15 == 0: shoot_nearest()
		await physics_frame
		if not s.lifetime.active: return check(false, "survive the west lane")
		observe()
		if fight.arena.cleared: break
	return check(fight.arena.cleared and raised() and gap_leaks == 0 and wave_gap > 0 and not s.state.has(WON) and s.services.ledger().gold == 0, "both waves fall to aimed fire from the west without early payment")

func shoot_nearest() -> void:
	var s := host.active
	var origin := s.player.position
	var target := Vector2.INF
	for enemy: EnemyActor in s.room.enemies.values():
		if enemy.health.terminal: continue
		if origin.distance_squared_to(enemy.motor.position) < origin.distance_squared_to(target):
			target = enemy.motor.position
	if target.is_finite(): t.fire(origin.direction_to(target))

func climb_to(target: float) -> bool:
	var p := host.active.player
	var held := 0
	for frame in 600:
		if p.position.x >= target - 2: break
		if p.is_on_wall() and p.is_on_floor() and held == 0:
			t.jump(true)
			held = 28
		t.move(1)
		await physics_frame
		if held > 0:
			held -= 1
			if held == 0: t.jump(false)
	t.jump(false)
	t.move(0)
	return p.position.x >= target - 2

func reject_and_return() -> void:
	var s := host.active
	var slate := s.get_node("Slate7")
	if not check(await climb_to(1878) and await land(622) and fight.hint.visible, "decline the victory prompt"): return
	t.fire(Vector2.UP)
	await ticks(30)
	if not check(not s.state.has(WON) and s.services.ledger().gold == 0, "shooting the bell does not pay or unlock the lift"): return
	if not check(await climb_to(2140) and await land(518), "reach the station bank without confirmation"): return
	for mode in ["release", "during", "after"]:
		var attempts := host.passage_attempts
		for i in 200:
			t.move(1)
			await physics_frame
			if host.crossing: break
		if not check(host.crossing and host.passage_attempts == attempts + 1, "actual east crossing attempt " + mode): return
		if mode != "after": t.move(-1)
		if mode == "release": t.move(0)
		for i in 90:
			await physics_frame
			if not host.crossing: break
		if not check(host.active == s and host.last_error == "passage_requirements_unmet" and not host.crossing and slate.rejected_at >= 0 and host.notice.text.is_empty() and not s.state.has(WON), "the blocked seam rolls back with a silent lock signal"): return
		if mode == "after":
			t.move(1)
			if not check(s.controller.router.axis == 0, "holding forward cannot repeat the failed crossing"): return
			t.move(-1)
		await ticks(4)
		if mode == "release":
			if not check(s.controller.router.axis == 0 and s.touch_controls.movement_finger() < 0, "lifting the finger cancels a pending reversal"): return
		elif not check(s.controller.router.axis < 0 and s.touch_controls.movement_finger() == t.MOVE, "same finger reverses " + mode + " rollback"): return
		if mode != "after":
			t.move(0)
			await ticks(4)
	if not check(await walk(1878) and await land(622) and fight.hint.visible, "regain the low deck after denial"): return
	t.interact()
	await ticks(115)
	if not check(s.state.has(WON) and s.state.value.receipts.has(WON) and s.services.ledger().gold == 35, "retry yields exactly one purse and a receipt"): return
	check(await cross("P08",1,"d007") and await land(868), "the previously blocked seam now admits the player")

func result_label() -> String:
	return "PLAINS P07 RETRY"
