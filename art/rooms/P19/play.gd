extends "../plains_intro/v29/side_play.gd"

## P20 uses the same continuous path through the lower gallery.
func reach_lower_drain() -> bool:
	var show_channel := OS.get_cmdline_user_args()[0]=="P19"
	if not await walk_to(462) or not await land(170): return false
	if not await walk_to(607) or not await land(274): return false
	if not await walk_to(513) or not await land(361): return false
	var session := host.active
	var grub: EnemyActor = session.room.enemies.dry_bank_grub
	for attempt in 8:
		if grub.health.terminal: break
		touch.fire(session.player.position.direction_to(grub.motor.position))
		await wait_ticks(28)
	if not check(grub.health.terminal,"clear the gallery patrol"): return false
	if not await walk_to(677) or not await land(456): return false
	if not await walk_to(610) or not await land(530): return false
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
	if not await walk_to(499) or not await land(565): return false
	if not await walk_to(451) or not await land(592): return false
	if show_channel:
		await wait_ticks(14)
		still("decision")
		touch.move(-1)
		touch.jump(true)
		await wait_ticks(100)
		touch.jump(false)
		touch.move(0)
		if not await walk_to(397) or not await land(646): return false
		still("sump")
		await wait_ticks(115)
		if not await vault(396,577): return false
		if not await walk_to(451) or not await land(592): return false
	if not await vault(264,375,Vector2(.62,1),12): return false
	if show_channel:
		await wait_ticks(12)
		still("spillway")
	if not await walk_to(180) or not await land(479): return false
	if show_channel: still("tailrace")
	if not await walk_to(99) or not await land(540): return false
	if show_channel:
		await wait_ticks(12)
		still("drain_mouth")
	return true

func play_room() -> void:
	if not await reach_lower_drain(): return
	if not await walk_to(141) or not await crossing_into("P20","d331"): return
	await wait_ticks(18)
	still("lower_berth")
	touch.jump(true)
	if not await crossing_into("P19","d331") or not await land(632): return
	if not await walk_to(174) or not await vault(102,540) or not await vault(181,479): return
	if not await walk_to(174) or not await vault(257,375): return
	if not await walk_to(452) or not await land(592): return
	if not await vault(500,565) or not await vault(606,530): return
	if not await vault(681,456) or not await vault(609,361): return
	if not await walk_to(496) or not await vault(619,274) or not await vault(518,170): return
	if not await walk_to(449): return
	touch.jump(true)
	await wait_ticks(16)
	if not await walk_to(381) or not await land(60): return
	touch.jump(false)
	await wait_ticks(4)
	touch.jump(true)
	if not await crossing_into("P02","d330"): return
	await wait_ticks(20)
	mark("returned")
