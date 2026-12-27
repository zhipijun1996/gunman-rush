extends SceneTree
## Monotonic fixtures plus the Android pause path. Use -- pixels with
## CANVAS_TEST_FRAMES to capture the low-resolution menu on a real renderer.
const Frames := preload("res://game/application/android_play_frames.gd")
var checks := 0
var errors := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ",label)
	return ok

func fixtures() -> void:
	var meter := Frames.new()
	for i in 100: meter.draw(i*10_000)
	check(meter.summary("P01")=="P01　帧率采样中","under one second")
	meter.draw(1_000_000)
	check(meter.summary("P01")=="P01　近 1.0 秒　平均 100.0 帧/秒　最慢一帧 10 毫秒","one second")
	meter.interrupt()
	meter.draw(101_000_000)
	meter.draw(102_000_000)
	check(meter.summary("P01")=="P01　近 2.0 秒　平均 50.5 帧/秒　最慢一帧 1000 毫秒","weighted average skips pause")
	for i in 250: meter.draw(102_000_000+(i+1)*20_000)
	check(meter.summary("P01")=="P01　近 5.0 秒　平均 50.0 帧/秒　最慢一帧 20 毫秒","old stall expired")
	for i in 3000: meter.draw(107_000_000+(i+1)*5_000)
	check(meter.summary("P01")=="P01　近 5.0 秒　平均 200.0 帧/秒　最慢一帧 5 毫秒","ring wraps")
	meter.draw(128_000_000)
	check(meter.summary("P01")=="P01　近 6.0 秒　平均 0.2 帧/秒　最慢一帧 6000 毫秒","whole long frame")
	meter.reset()
	meter.draw(200_000_000)
	check(meter.summary("P06")=="P06　帧率采样中","new room")

func integration(shell: WorldShell) -> void:
	if not OS.has_feature("android"):
		check(shell._play_frames==null,"desktop unaffected")
		shell._bind_android_canvas()
	shell.request_new_game()
	if not check(shell.world!=null,"start in memory"): return
	for i in 160: await physics_frame
	var world := shell.world
	var session := world.active
	var meter := shell._play_frames
	if "pixels" in OS.get_cmdline_user_args():
		RenderingServer.render_loop_enabled = true
		for i in 4: await RenderingServer.frame_post_draw
		RenderingServer.render_loop_enabled = false
		check(meter._count >= 2,"recorded actual draws")
	meter.reset()
	# Fit a three-digit average and a four-digit stall on a small screen.
	for i in 721: meter.draw(i*5_000)
	meter.draw(5_000_000)
	var snapshot := meter.summary("P01")
	check(snapshot=="P01　近 5.0 秒　平均 144.2 帧/秒　最慢一帧 1400 毫秒","mixed frame times")
	var before := session.state.revision
	shell.open_pause()
	if not check(paused and shell.page==&"pause","pause"): return
	for i in 3: await process_frame
	var stats := shell.menu.get_child(2) as Label
	var hint := shell.menu.get_child(1) as Label
	var bag := session.equipment_menu
	check(stats.text==snapshot,"snapshot")
	check(hint.text==("充电站旁可直接装卸装备" if bag.at_station() else "到充电站旁可以装卸装备"),"station hint")
	check(shell.menu.get_node("Equipment").text==bag.pause_label(),"equipment label")
	check(shell._buttons.size()==6,"same controls")
	var scroll := shell.menu.get_parent() as ScrollContainer
	for child: Control in shell.menu.get_children():
		check(scroll.get_global_rect().encloses(child.get_global_rect()),"visible "+child.name)
		if child is Label: check(child.get_line_count()==1,"single line "+child.text)
	print("PAUSE ",root.size," ",stats.text," label=",stats.size," menu=",shell.menu.size," area=",scroll.size)
	if "pixels" in OS.get_cmdline_user_args():
		RenderingServer.render_loop_enabled = true
		for i in 2: await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		check(frame.get_size()==Vector2i(960,540),"physical low resolution")
		var folder := OS.get_environment("CANVAS_TEST_FRAMES")
		if folder: check(frame.save_png(folder.path_join("pause-960x540.png"))==OK,"capture")
		RenderingServer.render_loop_enabled = false
	shell._open_pause_map()
	world.route_map.close()
	check(shell.menu.get_child(2).text==snapshot,"map return")
	shell._open_pause_equipment()
	bag.back()
	check(shell.menu.get_child(2).text==snapshot,"bag return")
	shell.open_help()
	shell.close_subpage()
	check(shell.menu.get_child(2).text==snapshot,"help return")
	var access := session.services.can_access
	session.services.can_access = func(_kind,_id,_npc := ""): return true
	shell._pause_menu()
	check(shell.menu.get_child(1).text=="充电站旁可直接装卸装备" and
		shell.menu.get_node("Equipment").text==bag.pause_label(),"station variant")
	session.services.can_access = access
	shell.resume_world()
	meter.draw(99_000_000)
	check(meter.summary("P01")==snapshot,"resume rebases")
	shell.open_pause()
	check(shell.menu.get_child(2).text==snapshot,"immediate re-pause")
	shell.resume_world()
	meter.draw(100_000_000)
	world.route_map.open()
	shell._record_play_frame()
	world.route_map.close()
	meter.draw(150_000_000)
	check(meter.summary("P01")==snapshot,"direct map excluded")
	var router := session.controller.router
	router.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	router.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	meter.draw(200_000_000)
	check(meter.summary("P01")==snapshot,"background without draws")
	router.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	shell._record_play_frame()
	router.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	meter.draw(250_000_000)
	check(meter.summary("P01")==snapshot,"focus change")
	session.acquisition._granted(before,[{"kind":&"ability","id":"gun","title":"脉冲枪"}])
	shell._record_play_frame()
	shell.open_pause()
	check(shell.menu.get_child(2).text==snapshot and shell.menu.get_node("Equipment").disabled,"acquisition")
	shell.resume_world()
	session.acquisition._finish()
	meter.draw(300_000_000)
	check(meter.summary("P01")==snapshot,"acquisition excluded")
	meter.draw(301_000_000)
	check(meter.summary("P01")=="P01　近 5.0 秒　平均 104.4 帧/秒　最慢一帧 1400 毫秒","fresh frames after resume")
	check(session.state.revision==before,"no checkpoint")
	world.crossing = true
	shell._record_play_frame()
	check(meter._last==-1,"crossing excluded")
	world.crossing = false
	world.enter_room("P06","d005")
	check(world.last_error.is_empty() and world.active.room.room_id=="P06" and meter._count==0,"room change resets window")
	shell.open_pause()
	check(shell.page==&"pause" and shell.menu.get_child(2).text=="P06　帧率采样中","new room label")

func run() -> void:
	fixtures()
	root.borderless = true
	root.size = Vector2i(960,540)
	RenderingServer.render_loop_enabled = false
	var shell := WorldShell.new()
	shell.storage = WorldShell.FreshSlot.new()
	shell.storage.configure_world()
	root.add_child(shell)
	await integration(shell)
	paused = false
	check(await preload("world_audio_cleanup.gd").drain(shell),"audio drain")
	shell.free()
	print("ANDROID PLAY FRAMES checks=",checks," failures=",errors)
	quit(1 if errors else 0)
