extends SceneTree
## Continuous no-W ascent and real transfers. The seam tolerances, individual
## combat perches and lower exit use isolated starting positions.
const Stage = preload("res://game/room_play/stage/host.gd")
const Replay = preload("res://game/room_play/replay.gd")
var h: Stage
var count := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, item: String) -> void:
	count += 1
	if not ok:
		failures += 1
		printerr("FAIL ",item," ",h.active.room.room_id," ",h.active.player.position," ",h.last_error)

func drive(commands: Array) -> void:
	var replay := Replay.new()
	replay.commands = commands
	while replay.segment < commands.size()-1 or replay.remaining:
		replay.drive(h.active.controller.router,h.active.controller.active and not paused)
		await physics_frame

func start(edge: String, slot := "") -> bool:
	h = Stage.new()
	h.start_room = "P15"
	h.start_edge = edge
	h.slot = slot
	h.scripted = true
	root.add_child(h)
	if not h.active:
		printerr("start failed ",h.last_error)
		quit(1)
		return false
	await drive([[8,""]])
	return true

func stop() -> void:
	await h.active.audio_service.shutdown()
	h.free()
	await physics_frame

func step_at(y: float, label: String) -> void:
	print(label," ",h.active.player.position," hp=",h.active.controller.actor_resources.health.current)
	check(h.active.player.grounded_contact() and absf(h.active.player.position.y+18-y)<1,label)

func passage(id: String, x: float) -> bool:
	for tick in 170:
		if not h.crossing and h.active.room.room_id==id: break
		await physics_frame
	print("enter ",id," expected ",x," actual ",h.entry_trace.front() if h.entry_trace else null,
		" landed ",h.active.player.position," error ",h.last_error)
	check(h.active.room.room_id==id and h.last_error=="" and not h.crossing,"enter "+id)
	if h.active.room.room_id!=id: return false
	check(not h.entry_trace.is_empty() and absf(h.entry_trace.front().x-x)<.25,"offset "+id)
	step_at(2060 if id=="P13" else 78,"grounded "+id)
	return true

func seams() -> void:
	if not await start("d019"): return
	h.select(true)
	for x: float in [700,652.1,737.9,674,726]:
		h.active.player.reset_at(Vector2(x,60))
		await drive([[5,""]])
		await drive([[2,"J"],[3,"F"]] if x!=700 else [[8,"J"]])
		if not await passage("P13",x+150): break
		h.active.player.reset_at(Vector2(x+150,2110))
		h.active.player.normal_velocity = Vector2.DOWN*650
		if not await passage("P15",x): break
	if h.active.room.room_id=="P15":
		for x: float in [648,741]:
			h.active.player.reset_at(Vector2(x,60))
			await drive([[6,""],[8,"J"],[28,""]])
			step_at(78,"shoulder stops an off-centre jump")
	await stop()

func ascent() -> void:
	if not await start("d225"): return
	step_at(928,"d225 start")
	await drive([[10,"J"],[27,"LF"],[18,""]])
	step_at(786,"left lip")
	await drive([[6,"R"],[26,"RJ"],[18,"R"],[7,""]])
	step_at(668,"lower stair")
	await drive([[26,"RJ"],[15,"R"],[7,""]])
	step_at(577,"middle stair")
	await drive([[20,"RJ"],[2,"R"],[28,""]])
	step_at(458,"upper stair")
	await drive([[10,"J"],[35,"LF"],[14,""]])
	step_at(270,"return to turf")
	await drive([[15,"L"],[29,"LF",-1,0],[29,"LF",-1,0],[78,"L"],[8,""]])
	step_at(270,"upper approach")
	await drive([[10,"J"],[24,"LF"],[20,""]])
	step_at(78,"upper lip")
	check(h.active.controller.actor_resources.health.current==5 and h.active.services.ledger().gold==3,
		"clean rise with one patrol")
	var x := h.active.player.position.x
	await drive([[8,"J"]])
	if await passage("P13",x+150):
		check(not h.active.controller.traversal.wall_enabled and h.active.services.ledger().gold==3,
			"return unassisted with coins")
		await drive([[20,"L"],[8,""]])
		if await passage("P15",h.active.player.position.x-150):
			check(h.active.room.enemies.turf_grub.health.terminal,"same visit keeps kill")
	await stop()

