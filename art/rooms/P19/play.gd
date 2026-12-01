extends "../plains_intro/v29/side_play.gd"

func descend_intake() -> bool:
	if not await walk_to(659) or not await land(148): return false
	if not await walk_to(559) or not await land(236): return false
	if not await walk_to(612) or not await land(324): return false
	if not await walk_to(501) or not await land(424): return false
	return await walk_to(444) and await land(520)

func rim_jump(x: float, y: float) -> bool:
	touch.move(0)
	touch.jump(true)
	await wait_ticks(12)
	var at := await walk_to(x)
	touch.jump(false)
	var landed := at and await land(y)
	if not landed: printerr("intake step to ",Vector2(x,y)," from ",host.active.player.position)
	return landed

func ascend_intake() -> bool:
	if not await walk_to(458) or not await rim_jump(512,424): return false
	if not await walk_to(505) or not await rim_jump(552,324): return false
	if not await walk_to(610) or not await rim_jump(573,236): return false
	if not await walk_to(579) or not await rim_jump(620,148): return false
	if not await walk_to(650) or not await rim_jump(600,60): return false
	return true

## P20 uses the same continuous path through the lower gallery.
func reach_lower_drain() -> bool:
	if not await descend_intake(): return false
	var show_channel := OS.get_cmdline_user_args()[0]=="P19"
	if not await walk_to(542) or not await land(630): return false
	if not await walk_to(687) or not await land(734): return false
	if not await walk_to(593) or not await land(821): return false
	var session := host.active
	var grub: EnemyActor = session.room.enemies.dry_bank_grub
	for attempt in 8:
		if grub.health.terminal: break
		touch.fire(session.player.position.direction_to(grub.motor.position))
		await wait_ticks(28)
	if not check(grub.health.terminal,"clear the gallery patrol"): return false
	if not await walk_to(757) or not await land(916): return false
	if not await walk_to(690) or not await land(990): return false
	if show_channel: still("east_channel")
	if show_channel:
		await wait_ticks(7)
		still("lower_enemy")
	var scout: EnemyActor = session.room.enemies.silt_channel_scout
	for attempt in 10:
		if scout.health.terminal: break
		touch.fire(session.player.position.direction_to(scout.motor.position))
		await wait_ticks(23)
	if not check(scout.health.terminal,"clear the lower channel scout"): return false
	if not await walk_to(579) or not await land(1025): return false
	if not await walk_to(531) or not await land(1052): return false
	if show_channel:
		await wait_ticks(14)
		still("decision")
		touch.move(-1)
		touch.jump(true)
		await wait_ticks(64)
		touch.jump(false)
		touch.move(0)
		if not await land(1052): return false
		still("retry_bank")
		if not await walk_to(528): return false
	if not await vault(344,835,Vector2(.62,1),12): return false
	if show_channel:
		await wait_ticks(12)
		still("spillway")
	if not await walk_to(260) or not await land(939): return false
	if show_channel: still("tailrace")
	if not await walk_to(179) or not await land(1000): return false
	if show_channel:
		await wait_ticks(12)
		still("drain_mouth")
	return true

func play_room() -> void:
	if not await reach_lower_drain(): return
	if not await walk_to(221) or not await crossing_into("P20","d331"): return
	await wait_ticks(18)
	still("lower_berth")
	touch.jump(true)
	if not await crossing_into("P19","d331") or not await land(1092): return
	if not await walk_to(254) or not await vault(182,1000) or not await vault(261,939): return
	if not await walk_to(254) or not await vault(337,835): return
	if not await walk_to(532) or not await land(1052): return
	if not await vault(580,1025) or not await vault(686,990): return
	if not await vault(761,916) or not await vault(689,821): return
	if not await walk_to(576) or not await vault(699,734) or not await vault(598,630): return
	if not await walk_to(529): return
	touch.jump(true)
	await wait_ticks(16)
	if not await walk_to(461) or not await land(520): return
	touch.jump(false)
	await wait_ticks(4)
	if not await ascend_intake(): return
	touch.jump(true)
	if not await crossing_into("P02","d330"): return
	await wait_ticks(20)
	mark("returned")
