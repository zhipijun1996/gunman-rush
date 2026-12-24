extends SceneTree
## Positioning probes. The stage, physical crossings, input, grants and slot
## are real. Use the continuous replay to assess the complete route.
const Stage = preload("res://game/room_play/stage/host.gd")
const Replay = preload("res://game/room_play/replay.gd")
const REWARD := "wr_TG03"
# Measured with WorldRoomDocument.save_identity on the original staged layout.
const RIDGE_V1 := "94067a5044305076f38077702f5ec52e94d75a8a40d3140600385f304577f405"
const GEAR := Vector2(334,270)
var host: Stage
var slots := {}
var failures := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool,label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label," ",host.active.room.room_id," ",host.active.player.position," ",host.last_error)
	return ok

func frames(n: int) -> void:
	for _i in n: await physics_frame

func close() -> void:
	if host:
		await host.active.audio_service.shutdown()
		host.free()
		await physics_frame

func open(name: String) -> void:
	await close()
	host = Stage.new()
	host.scripted = true
	host.start_room = "P19"
	host.start_edge = "d331"
	if not slots.has(name): slots[name] = "ridge_%s_%d_%d"%[name,OS.get_process_id(),Time.get_ticks_usec()]
	host.slot = slots[name]
	root.add_child(host)
	if not host.active:
		push_error("Failed to open d331: "+host.last_error)
		quit(1)
		return
	await frames(6)

func drive(commands: Array) -> void:
	var replay := Replay.new()
	replay.commands = commands
	while replay.segment < commands.size()-1 or replay.remaining:
		replay.drive(host.active.controller.router,host.active.controller.active and not paused)
		await physics_frame

func arrive(dest: String, expected_x: float) -> bool:
	for _frame in 140:
		await physics_frame
		if not host.crossing and (host.active.room.room_id == dest or host.last_error): break
	var trace := host.entry_trace
	var end := host.active.player.position
	var up := dest == "P19"
	print("d331 -> ",dest," ",trace.front() if trace else null," -> ",end," frames=",trace.size()," last_error=",host.last_error)
	if not check(host.active.room.room_id==dest and not host.crossing and not host.last_error and
			host.active.player.grounded_contact() and host.active.state.value.entry=="d331" and
			trace.size()>2 and absf(trace.front().x-expected_x)<.2 and trace.back().distance_to(end)<1,
			"stable d331"): return false
	if up: return check(absf(end.x-(179 if expected_x<179 else 278))<4 and absf(end.y-1092)<1,"P19 return")
	var center := host.active.camera.get_screen_center_position()
	var screen := Rect2(center-Vector2(400,225),Vector2(800,450))
	return check(absf(end.x-expected_x)<1 and screen.has_point(GEAR) and screen.has_point(end) and
		is_equal_approx(host.active.camera.zoom.x,1.6) and not basket().carries_player() and
		(absf(end.y-107)<1 or absf(end.y-372)<1 or absf(end.y-249)<1),"visible find and firm bank")

func basket() -> WorldMovingPlatform:
	return host.active.room.element_runtime.nodes.basket

func descend() -> bool:
	var x := host.active.player.position.x
	if x>165: await drive([[1,"D"]])
	return await arrive("P20",x+450)

func climb(hold: int) -> bool:
	var x := host.active.player.position.x
	await drive([[hold,"J"],[1,"F"]])
	return await arrive("P19",x-450)

func walk_to(x: float) -> void:
	var s := host.active
	var distance := x-s.player.position.x
	var ticks := roundi(absf(distance)*60/s.player.tuning.ground_speed)
	if ticks: await drive([[ticks,"R" if distance>0 else "L"],[5,""]])

func return_empty() -> bool:
	if host.active.player.position.y > 300:
		await walk_to(710)
		await drive([[15,"J"],[9,"F"],[16,"R"],[44,""]])
		if not check(absf(host.active.player.position.y-249)<1,"catch shelf to right bank"): return false
	return await climb(15 if host.active.player.position.y>200 else 5)

