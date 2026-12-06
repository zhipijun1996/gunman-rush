extends "study_plains_pressure.gd"

func profile() -> Dictionary:
	var doc := room_doc("windchime_plains",[1126,2220])
	doc.bounds = [0,0,2075,2300]
	polygon(doc,"west",[[0,1568],[273,1568],[273,1643],[461,1643],[461,1724],[636,1724],[636,1814],[725,1814],[725,1866],[756,1866],[756,1890],[825,1890],[811,1939],[776,1978],[797,2030],[752,2090],[785,2135],[995,2135],[986,2175],[929,2243],[962,2280],[962,2300],[0,2300]],"windchime_plains")
	polygon(doc,"east",[[988,1844],[1117,1844],[1129,1894],[1103,1942],[1139,1989],[1156,2023],[1297,2023],[1313,1973],[1299,1922],[1331,1840],[1505,1840],[1505,1802],[1540,1802],[1540,1740],[1640,1740],[1640,1664],[1754,1664],[1754,1568],[2075,1568],[2075,2300],[1090,2300],[1075,2244],[1172,2244],[1181,2191],[1126,2151],[1085,2070],[1034,1985],[1032,1930],[987,1886]],"windchime_plains")
	solid(doc,"bridge_a_profile",918,1830,60,16)
	doc.scenery = {"backdrop":"res://assets/scenery/plains_trail/clock_horizon.webp"}
	return doc

func ascend(session: OrdinaryRoomSession, shot_frame: int) -> bool:
	var input := session.controller.router
	input.set_move_axis(-1)
	input.request_action(&"jump")
	var max_lift := session.player.position.y
	for i in 75:
		await physics_frame
		max_lift = minf(max_lift,session.player.position.y)
		if i == shot_frame:
			input.request_action(&"shoot_release",Vector2(0.24,0.971).normalized())
		if session.player.position.x < 791: input.set_move_axis(0)
		if session.player.is_on_floor() and session.player.position.y < 1880 and i > 17: break
	input.request_action(&"jump_release")
	input.set_move_axis(0)
	print("P12 climb shot frame=",shot_frame," max height=",max_lift," player=",session.player.position," floor=",session.player.is_on_floor())
	return session.player.is_on_floor() and session.player.position.y < 1880

func play(shot_frame: int, video: bool) -> void:
	var shot := shot_frame >= 0
	var session := open(profile(),"P12 OVERLOOK / "+str(shot))
	if session==null: return
	await ticks(16)
	if video: recording = "overlook-shot" if shot else "overlook-plain"
	var input := session.controller.router
	input.set_move_axis(-1)
	for i in 30:
		await physics_frame
		if session.player.position.x <= 1092: break
	await jump_towards(session,965,58)
	print("P12 via middle ledge ",session.player.position)
	test(session.player.is_on_floor() and absf(session.player.position.y-2117)<3,"ordinary approach reaches a stable mid-level look-out")
	await screenshot("overlook-landing")
	await ticks(22)
	var attained := await ascend(session,shot_frame)
	test(attained==shot,"recoil access from the same ledge / shot frame="+str(shot_frame))
	if not shot:
		test(session.player.is_on_floor() and absf(session.player.position.y-2117)<3,"ordinary attempt returns to the same safe landing")
	await ticks(18)
	if shot and video:
		await descend_to(session,913,2135)
		await descend_to(session,1126,2244)
	if shot_frame == 27:
		await jump_towards(session,935,60)
		test(session.player.is_on_floor() and absf(session.player.position.y + 18.0 - 1830.0) < 4.0,
			"the upper shelf connects to deployed A with an ordinary jump")
		await jump_towards(session,1037,60)
		test(session.player.is_on_floor() and absf(session.player.position.y + 18.0 - 1844.0) < 4.0,
			"deployed A still connects to the island")
	await ticks(20)
	recording = ""
	await close(session)

func descend_to(session: OrdinaryRoomSession, target_x: float, floor_y: float) -> void:
	var input := session.controller.router
	input.set_move_axis(1)
	for i in 90:
		await physics_frame
		if session.player.position.x >= target_x: input.set_move_axis(0)
		if i > 10 and session.player.is_on_floor() and absf(session.player.position.y+18-floor_y)<4.0: break
	input.set_move_axis(0)
	print("P12 descent target=",floor_y," actual=",session.player.position)
	test(session.player.is_on_floor() and absf(session.player.position.y+18-floor_y)<4.0,
		"ordinary walk-off returns to y="+str(floor_y))

func run() -> void:
	output = ProjectSettings.globalize_path("res://../build/p12-level-change")
	DirAccess.make_dir_recursive_absolute(output)
	if DisplayServer.get_name() != "headless": physics_frame.connect(capture)
	await play(-1,true)
	await play(22,true)
	await play(17,false)
	await play(27,false)
	print("P12 OVERLOOK FAILURES=",failures)
	quit(failures)
