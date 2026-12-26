extends SceneTree
## Run at 60 Hz. Only dedicated approach fixtures use reset_at. All jumps,
## drops, interactions and passage crossings use the actor and stage.
const Stage = preload("res://game/room_play/stage/host.gd")
const Replay = preload("res://game/room_play/replay.gd")
const Mill = preload("res://game/room_play/stage/p10.gd")
var host: Stage
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label," ",host.last_error," ",host.active.player.position if host.active else "")
	return ok

func boot(entry := "d012",slot := "") -> void:
	host = Stage.new()
	host.start_room = "P10"
	host.start_edge = entry
	host.slot = slot
	host.scripted = true
	root.add_child(host)
	if not check(host.active != null,"open "+entry):
		quit(1)
		return
	await drive([[6,""]])

func close() -> void:
	await host.active.audio_service.shutdown()
	host.free()
	await physics_frame

func drive(rows: Array) -> void:
	var input := Replay.new()
	input.commands = rows
	while true:
		input.drive(host.active.controller.router,host.active.controller.active and not paused)
		await physics_frame
		if input.segment == rows.size()-1 and not input.remaining: break

func grounded(feet: float) -> bool:
	var p := host.active.player
	return p.grounded_contact() and absf(p.position.y+18-feet)<1

func stand(x: float, feet: float) -> void:
	host.active.player.reset_at(Vector2(x,feet-18))
	await drive([[5,""]])
	check(grounded(feet),"stand at "+str(Vector2(x,feet)))

func plates() -> void:
	await boot()
	var s := host.active
	var rig: Mill = s.get_node("P10Rig")
	check(grounded(2018) and not s.state.has("H") and s.state.has("gun"),"east reception")
	check(s.room.element_runtime.nodes.values().filter(func(n): return n is GrappleAnchor).size()==5 and s.room.spike_strips.size()==8,"hooks and thorns installed")
	check(rig.drive.carriers.size()==2 and rig.d==0 and not rig.claimed,"initial balance")
	await drive([[125,"L"],[44,"LJ"],[10,""]])
	check(grounded(2100) and rig.rider==1 and rig.d==0,"east plate holds before loading")
	await drive([[48,""]])
	# A physics_frame signal precedes CharacterBody motion. Compare the
	# visible feet and support plane after that same step has been solved.
	await process_frame
	check(rig.d>78 and rig.d<112 and grounded(2100+rig.d),"ride halfway")
	await drive([[39,"LJ"],[20,""]])
	var parked := rig.d
	check(grounded(2200) and rig.rider==0,"rest on the pier")
	host.select(true)
	await drive([[60,""]])
	check(parked==rig.d,"brake holds while unoccupied")
	host.select(false)
	# Miss the raised board. The fixed spur is high enough to retry.
	await stand(160,2400)
	await drive([[37,"RJ"],[12,""]])
	check(grounded(2330) and parked==rig.d,"half stroke leaves a fixed return")
	await drive([[33,"RJ"],[15,""]])
	check(grounded(2200),"return from the fixed spur")
	await drive([[40,"RJ"],[115,""]])
	check(grounded(2290) and rig.d==190,"return to finish stroke")
	await drive([[39,"LJ"],[22,""],[36,"LJ"],[13,"L"]])
	check(rig.rider==-1 and rig.d>166 and rig.d<190,"run on the west plate")
	await drive([[43,"LJ"],[22,""]])
	check(grounded(1980) and s.content_sites.near(Mill.REWARD) and not rig.claimed,"walk-up does not grant")
	await drive([[50,"L"]])
	check(grounded(1980) and absf(s.player.position.x-12)<.2 and host.passage_attempts==0,"solid left wall")
	for y: float in [2400,2660]:
		await stand(100,y)
		await drive([[50,"L"]])
		check(grounded(y) and absf(s.player.position.x-12)<.2 and host.passage_attempts==0,
			"solid west wall at "+str(y))
	await close()