func seams() -> void:
	await open("seams")
	for x in [12.1,116.0,178.9,179.1,200.0,225.9,238.1,278.0,293.9,294.1,306.0,387.9]:
		host.active.player.reset_at(Vector2(x,1092))
		await frames(5)
		if not await descend(): return
		await drive([[5,"E"]])
		if not check(not host.active.state.value.receipts.has(REWARD),"optional reward"): return
		if x==200.0:
			await drive([[70,"L"],[4,"LE"],[2,""]])
			print("direct walk blocked ",host.active.player.position)
			if not check(host.active.player.position.distance_to(Vector2(462,107))<1 and
					not host.active.state.value.receipts.has(REWARD),"no walk to TG03"): return
		if x==387.9:
			await walk_to(858)
			await drive([[5,"J"],[56,"F"]])
			if not check(not host.crossing and host.active.room.room_id=="P20" and
					host.active.player.grounded_contact() and absf(host.active.player.position.y-249)<1,
					"roof beside d331 blocks ascent"): return
			await walk_to(837.9)
		if not await return_empty(): return

func stale_slot(cached: bool) -> void:
	var stale := host.active.state.candidate()
	var campaign := WorldRoomDocument.read("res://rooms/world/P20.json")
	var original := WorldRoomDocument.save_identity(campaign,host.catalog.bundle_sha256)
	if cached: stale.visited_states.P20.content_version = original
	else: stale.content_version = original
	check(host._check_saved_rooms(stale)=="room_content_save_version_mismatch","reject campaign layout")
	if cached: stale.visited_states.P20.content_version = RIDGE_V1
	else: stale.content_version = RIDGE_V1
	var probe := Stage.new()
	# This profile-only host never enters the tree. Parent the controls
	# normally adopted in _ready so they are released with the probe.
	for child: Control in [probe.notice,probe.room_title,probe.curtain]: probe.add_child(child)
	probe.slot = "prior_%d_%d_%d"%[OS.get_process_id(),Time.get_ticks_usec(),int(cached)]
	probe.catalog = host.catalog
	slots[probe.slot] = probe.slot
	var storage := Stage.Profile.new()
	storage.configure_plains(probe.slot)
	storage.content_version = stale.content_version
	check(storage.commit(stale,1) and storage.load_profile().accepted,"valid v1 profile")
	var before := FileAccess.get_file_as_string(storage.path)
	var response := probe.startup_destination()
	print("v1 cached=",cached," startup=",response)
	check(not response.ok and response.error=="room_content_save_version_mismatch" and
		before==FileAccess.get_file_as_string(storage.path),"v1 save preserved")
	probe.free()

