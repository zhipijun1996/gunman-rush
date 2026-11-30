extends "play.gd"
## The same new-game character enters each filmed room through its published door.
## Room scripts own only their route and reward observations.

func play_room() -> void:
	check(false,"missing side-room route")

func crossing_into(room_id: String, door: String, limit := 240) -> bool:
	for _step in limit:
		await physics_frame
		if host.active.room.room_id == room_id and not host.crossing:
			touch.move(0)
			touch.jump(false)
			return check(host.active.state.value.entry == door and host.last_error.is_empty(),"cross into "+room_id+" through "+door)
	return check(false,"arrive in "+room_id+" through "+door)

func dismiss_notice() -> void:
	var menu := host.active.content_sites.menu
	if menu.visible_panel():
		touch.tap(menu.dismiss.get_global_rect().get_center())
		await wait_ticks(6)
		check(not menu.visible_panel(),"close the reward notice")

func prepare_take(room_id: String) -> bool:
	var parent: String = {"P16":"P02","P19":"P02","P20":"P02","P17":"P04"}[room_id]
	var staging: String = {"P16":"d001","P19":"d001","P20":"d001","P17":"d004"}[room_id]
	host.enter_room(parent,staging)
	await wait_ticks(20)
	if not check(host.active.room.room_id==parent and host.last_error.is_empty(),"stage the armed character in "+parent): return false
	if room_id=="P16":
		if not await walk_to(388) or not await land(576): return false
		if not await walk_to(304) or not await land(576): return false
		if not check(host.active.state.has("discover_p02_low_slope"),"discover the grassy side shaft from P02"): return false
		await wait_ticks(10)
		mark("approach")
		if not await walk_to(240) or not await crossing_into("P16","d009"): return false
	elif room_id in ["P19","P20"]:
		if not await walk_to(351) or not await land(413.8593): return false
		if not await vault(680,413.8593,Vector2(-1,.55),11): return false
		for tread in [Vector2(805,478),Vector2(835,530),Vector2(865,582),Vector2(896,646)]:
			if not await walk_to(tread.x) or not await land(tread.y): return false
		await wait_ticks(10)
		if room_id=="P19": mark("approach")
		if not await walk_to(960) or not await crossing_into("P19","d330"): return false
	else:
		if not await walk_to(396) or not await land(507): return false
		if not await walk_to(440) or not await vault(484,479,Vector2.ZERO,3): return false
		if not check(host.active.state.has("discover_p04_old_road_niche"),"step into the reeds in P04"): return false
		if not await walk_to(516) or not await land(585): return false
		await wait_ticks(10)
		mark("approach")
		if not await walk_to(544) or not await land(717): return false
		if not await walk_to(602) or not await crossing_into("P17","d010"): return false
	var door: String=host.active.state.value.entry
	if not await land(float(host.active_doc.exits[door].spawn[1])): return false
	await wait_ticks(12)
	if room_id!="P20": still("arrival")
	await wait_ticks(4)
	return true

func run() -> void:
	var id := OS.get_cmdline_user_args()[0]
	if not await start_title():
		quit(1)
		return
	if await collect_weapon() and await prepare_take(id):
		await play_room()
	await wait_ticks(24)
	check(await preload("res://tests/world_audio_cleanup.gd").drain(shell),"release the active room soundtrack")
	if not failed: print("SIDE_PLAY ",id," failures=0")
	shell.queue_free()
	await process_frame
	await process_frame
	quit(1 if failed else 0)
