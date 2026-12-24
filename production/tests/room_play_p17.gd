extends SceneTree
## Positioning probes. The stage, physical crossings, input, grants and slot
## are real. Use the continuous replay to assess the complete route.
const Stage = preload("res://game/room_play/stage/host.gd")
const Replay = preload("res://game/room_play/replay.gd")
const MONEY := "scatter22_P17"
const EQUIPMENT := "wr_P17_primary"
const FOUND := "discover_p04_old_road_niche"
const SCOUT := "valley_scout"
# WorldRoomDocument.save_identity of the original staged niche.
const NICHE_V1 := "8c37b925beb5fc8ad59f5ae1301fa3f270453c25f46d4db0685dcd34398feb7c"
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
	host.start_room = "P17"
	if not slots.has(name): slots[name] = "niche_%s_%d_%d"%[name,OS.get_process_id(),Time.get_ticks_usec()]
	host.slot = slots[name]
	root.add_child(host)
	if not host.active:
		push_error("Failed to open niche: "+host.last_error)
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
	var up := dest=="P04"
	for _i in 135:
		await physics_frame
		if not host.crossing and (host.active.room.room_id==dest): break
	var trace := host.entry_trace
	var end := host.active.player.position
	var apex := end.y
	for p: Vector2 in trace: apex = minf(apex,p.y)
	print("d010 -> ",dest," ",trace.front() if trace else null," -> ",end," frames=",trace.size()," top=",apex," last_error=",host.last_error)
	return check(host.active.room.room_id==dest and not host.crossing and not host.last_error and
		host.active.player.grounded_contact() and host.active.state.value.entry=="d010" and trace.size()>2 and
		absf(trace.front().x-expected_x)<.2 and trace.back().distance_to(end)<1 and
		absf(end.x-(886 if up else expected_x))<4 and absf(end.y-(1247 if up else 150))<1,"stable d010")

func climb(hold := 8) -> bool:
	var x := host.active.player.position.x
	await drive([[hold,"J"],[1,"F"]])
	return await arrive("P04",x+525)

func descend(x := 1000.0) -> bool:
	host.active.player.reset_at(Vector2(x,1210))
	host.active.player.normal_velocity = Vector2.DOWN*650
	return await arrive("P17",x-525)

func seams() -> void:
	await open("seams")
	var s := host.active
	check(not s.state.has(FOUND) and s.player.grounded_contact(),"new start below discovery")
	stale_slot(false)
	s.state.storage.blocked = true
	await drive([[7,"J"],[90,"F"]])
	check(host.active==s and not host.crossing and not s.state.has(FOUND) and
		host.last_error=="passage_requirements_unmet" and s.player.grounded_contact(),"failed discovery retryable")
	s.state.storage.blocked = false
	await drive([[12,"J"]])
	check(s.state.has(FOUND) and s.state.value.receipts.has(FOUND) and not host.crossing,"discovery before crossing")
	await drive([[1,"F"]])
	if not await arrive("P04",1000): return
	stale_slot(true)
	var revision: int = host.active.state.value.receipts[FOUND].revision
	for x in [1047.9,952.1,1000.0,1047.5]:
		if not await descend(x): return
		await drive([[6,"E"]])
		check(host.active.state.value.receipts[FOUND].revision==revision and
			not host.active.state.value.receipts.has(EQUIPMENT) and not host.active.room.physical_action(MONEY).opened(),"empty-handed turn")
		if not await climb(8 if x>1047.8 else (15 if x>1040 else 4)): return

func rush_valley() -> void:
	# In the empty-handed slot try simply running through the low throat.
	if not await descend(): return
	await stand(Vector2(350,636))
	var s := host.active
	var hp := s.controller.actor_resources.health.current
	await drive([[98,"R"],[9,""]])
	print("blind run ",s.player.position," HP=",hp," -> ",s.controller.actor_resources.health.current)
	check(s.controller.actor_resources.health.current<hp and not s.room.physical_action(MONEY).opened(),"charger stops blind run")

