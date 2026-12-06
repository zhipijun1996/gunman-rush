extends SceneTree

var output := ProjectSettings.globalize_path("res://../build/plains-quality")
var recording := ""
var frame_indices := {}
const Fixture = preload("res://tests/system_room_fixture.gd")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func element(doc: Dictionary, id: String, definition: String, props: Dictionary) -> void:
	doc.entities[id] = {"id":id, "definition_id":definition,"definition_version":1,"properties":props}

func polygon(doc: Dictionary, id: String, points: Array, material: String) -> void:
	element(doc,id,"terrain.polygon",{"points":points,"material":"masonry" if material=="gear_city" else "ground"})

func solid(doc: Dictionary, id: String, x: int, y: int, w: int, h: int) -> void:
	element(doc,id,"platform.solid",{"rect":[x,y,w,h]})

func room_doc(region: String, start: Array) -> Dictionary:
	var doc := Fixture.flat("G12",Vector2i(1184,704),640)
	doc.entities.clear()
	doc.root.properties.merge({"start_point":start,"region_id":region,"terrain_material":region},true)
	return doc

func tower() -> Dictionary:
	var doc := room_doc("windchime_plains",[220,428])
	# Rock crown and tower footing are long connected masses. The bridge sits at
	# the neck of one ravine, with stone ramparts rather than a staircase puzzle.
	polygon(doc,"west",[[0,446],[296,446],[316,469],[307,520],[351,566],[368,704],[0,704]],"windchime_plains")
	polygon(doc,"island",[[483,424],[612,424],[624,474],[598,522],[634,637],[721,704],[404,704],[438,599],[421,555],[474,510]],"windchime_plains")
	polygon(doc,"east",[[826,420],[1000,420],[1000,382],[1184,382],[1184,704],[760,704],[780,613],[808,553],[794,502]],"windchime_plains")
	polygon(doc,"bed",[[296,604],[413,604],[427,629],[635,629],[652,605],[796,605],[834,704],[270,704]],"windchime_plains")
	polygon(doc,"roof",[[650,0],[1184,0],[1184,231],[976,231],[963,212],[862,212],[832,258],[757,258],[738,221],[692,200]],"windchime_plains")
	element(doc,"ravine_thorns","zone.environment",{"bounds":[651,568,115,35],"mode":"thorns"})
	element(doc,"lip_thorns","zone.environment",{"bounds":[826,391,76,29],"mode":"thorns"})
	# Folds pivot upward into open air. Short beams end before the stone polygon.
	var placed := WorldElementCatalog.instantiate_definition("assembly.windchime_flip_bridge","bridge",Vector2(548,423),"windchime_plains",{
		"beam_size":[152,16],"member_offsets":{"bridge_a":[-75,-5],"bridge_b":[78,-8],"bell":[30,-73]},
		"deployed_angles_deg":{"bridge_a":180,"bridge_b":0},
		"folded_angles_deg":{"bridge_a":270,"bridge_b":-90},
		"bell.access_points":[[-274,5],[427,-58]]
	})
	placed.entities["bridge/bridge_a"].properties.beam_length = 60
	doc.entities.merge(placed.entities)
	doc.scenery = {"backdrop":"res://assets/scenery/plains_trail/clock_horizon.webp"}
	return doc

func factory() -> Dictionary:
	var doc := room_doc("gear_city",[188,518])
	polygon(doc,"quarry",[[0,536],[144,536],[144,560],[312,560],[312,536],[1184,536],[1184,704],[0,704]],"windchime_plains")
	polygon(doc,"jamb",[[1012,255],[1073,255],[1073,427],[1120,427],[1120,446],[1012,446]],"gear_city")
	polygon(doc,"perch",[[805,416],[1015,416],[1015,445],[950,445],[910,434],[861,434],[805,455]],"gear_city")
	solid(doc,"pier",314,448,50,88)
	solid(doc,"footing",930,473,68,63)
	var placed := WorldElementCatalog.instantiate_definition("platform.shot_rail","cargo",Vector2(468,476),"gear_city")
	placed.entities.cargo.properties.merge({"platform_size":[116,90],"stations":[[0,0],[218,0]],"move_speed":340.0},true)
	doc.entities.merge(placed.entities)
	element(doc,"guard","enemy.sentry",{"point":[871,400]})
	element(doc,"runner","enemy.charger",{"point":[851,516]})
	doc.scenery = {"backdrop":"res://assets/scenery/plains_trail/lowlands.webp"}
	return doc

