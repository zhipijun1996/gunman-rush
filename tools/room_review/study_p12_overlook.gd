extends "study_plains_pressure.gd"

func profile(with_spikes := true) -> Dictionary:
	var doc := room_doc("windchime_plains",[1126,2220])
	doc.bounds = [0,0,2075,2300]
	polygon(doc,"west",[[0,1568],[414,1568],[408,1800],[409,1914],[533,1914],[533,1890],[825,1890],[811,1939],[776,1978],[797,2030],[752,2090],[785,2135],[995,2135],[986,2175],[929,2243],[962,2280],[962,2300],[0,2300]],"windchime_plains")
	polygon(doc,"east",[[988,1844],[1045,1844],[1045,1740],[1117,1740],[1129,1894],[1103,1942],[1139,1989],[1156,2065],[1297,2065],[1313,1973],[1299,1922],[1331,1870],[2075,1870],[2075,2300],[1090,2300],[1075,2244],[1172,2244],[1181,2191],[1126,2151],[1085,2070],[1034,1985],[1032,1930],[987,1886]],"windchime_plains")
	solid(doc,"forecourt",1331,1740,744,130)
	solid(doc,"ravine_socket",1156,2023,141,43)
	if with_spikes:
		element(doc,"forecourt_spikes","hazard.spikes",{"bounds":[1331,1716,96,24],"facing":"up","host_id":"forecourt"})
		element(doc,"ravine_spikes","hazard.spikes",{"bounds":[1160,1999,128,24],"facing":"up","host_id":"ravine_socket"})
	var bridge := WorldElementCatalog.instantiate_definition("assembly.windchime_flip_bridge","bridge",Vector2(1053,1843),"windchime_plains",{
		"beam_size":[152,16],"member_offsets":{"bridge_a":[-75,-5],"bridge_b":[78,-108],"bell":[-23,-74]},
		"deployed_angles_deg":{"bridge_a":180,"bridge_b":0},"folded_angles_deg":{"bridge_a":270,"bridge_b":-90},
		"bell.access_points":[[-274,-13],[445,-145]]
	})
	bridge.entities["bridge/bridge_a"].properties.beam_length = 60
	doc.entities.merge(bridge.entities)
	var lift := WorldElementCatalog.instantiate_definition("platform.moving","west_lift",Vector2(473,1898),"windchime_plains")
	lift.entities.west_lift.properties.merge({
		"motion_mode":"call_dock","platform_size":[104,16],"endpoint":[0,-322],
		"initial_dock":1,"period":3.0,"call_points":[[88,-26],[-84,-348]]
	},true)
	doc.entities.merge(lift.entities)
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
		await jump_towards(session,1005,60)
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

func walk_to(session: OrdinaryRoomSession, target_x: float, frames: int) -> void:
	var direction := signf(target_x-session.player.position.x)
	session.controller.router.set_move_axis(direction)
	for i in frames:
		await physics_frame
		if direction*(target_x-session.player.position.x) < 4: break
	session.controller.router.set_move_axis(0)
	await ticks(4)

func run_west_link() -> void:
	var session := open(profile(),"P12 WEST LINK")
	if session == null: return
	await at(session,Vector2(392,1550))
	recording = "west-link"
	await jump_towards(session,588,94)
	print("P12 west drop ",session.player.position)
	test(session.player.is_on_floor() and absf(session.player.position.y+18-1890)<4,
		"drop from upper west terrace reaches the fixed lower landing")
	var dock: WorldMovingPlatform = session.room.element_runtime.nodes.west_lift
	await walk_to(session,563,20)
	session.controller.router.request_action(&"interact")
	await ticks(102)
	test(dock.target_dock == 0 and absf(dock.position.y-1898)<3,"lower shore calls the lift")
	await walk_to(session,474,32)
	test(dock.carries_player(),"normal walk boards the return lift")
	session.controller.router.request_action(&"interact")
	await ticks(102)
	test(dock.carries_player() and absf(dock.position.y-1576)<3,"return lift carries the player back to P11 grade")
	await walk_to(session,380,34)
	test(session.player.is_on_floor() and absf(session.player.position.y+18-1568)<4,"upper terrace receives a walking passenger")
	await ticks(16)
	recording = ""
	await close(session)

func approach_b(session: OrdinaryRoomSession) -> void:
	await at(session,Vector2(1017,1826))
	var bell: WorldElementSwitch = session.room.element_runtime.nodes["bridge/bell"]
	await shoot_bell(session,bell)
	var bridge: WorldRotatingBeam = session.room.element_runtime.nodes["bridge/bridge_b"]
	test(bridge.pose == 0,"fixed island can deploy the higher bridge B")
	await jump_towards(session,1082,58)
	print("P12 island upper ",session.player.position)
	test(session.player.is_on_floor() and absf(session.player.position.y+18-1740)<4,"one jump reaches the island's upper landing")
	await jump_towards(session,1163,53)
	test(session.player.is_on_floor() and absf(session.player.position.y+18-1727)<4,"ordinary jump boards B")
	await walk_to(session,1256,35)
	test(session.player.is_on_floor() and absf(session.player.position.y+18-1727)<4,"can stop short of the east bridge edge")

func run_east_link() -> void:
	for scenario: String in ["plain","recoil","no spikes"]:
		var session := open(profile(scenario!="no spikes"),"P12 EAST LINK / "+scenario)
		if session == null: return
		var health: HealthState = session.controller.actor_resources.health
		if scenario == "plain":
			var art: WorldSpikeArt
			for child: Node in session.room.get_children():
				if child is WorldSpikeArt: art=child
			test(art!=null and art.bands.size()==2 and art.bands.all(func(band): return band.atlas==TerrainMaterialRegistry.spike_atlas("windchime_plains")),
				"both terrain-rooted strips inherit the registered plains stone-spike style")
		if scenario == "recoil": recording = "east-link"
		await approach_b(session)
		if scenario == "plain": await screenshot("native-spikes")
		var old := health.current
		if scenario == "plain": recording = "spike-contact"
		var input := session.controller.router
		input.set_move_axis(1)
		input.request_action(&"jump")
		for i in 68:
			await physics_frame
			if scenario=="recoil" and i==7: input.request_action(&"shoot_release",Vector2.LEFT)
			if session.player.position.x >= 1450 or health.current<old: break
		input.request_action(&"jump_release")
		input.set_move_axis(0)
		await ticks(14)
		print("P12 east ",scenario," player=",session.player.position," hp=",health.current," from=",old)
		if scenario == "plain":
			test(health.current<old,"early jump meets the attached spikes and takes damage")
		else:
			test(health.current==old and session.player.is_on_floor() and session.player.position.x>=1390,
				"crossing reaches the forecourt / "+scenario)
		if scenario == "recoil":
			await walk_to(session,1900,128)
			test(session.player.is_on_floor() and absf(session.player.position.y+18-1740)<4 and session.player.position.x>1880,
				"one continuous floor walk from bridge landing to tower door footing")
		await ticks(15)
		recording = ""
		await close(session)

func run() -> void:
	var capture_directory := OS.get_environment("GUNMAN_ROOM_STUDY_OUTPUT")
	output = ProjectSettings.globalize_path("res://../build/p12-sides") if capture_directory.is_empty() else capture_directory
	DirAccess.make_dir_recursive_absolute(output)
	if DisplayServer.get_name() != "headless": physics_frame.connect(capture)
	await play(-1,true)
	await play(22,true)
	await play(17,false)
	await play(27,false)
	await run_west_link()
	await run_east_link()
	print("P12 OVERLOOK FAILURES=",failures)
	quit(failures)
