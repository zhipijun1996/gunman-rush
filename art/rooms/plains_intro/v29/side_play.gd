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
	var staging: String = {"P16":"d001","P19":"d330","P20":"d330","P17":"d004"}[room_id]
	host.enter_room(parent,staging)
	await wait_ticks(20)
	if not check(host.active.room.room_id==parent and host.last_error.is_empty(),"stage the armed character in "+parent): return false
	if room_id=="P16":
		if not await walk_to(677) or not await land(871) or not await walk_to(477): return false
		if not check(host.active.state.has("discover_p02_low_slope"),"discover the grassy side shaft from P02"): return false
		await wait_ticks(10)
		mark("approach")
		if not await walk_to(400) or not await crossing_into("P16","d009"): return false
	elif room_id in ["P19","P20"]:
		var opening := FixedWorldProvider.point(host.active_doc.exits.d330.point)
		if not await land(float(host.active_doc.exits.d330.spawn[1])): return false
		if room_id=="P19": mark("approach")
		if not await walk_to(opening.x) or not await crossing_into("P19","d330"): return false
	else:
		if not await walk_to(480) or not await walk_to(1140) or not await land(774): return false
		if not await walk_to(1070) or not await land(858) or not await walk_to(990) or not await land(940): return false
		if not await walk_to(907) or not await land(1030) or not await walk_to(920): return false
		if not check(host.active.state.has("discover_p04_old_road_niche"),"step into the reeds in P04"): return false
		if not await walk_to(980) or not await land(1124): return false
		mark("approach")
		if not await walk_to(898) or not await land(1176) or not await walk_to(928) or not await land(1247): return false
		if not await walk_to(1000) or not await crossing_into("P17","d010"): return false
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