func run() -> void:
	await challenges()
	await seams()
	if not failures: await rush_valley()
	await rewards(false)
	await rewards(true)
	await close()
	for slot: String in slots.values():
		for suffix in ["",".backup",".tmp"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://plains_m13_%s.json%s"%[slot,suffix]))
	print("P17 checks=",checks," failures=",failures)
	quit(1 if failures else 0)

func balance() -> void:
	# The two route slots bypass the charger, so the only income here is the chest.
	var ledger := host.active.services.ledger()
	for unit: Dictionary in ledger.drops.values():
		check(unit.source=="chest:P17/scatter22_P17" and unit.amount==1,"one-coin denomination and identity")
	print("P17 wallet=",ledger.gold," outstanding=",ledger.drops.size()," G02=",ledger.owned.get("G02",0))
	check(ledger.gold+ledger.drops.size()==7,"all seven accounted for")

func stand(at: Vector2) -> void:
	host.active.player.reset_at(at)
	await frames(5)
	check(host.active.player.grounded_contact() and host.active.player.position.distance_to(at)<1,"stand at "+str(at))

func equipment() -> void:
	var s := host.active
	var gold: int = s.services.ledger().gold
	var marker: Node2D = s.content_sites.markers[EQUIPMENT]
	check(marker.visible and s.content_sites.near(EQUIPMENT) and not s.services.ledger().owned.has("G02"),"visible equipment, no auto claim")
	s.state.storage.blocked = true
	check(not s.content_sites.claim(EQUIPMENT,s.state.revision) and marker.visible and not s.acquisition.active and
		not s.state.value.receipts.has(EQUIPMENT) and not s.services.ledger().owned.has("G02"),"equipment refusal")
	s.state.storage.blocked = false
	await drive([[3,"E"]])
	check(not marker.visible and s.acquisition.active and s.state.value.receipts.has(EQUIPMENT) and
		s.services.ledger().owned.get("G02")==1 and "G02" not in s.services.ledger().equipped,"grant, do not equip")
	if s.acquisition.active: await s.acquisition.finished
	await drive([[3,"E"]])
	check(s.controller.active and not s.acquisition.active and s.services.ledger().gold==gold and
		s.services.ledger().owned.get("G02")==1,"one equipment grant, same wallet")

func chest() -> void:
	var s := host.active
	var box := s.room.physical_action(MONEY) as WorldCoinChest
	check(box.amount==7 and not box.opened() and s.player.grounded_contact() and
		s.player.position.distance_to(box.position)<42,"stand by the chest")
	s.state.storage.blocked = true
	await drive([[3,"E"]])
	check(not box.opened() and not s.services.ledger().gold and s.services.ledger().drops.is_empty(),"chest refused")
	s.state.storage.blocked = false
	await drive([[3,"E"]])
	check(box.opened() and not s.services.ledger().gold and s.services.ledger().drops.size()==7,"chest issued")
	balance()
	s.state.storage.blocked = true
	await frames(115)
	var ready := false
	for id in s.services.ledger().drops:
		if s.room.loot.can_collect(id): ready = true
	check(ready and not s.services.ledger().gold and s.services.ledger().drops.size()==7,"pickup refused")
	s.state.storage.blocked = false
	await frames(4)
	balance()
	check(s.services.ledger().gold>0 and s.services.ledger().gold<7,"partial purse")

func stale_slot(cached: bool) -> void:
	var stale := host.active.state.candidate()
	var campaign := WorldRoomDocument.read("res://rooms/world/P17.json")
	var original := WorldRoomDocument.save_identity(campaign,host.catalog.bundle_sha256)
	if cached: stale.visited_states.P17.content_version = original
	else: stale.content_version = original
	check(host._check_saved_rooms(stale)=="room_content_save_version_mismatch","reject campaign layout")
	if cached: stale.visited_states.P17.content_version = NICHE_V1
	else: stale.content_version = NICHE_V1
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
	if cached:
		# P04 itself is unchanged. A save without the old niche remains valid.
		stale.visited_states.erase("P17")
		check(storage.commit(stale,2),"write unaffected P04")
		response = probe.startup_destination()
		print("P04 without P17 ",response)
		check(response.ok and response.room=="P04","accept unaffected road")
	probe.free()

func walk_to(x: float) -> void:
	var s := host.active
	var distance := x-s.player.position.x
	var count := roundi(absf(distance)*60/s.player.tuning.ground_speed)
	if count: await drive([[count,"R" if distance>0 else "L"],[5,""]])

func floor_at(y: float,label: String) -> bool:
	var s := host.active
	var enemy: EnemyActor = s.room.enemies[SCOUT]
	print(label," ",s.player.position," HP=",s.controller.actor_resources.health.current,
		" scout=",enemy.motor.position," ",enemy.attack_behavior.state," ",enemy.health.current)
	return check(s.player.grounded_contact() and absf(s.player.position.y-y)<1,label)

func lip() -> bool:
	await drive([[140,"R"],[8,""]])
	var s := host.active
	var center := s.camera.get_screen_center_position()
	var view := Rect2(center-Vector2(400,225),Vector2(800,450))
	print("camera at split ",center)
	check(is_equal_approx(s.camera.zoom.x,1.6) and view.has_point(Vector2(1436,464)) and
		view.has_point(Vector2(1200,462)) and view.end.x<1610,"split and gear visible before eaves")
	return floor_at(300,"long bank")

func upper() -> bool:
	var s := host.active
	await drive([[12,"RJ"],[9,"RF",-1,0],[26,"R"],[20,""]])
	if not floor_at(300,"recoil across"): return false
	await walk_to(1436)
	await drive([[4,"E"]])
	if not check(not s.content_sites.near(EQUIPMENT) and not s.state.value.receipts.has(EQUIPMENT),"no through-floor grant"): return false
	await walk_to(1656)
	await drive([[37,""]])
	if not floor_at(464,"outer landing"): return false
	await walk_to(1436)
	await equipment()
	await walk_to(1656)
	await drive([[9,"J"],[9,"F",0.22,1],[28,"L"],[15,""]])
	if not floor_at(300,"rise over right edge"): return false
	await walk_to(1390)
	await drive([[14,"LJ"],[9,"LF",1,0],[23,"L"],[14,""]])
	return floor_at(300,"cross back") and check(s.player.position.x<1110,"back west")

func lure(right: bool) -> bool:
	var s := host.active
	var enemy: EnemyActor = s.room.enemies[SCOUT]
	var wall := 904 if right else 280
	for tick in 420:
		var x := enemy.motor.position.x
		if x<279 or x>905: return check(false,"charger left basin")
		if absf(x-wall)<2 and enemy.attack_behavior.state==&"recovery":
			print("turn at ",x," while standing ",s.player.position," after ",tick)
			return true
		await physics_frame
	return check(false,"no turn at "+str(wall))

func lower(issued: bool) -> bool:
	var s := host.active
	var hp := s.controller.actor_resources.health.current
	await walk_to(1158)
	await drive([[52,""]])
	if not floor_at(582,"down cleft"): return false
	await walk_to(952)
	if not await lure(true): return false
	await drive([[10,"LJ"],[155,"L"],[8,"LJ"],[25,"L"],[12,""]])
	if not floor_at(568,"clear beast to chest"): return false
	await walk_to(165)
	if not issued: await chest()
	if issued or s.state.value.receipts.has(EQUIPMENT):
		await walk_to(132)
		await gather()
	await walk_to(268)
	if not await lure(false): return false
	await drive([[8,"RJ"],[132,"R"],[13,"RJ"],[52,"R"],[15,""]])
	if not floor_at(582,"over beast on return"): return false
	check(s.controller.actor_resources.health.current==hp and not s.room.enemies[SCOUT].health.terminal,"out and back without damage")
	await walk_to(1152)
	await drive([[10,"J"],[9,"F"],[19,"R"],[23,""]])
	if not floor_at(444,"half step from valley"): return false
	await drive([[16,"LJ"],[9,"LF",0.7,0.5],[23,"L"],[21,""]])
	return floor_at(300,"up to long bank")

func home() -> bool:
	await walk_to(825)
	await drive([[6,"LJ"],[39,"L"],[7,""]])
	if not floor_at(266,"below well"): return false
	await walk_to(628)
	await drive([[9,"J"],[9,"F"],[32,"L"],[23,""]])
	if not floor_at(150,"well shelf"): return false
	await walk_to(475)
	return await climb()

func gather() -> void:
	await drive([[15,"L"],[31,"R"],[16,"L"],[3,"E"]])
	balance()
	var s := host.active
	check(s.services.ledger().gold==7 and s.services.ledger().drops.is_empty(),"seven collected")
	var count := 0
	for id: String in s.state.value.receipts:
		if id.begins_with("income:pickup:drop_chest:P17/scatter22_P17"): count+=1
	check(count==7,"seven unique pickups")

func rewards(gear_first: bool) -> void:
	var slot := "equipment" if gear_first else "coins"
	print("first reward ",slot)
	await open(slot)
	var s := host.active
	var hp := s.controller.actor_resources.health.current
	if not await lip(): return
	if gear_first:
		if not await upper(): return
		check(not s.room.physical_action(MONEY).opened() and not s.services.ledger().gold,"equipment only")
	else:
		if not await lower(false): return
		check(not s.state.value.receipts.has(EQUIPMENT) and not s.services.ledger().drops.is_empty(),"partial purse only")
	var left: Array = s.services.ledger().drops.keys()
	left.sort()
	if not await home(): return
	await open(slot)
	if not check(host.active.room.room_id=="P04","resume on the road") or not await descend(): return
	s = host.active
	var restored: Array = s.services.ledger().drops.keys()
	print("resume ",slot," chest=",s.room.physical_action(MONEY).opened()," outstanding=",restored.size()," G02=",s.services.ledger().owned.get("G02",0))
	restored.sort()
	check(left==restored and s.room.physical_action(MONEY).opened()!=gear_first and
		s.content_sites.markers[EQUIPMENT].visible!=gear_first,"independent rights and pending coins restored")
	if not await lip(): return
	if not gear_first and not await upper(): return
	if not await lower(not gear_first): return
	if not await home() or not await descend(): return
	await open(slot)
	s = host.active
	check(s.room.room_id=="P17" and not s.content_sites.markers[EQUIPMENT].visible and s.room.physical_action(MONEY).opened()
		and s.services.ledger().owned.get("G02")==1 and s.services.ledger().gold==7 and s.controller.actor_resources.health.current==hp,"both restored unharmed")

func challenges() -> void:
	await open("scout")
	await stand(Vector2(1110,300))
	await drive([[50,"RJ"],[15,""]])
	if not floor_at(444,"ordinary jump misses short bank"): return
	await walk_to(1280)
	await drive([[16,"RJ"],[9,"RF",-0.7,0.5],[17,"R"],[20,""]])
	if not floor_at(300,"onto right bank from half step"): return
	await walk_to(1350)
	await drive([[43,"LJ"],[25,""]])
	if not floor_at(582,"ordinary jump misses long bank"): return
	var s := host.active
	var enemy: EnemyActor = s.room.enemies[SCOUT]
	await walk_to(911)
	if not await lure(true): return
	for _shot in 4:
		await drive([[20,"F"]])
		print("fire from lip ",s.player.position," scout=",enemy.motor.position," hp=",enemy.health.current)
		if enemy.health.terminal: break
		if not await lure(true): return
	if not check(enemy.health.terminal,"normal pistol defeats charger"): return
	await drive([[14,"L"],[23,""]])
	var ledger := s.services.ledger()
	var combat := 0
	for key: String in s.state.value.receipts:
		if key.begins_with("income:pickup:drop_enemy:P17/valley_scout:cycle:"):
			print("charger receipt ",key," wallet=",ledger.gold)
			combat += 1
	check(combat==1 and ledger.gold==5 and not s.room.physical_action(MONEY).opened(),"combat purse separate")
	await stand(Vector2(475,150))
	if not await climb(): return
	await open("scout")
	if not await descend(): return
	s = host.active
	check(s.room.enemies[SCOUT].health.terminal and s.services.ledger().gold==5,"defeat persisted")
	await stand(Vector2(132,568))
	await drive([[50,"E"],[15,"L"],[31,"R"],[16,"L"],[6,"E"]])
	print("combat plus cache ",s.services.ledger().gold)
	check(s.room.physical_action(MONEY).opened() and s.services.ledger().gold==12 and
		s.services.ledger().drops.is_empty(),"five combat and seven chest coins")
