extends "../plains_intro/v29/side_play.gd"

## Start on the upper intake sill. Stop on the last standing board above d331.
func reach_lower_drain() -> bool:
	if not await walk_to(462) or not await land(170): return false
	if not await walk_to(607) or not await land(274): return false
	if not await walk_to(513) or not await land(361): return false
	var s:=host.active
	var grub: EnemyActor=s.room.enemies.dry_bank_grub
	for i in 8:
		if grub.health.terminal: break
		touch.fire(s.player.position.direction_to(grub.motor.position))
		await wait_ticks(28)
	if not check(grub.health.terminal,"the player clears the dry eastern bank on the dry mud"):return false
	if not await walk_to(405) or not await land(379): return false
	if OS.get_cmdline_user_args()[0]=="P19":
		await wait_ticks(18)
		still("decision")
		# An ordinary jump spills into the silt basin; the reset is playable.
		touch.move(-1)
		touch.jump(true)
		await wait_ticks(23)
		if not await walk_to(268): return false
		touch.jump(false)
		await wait_ticks(150)
		if not await land(602): return false
		still("sump")
		await wait_ticks(115)
		if not await vault(299,530) or not await vault(355,458) or not await vault(419,379): return false
		if not await walk_to(405): return false
	if not await vault(147,318,Vector2(.95,.55),11): return false
	if OS.get_cmdline_user_args()[0]=="P19":
		await wait_ticks(14)
		still("spillway")
	if not await walk_to(39) or not await land(423) or not await walk_to(104) or not await land(484): return false
	if OS.get_cmdline_user_args()[0]=="P19":
		await wait_ticks(16)
		still("tailrace")
	if not await walk_to(73) or not await land(540) or not await walk_to(101): return false
	if OS.get_cmdline_user_args()[0]=="P19":
		await wait_ticks(12)
		still("drain_mouth")
	return await land(540)

func play_room() -> void:
	if not await reach_lower_drain(): return
	if not await walk_to(141) or not await crossing_into("P20","d331"): return
	await wait_ticks(18)
	still("lower_berth")
	touch.jump(true)
	if not await crossing_into("P19","d331") or not await land(632): return
	await wait_ticks(12)
	if not await walk_to(174) or not await vault(103,540): return
	if not await walk_to(68): return
	touch.jump(true)
	await wait_ticks(11)
	if not await walk_to(110): return
	touch.jump(false)
	if not await land(484) or not await walk_to(106) or not await vault(40,423): return
	if not await walk_to(23) or not await vault(120,318): return
	if not await walk_to(166) or not await vault(428,379,Vector2(-.95,.55),11): return
	if not await walk_to(498) or not await vault(619,274) or not await vault(518,170): return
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
