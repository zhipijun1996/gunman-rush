extends SceneTree
## Test real doors and the ordinary ledger. The non-walk seam probes use
## fixed starting positions. The ridge approach and ascent never reposition.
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

func start(edge: String, wall: bool, slot := "", memory: Stage.Retry = null) -> bool:
	h = Stage.new()
	h.start_room = "P13"
	h.start_edge = edge
	h.wall_climb = wall
	h.slot = slot
	h.storage = memory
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

func cross(edge: String, dest: String, kind: String, wall: bool) -> bool:
	var from := h.active.room.room_id
	var gate: Dictionary = h.active_doc.exits[edge]
	var dir := "R" if gate.direction[0]>0 else "L"
	var sign_x := int(gate.direction[0])
	var attempts := h.passage_attempts
	var hp := h.active.controller.actor_resources.health.current
	if kind in ["jump","recoil"]:
		h.active.player.reset_at(FixedWorldProvider.point(gate.spawn))
		await drive([[5,""]])
	elif kind == "lintel":
		h.active.player.reset_at(Vector2(gate.point[0]-sign_x*17,gate.span[0]+19))
	var keys := dir
	if kind=="jump": keys+="J"
	if kind=="recoil": keys+="F"
	var replay := Replay.new()
	replay.commands = [[48,keys,-sign_x,0]]
	for i in 48:
		replay.drive(h.active.controller.router,h.active.controller.active)
		await physics_frame
		if h.crossing: break
	for i in 130:
		if not h.crossing: break
		await physics_frame
	var label := str(from,">",dest," ",edge," ",kind)
	print(label," -> ",h.active.room.room_id," ",h.active.player.position," hp=",
		h.active.controller.actor_resources.health.current," error=",h.last_error)
	if h.active.room.room_id!=dest:
		check(false,label)
		return false
	check(h.active.state.value.entry==edge and h.passage_attempts==attempts+1 and
		h.last_error.is_empty() and not h.crossing,label+" motion")
	var target: Dictionary = h.active_doc.exits[edge]
	check(absf(h.active.player.position.y-target.spawn[1])<1 and h.active.player.grounded_contact(),
		label+" support")
	check(h.active.state.has("W")==wall and h.active.controller.traversal.wall_enabled==wall,label+" access")
	check(h.active.controller.actor_resources.health.current==hp,label+" safe handoff")
	return true

func seams() -> void:
	for edge in ["d018","d017"]:
		var dest := "P14" if edge=="d018" else "P03"
		var wall: bool = edge=="d017"
		if not await start(edge,wall): return
		for kind in ["walk","jump","recoil","lintel"]:
			if not await cross(edge,dest,kind,wall): break
			h.select(true)
			if not await cross(edge,"P13",kind,wall): break
			h.select(false)
		if h.active.room.room_id=="P13":
			var retry := h.retry_memory()
			check(retry!=null,"return memory")
			if retry:
				await stop()
				if not await start("d019",false,"",retry): return
				check(h.active.room.room_id=="P13" and h.active.state.value.entry==edge and
					h.active.state.has("W")==wall,"retry same visit")
		await stop()

func persistence() -> void:
	var slot := "basket_%d_%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	if not await start("d017",true,slot): return
	var filename := h.active.state.storage.path
	h.active.state.storage.blocked = true
	await drive([[24,"L"],[55,""]])
	check(h.active.room.room_id=="P13" and h.last_error=="room_transition_save_failed"
		and h.active.controller.active,"blocked commit, rollback")
	h.active.state.storage.blocked = false
	await cross("d017","P03","walk",false)
	await stop()
	if not await start("d018",true,slot): return
	check(h.active.room.room_id=="P03" and not h.active.state.has("W"),"named P03")
	await cross("d017","P13","walk",false)
	await stop()
	for suffix in ["",".tmp",".backup"]:
		if FileAccess.file_exists(filename+suffix): DirAccess.remove_absolute(filename+suffix)

func fork() -> void:
	if not await start("d018",false): return
	var s := h.active
	var review: Dictionary = s.content_context.enemy_budget_review
	check(review.count_delta==0 and review.coin_delta==0 and
		s.content_enemy_gold=={"turning_scout":5,"grass_grub":3,"deep_grub":3},"original enemy profiles")
	check(h.active_doc.exits==WorldRoomDocument.read("res://rooms/world/P13.json").exits,"original doors")
	await drive([[52,"L"]])
	check(s.room.enemies.turning_scout.attack_behavior.state==&"attack","scout charges")
	await drive([[26,"LJ"],[119,"L"]])
	step_at(744,"last step")
	var bottom := s.camera.get_screen_center_position().y+225
	print("basket clearance ",bottom-893)
	check(s.player.position.x>792 and bottom>925,"basket visible before takeoff")
	await drive([[43,"L"],[12,""]])
	step_at(893,"caught by basket")
	check(s.controller.actor_resources.health.current==5,"clear scout")
	await stop()

func climb() -> void:
	if not await start("d019",false): return
	step_at(2060,"d019")
	await drive([[10,"LJ"],[24,"LF"],[20,""]])
	step_at(1868,"west rock")
	await drive([[11,"RJ"],[25,"RF"],[20,""]])
	step_at(1674,"east rock")
	await drive([[10,"J"],[59,"LF"],[10,""]])
	step_at(1482,"lawn")
	await drive([[10,"J"],[38,"LF"],[12,""]])
	step_at(1288,"west lip")
	await drive([[38,"L"],[10,"J"],[25,"LF"],[23,""]])
	step_at(1090,"west shoulder")
	await drive([[10,"RJ"],[41,"RF"],[17,""]])
	step_at(893,"basket")
	await drive([[36,"R"],[10,"J"],[35,"LF"],[18,""]])
	step_at(750,"ridge")
	check(not h.active.controller.traversal.wall_enabled and h.active.controller.actor_resources.health.current==5
		and h.active.services.ledger().gold==0,"no W or required fight")
	await stop()

func run() -> void:
	RenderingServer.render_loop_enabled = false
	await fork()
	await climb()
	await persistence()
	await seams()
	print("P13 checks=",count," failures=",failures)
	quit(int(failures>0))
