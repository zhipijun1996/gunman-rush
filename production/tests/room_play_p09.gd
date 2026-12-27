extends SceneTree
## Local positioning probes. No flags, motion tuning or equipment overrides.
const Stage = preload("res://game/room_play/stage/host.gd")
const Replay = preload("res://game/room_play/replay.gd")
const Approach = preload("res://game/room_play/stage/p09.gd")
var host: Stage
var s: OrdinaryRoomSession
var wheel: WorldOrbitDrive
var feed: Approach.Feed
var failures := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label," at ",s.player.position," clock=",wheel.motion_clock," ",host.last_error)

func frames(n: int) -> void:
	for i in n: await physics_frame

func drive(commands: Array) -> void:
	var replay := Replay.new()
	replay.commands = commands
	while replay.segment < commands.size()-1 or replay.remaining:
		replay.drive(s.controller.router,s.controller.active and not paused)
		await physics_frame

func stand(at: Vector2) -> void:
	s.player.reset_at(at)
	await frames(6)
	check(s.player.grounded_contact() and s.player.position.distance_to(at)<1,"stood "+str(at))

func run() -> void:
	host = Stage.new()
	host.scripted = true
	host.start_room = "P09"
	root.add_child(host)
	if not host.active:
		printerr("Failed to open P09 ",host.last_error)
		quit(1)
		return
	s = host.active
	wheel = s.room.element_runtime.nodes["wheel/drive"]
	feed = s.get_node("Feed")
	await frames(8)
	print("P09 entry ",s.player.position," flags=",s.state.value.flags)
	check(s.player.grounded_contact() and absf(s.player.position.y-756)<1,"d220 grounded")
	check(s.room.enemies.is_empty() and wheel.carriers.size()==8,"wheel, no combat")
	await climb()
	await delivery()
	await board()
	await ride()
	await s.audio_service.shutdown()
	host.free()
	await physics_frame
	print("P09 checks=",checks," failures=",failures)
	quit(1 if failures else 0)

func climb() -> void:
	await stand(Vector2(412,1444))
	await drive([[10,"L"],[10,"LJ"],[14,"LF"],[24,""]])
	print("lip1 ",s.player.position)
	check(absf(s.player.position.y-1310)<1,"lower lip")
	await drive([[3,"R"],[12,"RJ"],[25,"RF"],[18,""]])
	print("lip2 ",s.player.position)
	check(absf(s.player.position.y-1182)<1,"upper lip")
	await drive([[94,"R"],[8,""]])
	check(absf(s.player.position.y-1182)<1 and s.player.position.x>800,"flush grass")

func delivery() -> void:
	var events := []
	feed.sent.connect(func(): events.append("sent"))
	feed.landed.connect(func(): events.append("landed"))
	feed.delivered.connect(func(): events.append("delivered"))
	await stand(Vector2(770,566))
	await drive([[14,"RJ"],[34,"RF",-1,0],[3,""]])
	print("skip ",s.player.position," ",events)
	check(events.is_empty() and feed.bale.collision_layer==0,"skip plate")
	await stand(Vector2(670,566))
	await drive([[40,"R"],[2,""]])
	print("on plate ",s.player.position," ",events)
	check(feed.plate.committed_outputs().occupied and events==["sent"],"accepted plate")
	var time := feed.elapsed
	host.select(true)
	paused = true
	await frames(5)
	paused = false
	host.select(false)
	check(feed.elapsed==time,"pause and F6")
	await drive([[42,"R"],[1,""]])
	check(not feed.plate.committed_outputs().occupied and not feed.arrived and feed.bale.collision_layer==0,"continues after release")
	# Time a real upward pass through the new deck at its enabling frame.
	await stand(Vector2(1380,1126))
	await frames(56-roundi(feed.elapsed*60))
	await drive([[10,"J"],[3,"F"]])
	print("emerge ",s.player.position," ",feed.elapsed)
	check(feed.arrived and s.player.position.y>944 and s.player.velocity.y<0,"enabling under rider")
	await frames(33)
	check(WorldHazardGeometry.supported(s.player,feed.bale),"one-way recovery on emergence")
	await drive([[18,"D"]])
	check(s.player.position.y>1010,"drop through bale")
	print("delivered ",feed.center," ",events)
	check(feed.arrived and feed.bale.collision_layer==1 and events==["sent","landed","delivered"],"single delivery")
	await stand(Vector2(900,566))
	check(events.size()==3,"no repeat")
	await stand(Vector2(1380,1126))
	await drive([[10,"J"],[1,"F"],[42,""]])
	print("bale ",s.player.position)
	check(absf(s.player.position.y-944)<1 and WorldHazardGeometry.supported(s.player,feed.bale),"step to bale")
	await drive([[10,"RJ"],[17,"RF"],[32,""]])
	print("quay ",s.player.position)
	check(absf(s.player.position.y-756)<1,"bale to quay")

func board() -> void:
	for attempt in 2:
		await stand(Vector2(892,1182))
		await frames(posmod(81-roundi(wheel.motion_clock*60),120))
		await drive([[10,"J"],[1,"F"],[36,""]])
		var caught := false
		for deck in wheel.carriers:
			if deck.carries_player(): caught = true
		print("bottom ride ",attempt," ",s.player.position," t=",wheel.motion_clock)
		check(caught,"through from below and carried")
		if attempt == 0:
			await drive([[19,"D"],[10,""]])
			check(absf(s.player.position.y-1182)<1,"wheel drop")
		else:
			var before := s.player.position
			await drive([[10,"J"]])
			check(absf(before.x-s.player.position.x)<5 and before.y-s.player.position.y>60,"detach on jump")
			await drive([[28,""]])

func ride() -> void:
	await stand(Vector2(1700,756))
	var clock := wheel.motion_clock
	await frames(960)
	check(absf(wheel.motion_clock-clock-16)<.02,"loaded room free orbit")
	for deck: WorldMovingPlatform in wheel.carriers:
		if deck != wheel.carriers[0] and "--all" not in OS.get_cmdline_user_args(): break
		for offset: int in [0,-79,79]:
			s.player.reset_at(deck.position+Vector2(offset,-26))
			await frames(15)
			clock = wheel.motion_clock
			var before := s.player.position
			await frames(960)
			print(deck.element_id," x=",offset," ",before," -> ",s.player.position," period=",wheel.motion_clock-clock)
			check(absf(wheel.motion_clock-clock-16)<.02 and deck.carries_player() and before.distance_to(s.player.position)<2,"full ride "+deck.element_id+" "+str(offset))
