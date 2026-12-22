extends SceneTree
## --fixed-fps 60. Fixtures stage an approach (including the worst sampled
## recoil overshoot). The motor crosses the plane and the host receives it.
const Stage = preload("res://game/room_play/stage/host.gd")
var host: Stage
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label," ",host.last_error)
	return ok

func ticks(count: int) -> void:
	for i in count: await physics_frame

func boot(id: String, entry: String) -> void:
	host = Stage.new()
	host.start_room = id
	host.start_edge = entry
	host.scripted = true
	root.add_child(host)
	await ticks(6)
	check(host.last_error.is_empty() and host.active!=null,"boot "+id)

func close() -> void:
	if host.active: await host.active.audio_service.shutdown()
	host.free()
	await ticks(2)

func arrive(id: String, edge: String, y: float, refused := false) -> bool:
	var old := host.active
	var before := host.passage_attempts
	var switches := 0
	for i in 180:
		await physics_frame
		if before==host.passage_attempts: continue
		if not host.crossing: break
		if switches<2:
			host.select(not host.geometry)
			switches+=1
	var s := host.active
	print(edge, " -> ",s.room.room_id," ",s.player.position," ",host.last_error)
	if not check(before+1==host.passage_attempts and not host.crossing and not host.curtain.visible
		and s.controller.active and s.player.is_on_floor() and absf(s.player.position.y-y)<2 and
		switches==2 and s.camera.is_current(), "stable crossing "+edge): return false
	if refused:
		return check(s==old and s.lifetime.active and host.last_error=="room_transition_save_failed","failed write retains source")
	return check(s!=old and s.room.room_id==id and s.state.value.entry==edge and host.last_error.is_empty(), "received "+id)

func drains() -> void:
	await boot("P02","p19")
	for x: float in [564.25,600.0,635.75]:
		host.active.player.reset_at(Vector2(1000+x,1409))
		host.active.player.normal_velocity = Vector2.DOWN*650
		if not await arrive("P19","d330",82): break
		check(absf(host.entry_trace[0].x-x)<.1,"preserve offset on descent")
		host.active.controller.router.request_action(&"jump")
		if not await arrive("P02","d330",1348): break
		check(absf(host.entry_trace[0].x-x-1000)<.1,"preserve offset on ordinary jump")
	await close()

func mill() -> void:
	await boot("P05","top")
	for x: float in [776.5,778.0,780.25,845.0,900.0,905.75]:
		host.active.player.reset_at(Vector2(x,.25))
		host.active.player.start_shot_burst(Vector2.UP)
		if not await arrive("P06","d005",1638): break
		check(absf(host.entry_trace[0].y-1700)<.01,"grate clearance after fast recoil")
		host.active.player.reset_at(Vector2(x,1699))
		host.active.player.normal_velocity=Vector2.DOWN*650
		if not await arrive("P05","d005",136): break
		check(absf(host.entry_trace[0].x-x)<.1,"preserve offset before steering")
	await close()

func road() -> void:
	await boot("P01","right")
	var owner := host.active
	var rev := owner.state.revision
	var version: String = owner.state.value.content_version
	# RoomMemory accepts all commits, so replace it with a blocked file service.
	var file := Stage.Profile.new()
	file.configure_plains("blocked_%d"%OS.get_process_id())
	file.blocked = true
	owner.state.storage = file
	owner.controller.router.set_move_axis(1)
	if not await arrive("P01","d001",918,true): return
	check(owner.state.revision==rev and owner.state.value.content_version==version and file.content_version==version,
		"failed crossing left revision and save identity intact")
	owner.state.storage = OrdinaryRoomSession.RoomMemory.new()
	owner.controller.router.set_move_axis(1)
	if not await arrive("P02","d001",677.7655): return
	host.active.controller.router.set_move_axis(-1)
	if not await arrive("P01","d001",918): return
	host.active.controller.router.set_move_axis(1)
	if not await arrive("P02","d001",677.7655): return
	host.active.player.reset_at(FixedWorldProvider.point(host.active_doc.exits.d002.spawn))
	host.active.controller.router.set_move_axis(1)
	if not await arrive("P03","d002",2260): return
	host.active.controller.router.set_move_axis(-1)
	await arrive("P02","d002",719.7655)

func run() -> void:
	await road()
	await close()
	await drains()
	await mill()
	print("LINKED SEAMS checks=",checks," failures=",failures)
	quit(int(failures>0))