func run() -> void:
	await seams()
	await reward()
	await close()
	for slot: String in slots.values():
		for suffix in ["",".backup",".tmp"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://plains_m13_%s.json%s"%[slot,suffix]))
	print("P20 checks=",checks," failures=",failures)
	quit(1 if failures else 0)

func phase(frame: int) -> void:
	# Observe, never move the basket. A full cycle is 2*(150+39) frames.
	for _tick in 400:
		if posmod(roundi(basket().motion_clock*60),378)==frame: return
		await physics_frame
	check(false,"basket completes its cycle")

func on_grass() -> bool:
	var player := host.active.player
	return player.grounded_contact() and absf(player.position.y-618)<1

func shortcuts() -> void:
	var s := host.active
	for x in [272,334]:
		await walk_to(x)
		if x==272: await phase(156)
		await drive([[22,"J"],[9,"F"],[1,"RE"]])
		var pos := s.player.position
		await drive([[60,""]])
		print("ground jump + shot x=",x," probe=",pos," distance=",pos.distance_to(GEAR)," back=",s.player.position)
		check(pos.y>310 and pos.y<370 and pos.distance_to(GEAR)>42 and on_grass() and
			not s.state.value.receipts.has(REWARD),"no direct shot to TG03")

func visit_ledge(try_shortcuts: bool) -> bool:
	var s := host.active
	# Starting either on the ridge at resume or the shelf under the gap.
	if s.player.position.y<200:
		await walk_to(714)
		await drive([[40,""]])
	if not check(absf(s.player.position.y-372)<1,"catch shelf"): return false
	await phase(162)
	await drive([[72,"L"],[24,""]])
	if not check(on_grass(),"down the side of the ridge"): return false
	if try_shortcuts: await shortcuts()
	await walk_to(566)
	if try_shortcuts:
		await phase(255)
		await drive([[6,"J"],[25,""]])
		print("early jump missed ",s.player.position," basket=",basket().position)
		if not check(on_grass(),"miss without penalty"): return false
	await phase(297)
	await drive([[6,"J"],[15,""]])
	if not check(basket().carries_player(),"board through basket"): return false
	await phase(10)
	print("left dock ",s.player.position," basket=",basket().position)
	if not check(basket().carries_player() and absf(s.player.position.y-369)<1,"ride to west"): return false
	if try_shortcuts: await drive([[7,"RJ"],[1,"RF",-0.6,1],[15,"R"],[25,""]])
	else: await drive([[20,"RJ"],[8,"R"],[29,""]])
	print("TG03 approach ",s.player.position," ",s.state.value.gear_ids)
	return check(s.player.grounded_contact() and s.player.position.distance_to(GEAR)<22,"reach TG03")

func ride_back() -> bool:
	var s := host.active
	await phase(366)
	await walk_to(205)
	await phase(191)
	print("east dock ",s.player.position," basket=",basket().position)
	if not check(basket().carries_player() and absf(s.player.position.y-325)<1,"ride back east"): return false
	await walk_to(909)
	await drive([[12,"LJ"],[12,"L"],[20,""]])
	if not check(s.player.grounded_contact() and absf(s.player.position.y-249)<1,"right bank"): return false
	await walk_to(773)
	await drive([[26,"LJ"],[20,""]])
	print("ridge return ",s.player.position)
	if not check(s.player.grounded_contact() and absf(s.player.position.y-107)<1,"back to ridge"): return false
	return await climb(5)

func reward() -> void:
	await open("reward")
	if not await descend(): return
	stale_slot(false)
	if not await return_empty(): return
	stale_slot(true)
	await open("reward")
	if not check(host.active.room.room_id=="P19" and not host.active.state.value.receipts.has(REWARD),"resume empty"): return
	if not await descend(): return
	var s := host.active
	var hp := s.controller.actor_resources.health.current
	if not await visit_ledge(true): return
	check(s.room_dressing.objects[REWARD].visible and not s.state.value.receipts.has(REWARD),"unclaimed TG03")
	host.select(true)
	s.state.storage.blocked = true
	await drive([[3,"E"]])
	check(s.room_dressing.objects[REWARD].visible and not s.acquisition.active and s.state.value.gear_ids.carried.is_empty() and
		not s.state.value.receipts.has(REWARD),"failed write leaves pickup")
	print("refused write ",s.state.storage.status," visible=",s.room_dressing.objects[REWARD].visible)
	s.state.storage.blocked = false
	await drive([[3,"E"]])
	check(s.state.value.receipts.has(REWARD) and not s.room_dressing.objects[REWARD].visible and
		s.acquisition.active and s.state.value.gear_ids.carried==["TG03"],"one committed TG03")
	if s.acquisition.active: await s.acquisition.finished
	print("granted ",s.state.value.gear_ids," count=",s.state.value.inventory.time_gear)
	host.select(false)
	await drive([[3,"E"]])
	check(not s.acquisition.active and s.state.value.inventory.time_gear==1,"one ceremony and gear")
	if not await ride_back(): return
	await open("reward")
	if not check(host.active.room.room_id=="P19","resume in canal") or not await descend(): return
	s = host.active
	if not await visit_ledge(false): return
	await drive([[3,"E"]])
	print("TG03 reload ",s.player.position," ",s.state.value.gear_ids," inventory=",s.state.value.inventory)
	check(not s.room_dressing.objects[REWARD].visible and s.state.value.gear_ids.carried==["TG03"] and
		s.state.value.inventory.time_gear==1 and not s.acquisition.active,"no reissue on return")
	check(s.services.ledger().gold==0 and s.controller.actor_resources.health.current==hp,"no gold or health change")
	# Fixture for a later visit after delivery, independent of the town NPC.
	var delivered := s.state.candidate()
	delivered.gear_ids.delivered.append_array(delivered.gear_ids.carried)
	delivered.gear_ids.carried.clear()
	delivered.inventory["time_gear"] = 0
	delivered.inventory["delivered_gears"] = delivered.gear_ids.delivered.size()
	var accepted := s.state.commit(delivered,s.state.revision)
	print("TG03 fixture ",delivered.gear_ids," ",delivered.inventory," ",s.state.storage.status)
	check(accepted,"persist delivered fixture")
	await open("reward")
	s = host.active
	if not check(s.room.room_id=="P20","resume on ridge"): return
	check(s.player.grounded_contact() and s.player.position.distance_to(Vector2(650,107))<1,"supported resume")
	if not await visit_ledge(false): return
	await drive([[3,"E"]])
	print("TG03 delivered fixture ",s.player.position," ",s.state.value.gear_ids)
	check(s.player.position.distance_to(GEAR)<22 and not s.room_dressing.objects[REWARD].visible and
		s.state.value.gear_ids.delivered==["TG03"] and s.state.value.gear_ids.carried.is_empty() and
		not s.state.value.inventory.time_gear and not s.acquisition.active,"delivered TG03 stays delivered")