func drop_and_recover() -> void:
	await boot()
	var s := host.active
	var rig: Mill = s.get_node("P10Rig")
	await stand(310,2290)
	await drive([[24,"D"]])
	check(grounded(2330) and rig.d==0,"drop from stationary low deck onto spur")
	await drive([[32,"RJ"],[12,""]])
	check(grounded(2200),"jump through low deck and off the spur")
	await stand(640,2100)
	await drive([[42,"D"]])
	check(grounded(2345) and rig.d==0,"drop high to waist")
	await drive([[35,"LJ"],[12,""]])
	check(not grounded(2200) and s.player.position.x>516,"straight from x640 falls short")
	await stand(640,2345)
	await drive([[7,"L"],[35,"LJ"],[12,""]])
	check(grounded(2200),"full jump returns to the pier")
	await stand(640,2100)
	await drive([[114,""]])
	await drive([[26,"D"]])
	check(grounded(2345) and rig.d==190,"drop low to waist")
	await drive([[48,"J"],[8,""]])
	check(grounded(2290),"jump back onto lowered east board")
	await stand(1101,2018)
	await drive([[31,"J"],[80,""]])
	check(grounded(2018) and absf(s.player.position.x-1352)<1 and rig.d==0
		and s.controller.actor_resources.health.current==4,"thorn damage returns and resets the balance")
	await close()

func crossing(id: String,edge: String,feet: float) -> bool:
	var attempt := host.passage_attempts
	for i in 150:
		await physics_frame
		if host.passage_attempts > attempt and not host.crossing: break
	return check(host.passage_attempts==attempt+1 and host.last_error.is_empty() and not host.crossing
		and host.active.room.room_id==id and host.active.state.value.entry==edge and grounded(feet)
		and host.active.camera.is_current() and host.active.controller.active,edge+" to "+id)

func seams() -> void:
	await boot()
	host.active.controller.router.set_move_axis(1)
	if await crossing("P11","d012",518):
		host.active.controller.router.set_move_axis(-1)
		await crossing("P10","d012",2018)
	await close()
	await boot("d014")
	for x: float in [688.0,850.0,1012.0]:
		host.active.player.reset_at(Vector2(x,2999))
		host.active.player.normal_velocity = Vector2.DOWN*650
		if not await crossing("P06","d014",100): break
		check(absf(host.entry_trace[0].x-clampf(x+400,1152,1273))<.1,"receiver clearance")
		host.active.controller.router.request_action(&"jump")
		if not await crossing("P10","d014",2945): break
		check(absf(host.active.player.position.x-850)<4 and not host.active.state.value.receipts.has(Mill.REWARD),"optional reward")
	await close()

func prize() -> void:
	var slot := "mill_%d_%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	await boot("d012",slot)
	var s := host.active
	var path := s.state.storage.path
	var initial := s.services.capacity()
	await stand(69,1980)
	s.state.storage.blocked = true
	check(not s.content_sites.claim(Mill.REWARD,s.state.revision) and s.services.capacity()==initial
		and s.content_sites.near(Mill.REWARD) and not s.acquisition.active,"failed write retains buckle")
	s.state.storage.blocked = false
	await drive([[160,"E"]])
	check(s.state.value.receipts.has(Mill.REWARD) and s.services.capacity()==initial+1,"active collection")
	await close()
	await boot("d012",slot)
	s = host.active
	await stand(69,1980)
	await drive([[10,"E"]])
	check(s.state.value.receipts.has(Mill.REWARD) and s.services.capacity()==initial+1
		and not s.content_sites.near(Mill.REWARD),"native reload and no repeat")
	await close()
	for suffix in ["",".backup",".tmp"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))

func run() -> void:
	await plates()
	await drop_and_recover()
	await seams()
	await prize()
	print("P10 checks=",checks," failures=",failures)
	quit(int(failures>0))
