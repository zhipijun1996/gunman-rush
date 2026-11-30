extends "res://tests/plains_p06.gd"
## Capture real viewport fingers on the production title, player, pans, loot and doors.
## Road and cargo are first visits. Roots and tower stage later saves with H or W.

var shell: WorldShell
var snapshots := {}
var bursts := {}
var folder := OS.get_environment("ROOM_REVIEW_STILLS")

func mark(label: String) -> void:
	print("V29_FRAME ", label, " ", Engine.get_process_frames(), " ", host.active.room.room_id, " ", player.position)
	if not folder.is_empty() and label not in ["start", "end"]:
		var path := folder.path_join("P06-" + label + ".png")
		RenderingServer.frame_post_draw.connect(func():
			if root.get_texture().get_image().save_png(path) != OK: failures += 1
		, CONNECT_ONE_SHOT)

func observe() -> void:
	if not is_instance_valid(host) or not is_instance_valid(host.active) or host.active.room.room_id != "P06": return
	var mode := OS.get_cmdline_user_args()[-1]
	if mode == "roots" and traversal.state == &"hook_hang" and not snapshots.has("root_hang"):
		snapshots["root_hang"] = true
		mark("root_hang")
	if mode not in ["cargo", "tower"]: return
	var cache_id := "coin20_P06" if mode == "cargo" else "scatter22_P06"
	if host.active.state.value.receipts.has("income:" + cache_id) and not snapshots.has(cache_id):
		bursts[cache_id] = int(bursts.get(cache_id, 0)) + 1
		if bursts[cache_id] == 16:
			snapshots[cache_id] = true
			mark("freight_coins" if mode == "cargo" else "wage_coins")

func open_title() -> bool:
	var scene: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	shell = scene.instantiate()
	root.add_child(shell)
	for i in 10: await process_frame
	var begin := shell.page_host.find_child("BeginAdventure", true, false) as Button
	if not begin: return false
	touch.viewport = root
	touch.finger(touch.USE, begin.get_global_rect().get_center(), true)
	await ticks(3)
	touch.lift(touch.USE)
	for i in 4: await process_frame
	host = shell.world
	if not host or not host.active: return false
	host.room_changed.connect(rebind)
	rebind("P01")
	for i in 180:
		if host.active.controller.active and player.is_on_floor(): break
		await physics_frame
	if not await walk(host.active.opening.position.x): return false
	await ticks(12)
	touch.tap(touch.controls.interact_center)
	await ticks(14)
	for i in 180:
		if not host.active.acquisition.active: break
		await physics_frame
	return host.active.state.has("gun") and host.active.controller.active

func stage_road(mode: String) -> bool:
	host.enter_room("P05", "d005")
	await ticks(24)
	if not verify(host.active.room.room_id == "P05" and host.last_error.is_empty(), "P05 receiving bank loaded"): return false
	if mode == "road": mark("start")
	await ticks(24)
	touch.jump(true)
	if not verify(await cross("P06", "d005") and await stand(958), "jump from north P05 into P06 on foot"): return false
	await ticks(8)
	if mode == "road": mark("arrival")
	await ticks(8)
	if not verify(await walk(902) and await jump(950, 864) and await walk(1100) and await stand(956), "enter the grainyard"): return false
	if not verify(await jump_onto_pan(1200, balance.carriers[1]), "step on B in its low position"): return false
	if mode == "cargo": mark("start")
	if not verify(await loaded_transfer(), "stand on A, lift B then recoil across"): return false
	if mode == "cargo": mark("loaded")
	if mode == "road":
		if not verify(await walk(1243) and await jump(1360, 497, Vector2(-.3, 1), 16), "leap from raised B to bridge"): return false
		mark("boardwalk")
		if not verify(await side("P07", "d006", 1) and await stand(287), "enter the next upper road"): return false
		await ticks(35)
	elif mode == "cargo":
		if not verify(await jump(1036, 552, Vector2(.48, 1), 12) and await walk(990) and await stand(552), "enter cargo niche"): return false
		mark("cache")
		if not verify(await collect("coin20_P06", 35), "open the one-time cache and collect all 35 coins"): return false
		await ticks(32)
	else: return false
	mark("end")
	return true

func shoot_tower() -> bool:
	if not gain_on_return("W"): return false
	host.enter_room("P07", "d006")
	await ticks(24)
	if not verify(host.active.room.room_id == "P07" and await side("P06", "d006", -1) and await stand(497), "return from town with wall kicks"): return false
	if not await walk(920): return false
	mark("start")
	if not verify(await wall_climb(847, -1, 843, 82), "wall kick up the exterior mill wall"): return false
	mark("crown")
	if not await walk(750): return false
	touch.jump(true)
	if not verify(await cross("P10", "d014") and await stand(1652), "take the roof door to P10"): return false
	await ticks(16)
	if not verify(await walk(510) and await cross("P06", "d014") and await stand(82), "come back through d014"): return false
	if not verify(await walk(927) and await stand(497) and await wall_climb(773, 1, 775, 145), "climb up inside to the wages tray"): return false
	if not verify(await collect("scatter22_P06", 12), "open separate chest and collect all twelve wages"): return false
	mark("wages")
	await ticks(27)
	mark("end")
	return true

func shoot_roots() -> bool:
	if not gain_on_return("H"): return false
	host.enter_room("P07", "d006")
	await ticks(24)
	if not verify(host.active.room.room_id == "P07" and host.last_error.is_empty(), "load P07 on the later hook visit"): return false
	if not verify(await side("P06", "d006", -1) and await stand(497), "cross from P07 into upper P06"): return false
	if not await walk(820): return false
	mark("start")
	if not verify(await hook_span(false), "reach the woodland bank via both hook anchors"): return false
	mark("west_bank")
	if not verify(await side("F16", "d224", -1) and await stand(352), "enter F16 through its root gate"): return false
	await ticks(32)
	mark("end")
	return true

func run() -> void:
	var mode := OS.get_cmdline_user_args()[-1]
	var ok := await open_title()
	if ok:
		physics_frame.connect(observe)
		match mode:
			"tower": ok = await shoot_tower()
			"roots": ok = await shoot_roots()
			"road", "cargo": ok = await stage_road(mode)
			_: ok = false
	if physics_frame.is_connected(observe): physics_frame.disconnect(observe)
	if not ok: failures += 1
	await ticks(10)
	if shell and not await preload("res://tests/world_audio_cleanup.gd").drain(shell): failures += 1
	if shell: shell.queue_free()
	for i in 3: await process_frame
	print("P06 REVIEW ", mode, " failures=", failures)
	quit(0 if failures == 0 else 1)