func ticks(n: int) -> void:
	for i in n: await physics_frame

func open(doc: Dictionary,label: String) -> OrdinaryRoomSession:
	var session := OrdinaryRoomSession.new()
	root.add_child(session)
	var err := session.open(doc)
	print(label," OPEN ",err)
	if not err.is_empty():
		failures += 1
		session.free()
		return null
	if DisplayServer.get_name() != "headless":
		WorldBackdrop.mount(session,doc,{})
	return session

func close(session: OrdinaryRoomSession) -> void:
	await session.audio_service.shutdown()
	session.free()
	await process_frame

func screenshot(name: String) -> void:
	if DisplayServer.get_name()=="headless": return
	await process_frame
	RenderingServer.force_draw(false)
	var frame := root.get_texture().get_image()
	if not frame.is_empty(): frame.save_png(output.path_join(name+".png"))

func at(session: OrdinaryRoomSession,pos: Vector2) -> void:
	session.player.reset_at(pos)
	await ticks(20)

func capture() -> void:
	if recording.is_empty() or Engine.get_physics_frames()%3 != 0: return
	RenderingServer.force_draw(false)
	var frame := root.get_texture().get_image()
	if frame.is_empty(): return
	frame.resize(960,540,Image.INTERPOLATE_LANCZOS)
	var index: int = frame_indices.get(recording,0)
	frame.save_jpg(output.path_join("%s-%04d.jpg" % [recording,index]),.85)
	frame_indices[recording] = index+1