func stand(x: float, y: float) -> void:
	h.active.player.reset_at(Vector2(x,y))
	await drive([[6,""]])
	step_at(y+18,"probe start")

func purse(gold: int, drops: int, label: String) -> void:
	var ledger := h.active.services.ledger()
	print(label," wallet=",ledger.gold," pending=",ledger.drops.size())
	check(ledger.gold==gold and ledger.drops.size()==drops,label)

func combat() -> void:
	var slot := "canopy_%d_%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	if not await start("d019",slot): return
	var s := h.active
	var filename := s.state.storage.path
	var review: Dictionary = s.content_context.enemy_budget_review
	check(review.count_delta==3 and review.coin_delta==9 and
		s.content_enemy_gold=={"turf_grub":3,"cap_grub":3,"hollow_grub":3},"three patrols")
	check(h.active_doc.exits==WorldRoomDocument.read("res://rooms/world/P15.json").exits,"original mouths")
	await drive([[34,"R"],[29,"RF",1,0],[29,"RF",1,0],[75,"R"]])
	step_at(270,"turf tip")
	purse(3,0,"turf")
	var bottom := s.camera.get_screen_center_position().y+225
	print("view extends below step by ",bottom-458)
	check(s.player.position.x<1190 and bottom>=477,"see stair before leaving turf")
	await drive([[26,"R"],[16,""]])
	step_at(458,"run off turf")
	await stand(1596,327)
	await drive([[29,"RF",1,.395],[29,"RF",1,.395]])
	purse(3,3,"distant east kill")
	await stop()
	if not await start("d019",slot): return
	purse(3,3,"restored pending")
	await stand(1610,327)
	await drive([[16,"RJ"],[56,"R"],[35,"L"]])
	step_at(444,"east cap")
	purse(6,0,"east sweep")
	await stand(351,568)
	await drive([[22,"F",-1,0]])
	await stand(351,568)
	await drive([[22,"F",-1,0]])
	purse(6,3,"west kill")
	await stand(352,568)
	await drive([[46,"L"],[25,""]])
	purse(9,0,"west sweep")
	var receipts: Array = h.active.state.value.receipts.keys()
	check(receipts.filter(func(k):return k.begins_with("income:enemy:P15/")).size()==3 and
		receipts.filter(func(k):return k.begins_with("income:pickup:")).size()==9,"ledger receipts")
	await stop()
	if not await start("d019",slot): return
	purse(9,0,"reloaded")
	for enemy: EnemyActor in h.active.room.enemies.values():
		check(enemy.health.terminal,"defeat restored")
	await stop()
	for suffix in ["",".backup",".tmp"]:
		if FileAccess.file_exists(filename+suffix): DirAccess.remove_absolute(filename+suffix)

func boundary() -> void:
	if not await start("d225"): return
	var edges := []
	h.boundary.connect(func(edge): edges.append(edge))
	await stand(1045,650)
	var touched := false
	for tick in 80:
		await drive([[1,"L"]])
		if h.active.player.grounded_contact() and absf(h.active.player.position.y-910)<1:
			touched = true
		if not edges.is_empty(): break
	print("lower lip touched=",touched," edges=",edges)
	check(touched and edges==["d225"] and h.active.room.room_id=="P15","bottom boundary")
	await stop()

func run() -> void:
	RenderingServer.render_loop_enabled = false
	await ascent()
	await combat()
	await boundary()
	await seams()
	print("P15 checks=",count," failures=",failures)
	quit(int(failures>0))