func test(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures += 1

func shoot_bell(session: OrdinaryRoomSession,bell: WorldElementSwitch) -> void:
	var aim := (bell.global_position - session.player.position).normalized()
	session.controller.router.request_action(&"shoot_release",aim)
	await ticks(85)

func push_jump(session: OrdinaryRoomSession, recoil: bool) -> void:
	session.controller.router.set_move_axis(1)
	session.controller.router.request_action(&"jump")
	for i: int in 74:
		await physics_frame
		if recoil and i==7:
			session.controller.router.request_action(&"shoot_release",Vector2.LEFT)
		if session.player.position.x >= 919.0 and session.player.is_on_floor(): break
	session.controller.router.request_action(&"jump_release")
	session.controller.router.set_move_axis(0)

func run_tower() -> void:
	var session := open(tower(),"P12 STUDY")
	if session==null: return
	var health: HealthState = session.controller.actor_resources.health
	var bridge: WorldRotatingBeam = session.room.element_runtime.nodes["bridge/bridge_b"]
	await at(session,Vector2(287,428))
	await jump_towards(session,429,57)
	test(session.player.is_on_floor() and session.player.position.y<399 and session.player.position.x>414,
		"ordinary jump from the west bank reaches shortened A")
	await jump_towards(session,549,57)
	test(session.player.is_on_floor() and session.player.position.x>493,
		"shortened A still joins the fixed island")
	await at(session,Vector2(561,406))
	await screenshot("p12-island")
	var bell: WorldElementSwitch = session.room.element_runtime.nodes["bridge/bell"]
	await shoot_bell(session,bell)
	print("P12 center=",session.player.position," bell=",bell.global_position," opened=",bell.open_count," pending=",not bell.pending_commit.is_empty()," angle=",bridge.angle)
	test(bridge.pose==0,"island shot deploys the east span")
	await at(session,Vector2(752,389))
	await screenshot("p12-bridge")
	var before := health.current
	recording = "film-p12-ordinary"
	await ticks(16)
	await push_jump(session,false)
	print("P12 ordinary jump ",session.player.position," hp=",health.current," floor=",session.player.is_on_floor())
	test(health.current<before and session.player.position.x<400.0,"early plain jump hits brambles and returns to the west")
	await screenshot("p12-recovery")
	await ticks(22)
	recording = ""
	await at(session,Vector2(561,406))
	if bridge.pose!=0: await shoot_bell(session,bell)
	await ticks(90)
	await at(session,Vector2(752,389))
	before = health.current
	recording = "film-p12-recoil"
	await ticks(16)
	await push_jump(session,true)
	print("P12 recoil jump ",session.player.position," hp=",health.current," floor=",session.player.is_on_floor())
	test(health.current==before and session.player.position.x>=903.0 and session.player.is_on_floor(),"left shot from B clears thorns and lands in the shelter")
	await screenshot("p12-east-lip")
	await ticks(24)
	recording = ""
	await close(session)

func run_factory() -> void:
	var session := open(factory(),"P09 STUDY")
	if session==null: return
	var guard: EnemyAttackBehavior = session.room.enemies.guard.attack_behavior
	var runner: EnemyAttackBehavior = session.room.enemies.runner.attack_behavior
	var cargo: WorldShotRail = session.room.element_runtime.nodes.cargo
	guard.cooldown = 20.0
	recording = "film-p09-near"
	await at(session,Vector2(575,518))
	await screenshot("p09-near")
	test(runner._can_engage(),"near cart leaves the same ground probe visible to the charger")
	var saw_charge := false
	for i in 56:
		await physics_frame
		if runner.state == &"attack":
			saw_charge = true
			await screenshot("p09-lower-threat")
			break
	test(saw_charge,"near station leaves the low aisle exposed to an actual charger attack")
	await ticks(14)
	recording = ""
	runner.cooldown = 8.0
	await at(session,Vector2(337,430))
	var face := cargo.get_node("ImpulseFaceLeft") as Node2D
	var aim: Vector2 = (face.global_position - session.player.position).normalized()
	recording = "film-p09-rail"
	await ticks(12)
	session.controller.router.request_action(&"shoot_release",aim)
	await ticks(94)
	test(cargo.station==1,"ordinary player shot pushes the full-size cart under the catwalk")
	await at(session,Vector2(575,518))
	await screenshot("p09-far")
	test(not runner._can_engage(),"far cart covers the same ground probe from the charger")
	await at(session,Vector2(717,410))
	session.controller.router.set_move_axis(1)
	session.controller.router.request_action(&"jump")
	for _i: int in 60:
		await physics_frame
		if session.player.position.x >= 829.0 and session.player.is_on_floor(): break
	session.controller.router.request_action(&"jump_release")
	session.controller.router.set_move_axis(0)
	test(session.player.position.y < 405.0 and session.player.position.x >= 812.0 and session.player.is_on_floor(),
		"ordinary jump from far cart lands at the guard's level")
	await screenshot("p09-catwalk")
	await ticks(18)
	recording = ""
	await close(session)

func run_counterexamples() -> void:
	var cleared := tower()
	cleared.entities.erase("lip_thorns")
	var session := open(cleared,"P12 WITHOUT LIP THORNS")
	if session == null: return
	var health: HealthState = session.controller.actor_resources.health
	await at(session,Vector2(561,406))
	await shoot_bell(session,session.room.element_runtime.nodes["bridge/bell"])
	await at(session,Vector2(752,389))
	var before := health.current
	await push_jump(session,false)
	test(health.current == before and session.player.position.x >= 905 and session.player.is_on_floor(),
		"removing only east-lip thorns makes the identical early ordinary jump land")
	await close(session)
	for has_charger in [true,false]:
		var aisle := factory()
		if not has_charger: aisle.entities.erase("runner")
		session = open(aisle,"P09 SAME AISLE / CHARGER="+str(has_charger))
		if session == null: return
		var guard: EnemyAttackBehavior = session.room.enemies.guard.attack_behavior
		guard.cooldown = 20.0
		health = session.controller.actor_resources.health
		await at(session,Vector2(575,518))
		before = health.current
		session.controller.router.set_move_axis(1)
		await ticks(65)
		session.controller.router.set_move_axis(0)
		test((health.current < before) == has_charger,
			"identical straight run from the near-station probe / charger="+str(has_charger))
		await close(session)

func jump_towards(session: OrdinaryRoomSession, target_x: float, frames: int) -> void:
	var direction := signf(target_x-session.player.position.x)
	session.controller.router.set_move_axis(direction)
	session.controller.router.request_action(&"jump")
	for i in frames:
		await physics_frame
		if direction*(target_x-session.player.position.x)<5:
			session.controller.router.set_move_axis(0)
		if i>14 and session.player.is_on_floor() and absf(target_x-session.player.position.x)<29: break
	session.controller.router.request_action(&"jump_release")
	session.controller.router.set_move_axis(0)
	await ticks(3)

func tower_gust(with_wind: bool) -> Dictionary:
	var doc := room_doc("windchime_plains",[1126,2220])
	doc.bounds = [0,0,2075,2300]
	polygon(doc,"west",[[0,1568],[273,1568],[273,1643],[461,1643],[461,1724],[636,1724],[636,1814],[725,1814],[725,1866],[807,1866],[823,1904],[806,1967],[815,2024],[797,2118],[845,2189],[875,2250],[991,2250],[991,2300],[0,2300]],"windchime_plains")
	polygon(doc,"east",[[988,1844],[1117,1844],[1129,1894],[1103,1942],[1139,1989],[1156,2023],[1297,2023],[1313,1973],[1299,1922],[1331,1840],[1505,1840],[1505,1802],[1540,1802],[1540,1740],[1640,1740],[1640,1664],[1754,1664],[1754,1568],[2075,1568],[2075,2300],[1090,2300],[1075,2244],[1172,2244],[1181,2191],[1126,2151],[1085,2070],[1034,1985],[1032,1930],[987,1886]],"windchime_plains")
	# Deployed A spans the right half of the wind throat when arriving from P08.
	solid(doc,"bridge_a_profile",918,1830,60,16)
	if with_wind:
		element(doc,"gust","zone.environment",{
			"mode":"wind","bounds":[886,1762,95,528],"wind_direction":[0,-1],
			"wind_acceleration":2810.0,"wind_speed_cap":1180.0
		})
	doc.scenery = {"backdrop":"res://assets/scenery/plains_trail/clock_horizon.webp"}
	return doc

func enter_gust(session: OrdinaryRoomSession, y_target: float) -> bool:
	var input := session.controller.router
	input.set_move_axis(-1)
	await ticks(10)
	input.request_action(&"jump")
	var edging_left := false
	for i in 170:
		await physics_frame
		if session.player.position.y < 2005 and y_target < 1900 and not edging_left:
			edging_left = true
			input.set_move_axis(-1)
		if session.player.position.x < (900 if edging_left else 946): input.set_move_axis(0)
		if session.player.position.y < y_target:
			input.request_action(&"jump_release")
			return true
	input.request_action(&"jump_release")
	input.set_move_axis(0)
	return false

func run_tower_arrival() -> void:
	for condition: String in ["timed","early","no wind"]:
		var session := open(tower_gust(condition != "no wind"),"P12 UPDRAFT / "+condition)
		if session == null: return
		if condition != "no wind": recording = "film-p12-gust-" + condition
		await ticks(14)
		var departure_height := 2060.0 if condition == "early" else 1800.0
		var reached := await enter_gust(session,departure_height)
		var departure := session.player.position
		if reached:
			session.controller.router.request_action(&"shoot_release",Vector2.RIGHT)
			session.controller.router.set_move_axis(-1)
			for i in (36 if condition == "early" else 24):
				await physics_frame
				if session.player.position.x < 772: break
			session.controller.router.set_move_axis(0)
		await ticks(100 if condition == "early" else 60)
		var arrived := session.player.position.y < 1853 and session.player.position.x < 807 and session.player.is_on_floor()
		print("P12 gust ",condition," reached=",reached," departure=",departure," settle=",session.player.position)
		test(arrived == (condition == "timed") and reached == (condition != "no wind"),
			"updraft and exit timing control access to the west landing / "+condition)
		if condition == "early":
			test(session.player.is_on_floor() and session.player.position.y > 2150,"early exit drops into the safe catch")
			session.controller.router.set_move_axis(1)
			for i in 40:
				await physics_frame
				if session.player.position.x >= 959: break
			await jump_towards(session,1131,67)
			test(session.player.is_on_floor() and session.player.position.x >= 1089,
				"from the safe catch the player can return to the wind entrance")
		await ticks(16)
		recording = ""
		await close(session)

func add_climb_carrier(doc: Dictionary, identity: String, origin: Vector2, delta: Vector2, size: Array) -> void:
	var made := WorldElementCatalog.instantiate_definition("platform.moving",identity,origin,"windchime_plains")
	made.entities[identity].properties.merge({
		"motion_mode":"cycle","platform_size":size,"endpoint":[delta.x,delta.y],
		"period":5.4,"endpoint_dwell":0.65,"one_way":true
	},true)
	doc.entities.merge(made.entities)

func factory_lower(with_diver: bool) -> Dictionary:
	var doc := room_doc("windchime_plains",[412,1436])
	doc.bounds = [0,0,1024,1500]
	polygon(doc,"left_boundary",[[0,374],[179,374],[204,572],[171,828],[209,989],[180,1099],[232,1243],[320,1243],[296,1301],[267,1320],[235,1455],[235,1500],[0,1500]],"windchime_plains")
	polygon(doc,"arrival",[[388,1454],[498,1454],[498,1362],[659,1362],[659,1383],[551,1430],[557,1500],[388,1500]],"gear_city")
	polygon(doc,"transfer_deck",[[292,1084],[426,1084],[426,1105],[374,1122],[335,1117],[292,1107]],"gear_city")
	polygon(doc,"junction",[[646,854],[788,854],[788,768],[1024,768],[1024,1500],[554,1500],[554,1418],[723,1418],[829,1321],[767,1161],[783,1035],[722,972],[646,907]],"windchime_plains")
	add_climb_carrier(doc,"lower_air",Vector2(625,1288),Vector2(-145,-112),[114,16])
	add_climb_carrier(doc,"middle_air",Vector2(455,1036),Vector2(137,-110),[106,16])
	if with_diver: element(doc,"lower_diver","enemy.diver",{"point":[255,1010]})
	doc.scenery = {"backdrop":"res://assets/scenery/plains_trail/lowlands.webp"}
	return doc

func board_when_low(session: OrdinaryRoomSession, lift: WorldMovingPlatform, x: float, cutoff: float) -> void:
	for i in 410:
		await physics_frame
		if lift.position.y >= cutoff: break
	await jump_towards(session,x,47)

func run_factory_climb() -> void:
	var doc := factory_lower(false)
	var upper_layout := factory_air(false)
	for id in ["landing","upper","lower","air_lift"]: doc.entities[id] = upper_layout.entities[id]
	var session := open(doc,"P09 LOWER TO UPPER CLIMB")
	if session == null: return
	var lower: WorldMovingPlatform = session.room.element_runtime.nodes.lower_air
	var middle: WorldMovingPlatform = session.room.element_runtime.nodes.middle_air
	recording = "film-p09-lower-climb"
	await ticks(15)
	await jump_towards(session,551,55)
	test(session.player.is_on_floor() and session.player.position.y < 1350,"rise from P18 to the first fixed takeoff")
	await board_when_low(session,lower,625,1285)
	print("P09 lower board ",session.player.position," deck=",lower.position)
	test(lower.carries_player(),"lands on first diagonal moving platform")
	for i in 160:
		await physics_frame
		if lower.position.y <= 1190: break
	await jump_towards(session,396,59)
	print("P09 lower deck ",session.player.position," deck=",lower.position)
	test(session.player.position.y < 1071 and session.player.is_on_floor(),"uses first moving platform to reach the transfer deck")
	await board_when_low(session,middle,466,1034)
	print("P09 middle board ",session.player.position," deck=",middle.position)
	test(middle.carries_player(),"lands on second diagonal moving platform")
	for i in 160:
		await physics_frame
		if middle.position.y <= 937: break
	await jump_towards(session,695,65)
	print("P09 junction ",session.player.position," deck=",middle.position)
	test(session.player.position.y < 844 and session.player.is_on_floor(),"leaves the second platform at the factory junction")
	session.controller.router.set_move_axis(1)
	for i in 46:
		await physics_frame
		if session.player.position.x >= 760: break
	await jump_towards(session,821,56)
	print("P09 clears the overhang at the junction ",session.player.position)
	test(session.player.position.y<757 and session.player.is_on_floor(),"junction joins the exterior factory grade")
	await jump_towards(session,697,62)
	print("P09 upper takeoff ",session.player.position)
	test(session.player.position.y<683 and session.player.is_on_floor(),"jumps from the junction to the first platform on the upper climb")
	session.controller.router.set_move_axis(-1)
	for i in 28:
		await physics_frame
		if session.player.position.x <= 646: break
	session.controller.router.set_move_axis(0)
	await ticks(6)
	recording = "film-p09-air"
	await climb_factory_upper(session)
	recording = ""
	await close(session)
	for includes_diver in [true,false]:
		session = open(factory_lower(includes_diver),"P09 LOWER DIVER / "+str(includes_diver))
		if session == null: return
		var health: HealthState = session.controller.actor_resources.health
		var before := health.current
		if includes_diver: recording = "film-p09-lower-diver"
		session.player.reset_at(Vector2(345,1066))
		await ticks(105)
		test((health.current < before) == includes_diver,"same lower transfer-deck pause / diver="+str(includes_diver))
		recording = ""
		await close(session)

func factory_air(include_diver: bool) -> Dictionary:
	var doc := room_doc("windchime_plains",[645,679])
	doc.bounds = [0,0,1150,1000]
	polygon(doc,"landing",[[0,374],[214,374],[195,415],[137,415],[121,455],[0,455]],"gear_city")
	polygon(doc,"upper",[[270,463],[414,463],[414,483],[383,483],[349,497],[295,497]],"gear_city")
	polygon(doc,"lower",[[599,697],[735,697],[735,718],[662,718],[628,729],[599,729]],"gear_city")
	polygon(doc,"return_bank",[[0,860],[158,860],[158,843],[338,843],[338,860],[565,860],[543,884],[485,900],[409,929],[274,943],[189,943],[159,978],[0,978]],"windchime_plains")
	var lift := WorldElementCatalog.instantiate_definition("platform.moving","air_lift",Vector2(532,628),"windchime_plains")
	lift.entities.air_lift.properties.merge({
		"motion_mode":"cycle","platform_size":[106,16],"endpoint":[-71,-100],
		"period":5.4,"endpoint_dwell":0.6,"one_way":true
	},true)
	doc.entities.merge(lift.entities)
	if include_diver: element(doc,"diver","enemy.diver",{"point":[414,399]})
	doc.scenery = {"backdrop":"res://assets/scenery/plains_trail/lowlands.webp"}
	return doc

func climb_factory_upper(session: OrdinaryRoomSession) -> void:
	var lift: WorldMovingPlatform = session.room.element_runtime.nodes.air_lift
	await board_when_low(session,lift,535,625)
	print("P09 air board player ",session.player.position," air lift ",lift.position)
	test(lift.carries_player(),"normal jump boards the moving platform from the fixed launch deck")
	for i in 150:
		await physics_frame
		if lift.position.y <= 551: break
	test(lift.position.y<=551 and lift.carries_player(),"platform carries the player up and left while running")
	await jump_towards(session,371,55)
	print("P09 air exit player ",session.player.position," air lift ",lift.position)
	test(session.player.position.y < 449 and session.player.position.x < 414 and session.player.is_on_floor(),"player dismounts on the next fixed deck")
	session.controller.router.set_move_axis(-1)
	for i in 24:
		await physics_frame
		if session.player.position.x <= 318: break
	await jump_towards(session,188,61)
	test(session.player.position.y < 365 and session.player.position.x < 214 and session.player.is_on_floor(),"room-scale route reaches the town latch landing")
	await ticks(15)

func run_factory_diver() -> void:
	for includes_diver in [true,false]:
		var session := open(factory_air(includes_diver),"P09 AERIAL PRESSURE / DIVER="+str(includes_diver))
		if session == null: return
		var health: HealthState = session.controller.actor_resources.health
		var before := health.current
		if includes_diver: recording = "film-p09-diver"
		session.player.reset_at(Vector2(350,445))
		await ticks(105)
		test((health.current < before) == includes_diver,
			"same pause on the upper deck / diver="+str(includes_diver))
		recording = ""
		await close(session)

func run() -> void:
	var capture_directory := OS.get_environment("GUNMAN_ROOM_STUDY_OUTPUT")
	if not capture_directory.is_empty(): output = capture_directory
	DirAccess.make_dir_recursive_absolute(output)
	if DisplayServer.get_name() != "headless": physics_frame.connect(capture)
	await run_tower()
	await run_factory()
	await run_counterexamples()
	await run_tower_arrival()
	await run_factory_climb()
	await run_factory_diver()
	print("PLAIN STUDIES FAILURES=",failures)
	quit(failures)
