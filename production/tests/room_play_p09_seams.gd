extends "res://tests/room_play_host.gd"
## Real keyboard, F5 and room transitions. Approach the locked gate from the
## east without tower, boss or workshop progress. No player repositioning.
const FLAG := "town_east_wicket_open"
const DENIED := "passage_requirements_unmet"
var slot := "wicket_%d_%d" % [OS.get_process_id(),Time.get_ticks_usec()]

func _start() -> void:
	_prepare(["P08","d007"])
	await frames(8)
	if await town_lock():
		options.slot = slot
		if _launch("P09","d220"):
			await frames(8)
			check_entries()
			if await approach() and await open_gate(): await crossings()
	await stage.active.audio_service.shutdown()
	for suffix in ["",".tmp",".backup"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://plains_m13_"+slot+".json"+suffix))
	print("P09 seams checks=",checks," failures=",failures)
	quit(int(failures>0))

func at(x: float, y: float, tolerance: float, label: String) -> bool:
	var p := stage.active.player
	print(label," ",stage.active.room.room_id," ",p.position," ",stage.last_error)
	var ok := p.is_on_floor() and absf(p.position.y-y)<1 and absf(p.position.x-x)<=tolerance
	check(ok,label)
	return ok

func tap(key: Key) -> void:
	press(key,true)
	await frames(3)
	press(key,false)
	await frames(3)

func drive(steps: Array) -> void:
	var input := Replay.new()
	input.commands = steps
	while input.segment < steps.size()-1 or input.remaining:
		input.drive(stage.active.controller.router,stage.active.controller.active)
		await process_frame

func town_lock() -> bool:
	await drive([[655,"R"],[4,""]])
	if not at(2784,850,2,"town grille"): return false
	await tap(KEY_UP)
	var gate := stage.active.room.get_node("Latch_d008")
	check(gate.wall.collision_layer != 0 and not stage.active.state.has(FLAG)
			and not stage.active.state.value.receipts.has(FLAG) and not stage.passage_attempts,"town cannot open")
	return true

func check_entries() -> void:
	var probe := Stage.new()
	probe.catalog = stage.catalog
	for request in [["P08","d008"],["P09","d008"],["P09","d011"]]:
		probe.start_room = request[0]
		probe.start_edge = request[1]
		check(probe.startup_destination().get("error") == DENIED,"unearned "+str(request))
		var sample := stage.active.state.candidate()
		sample.room = request[0]
		sample.entry = request[1]
		sample.content_version = WorldRoomDocument.save_identity(stage.read_destination(sample.room),stage.catalog.bundle_sha256)
		check(probe._check_saved_rooms(sample) == DENIED,"unearned save "+str(request))
	for control in [probe.notice,probe.room_title,probe.curtain]: control.free()
	probe.free()

func approach() -> bool:
	var s := stage.active
	check(not s.state.has("heart_inspected") and not s.state.has("intro_active_skill")
			and not s.state.has(FLAG) and not stage.has_room("G01"),"fresh d220")
	await drive([[213,"L"],[8,""]])
	if not at(892,1182,12,"grass"): return false
	var wheel: WorldOrbitDrive = s.room.element_runtime.nodes["wheel/drive"]
	await frames(posmod(81-roundi(wheel.motion_clock*60),120))
	await drive([[10,"J"],[1,"F"],[40,""]])
	if not wheel.carriers.any(func(board): return board.carries_player()):
		check(false,"missed wheel at "+str(s.player.position))
		return false
	await frames(posmod(8-roundi(wheel.motion_clock*60),120)+120)
	print("launch ",s.player.position)
	await drive([[43,"LJ"],[14,""]])
	if not at(220,548,60,"tea"): return false
	await drive([[14,"J"],[18,"F"],[33,""]])
	if not at(220,354,60,"eave"): return false
	press(KEY_W,true)
	await drive([[46,"L"],[8,""]])
	press(KEY_W,false)
	if not at(66,354,4,"east grille"): return false
	check(not s.state.has(FLAG) and not s.state.value.receipts.has(FLAG),"holding W does not open")
	return true

func open_gate() -> bool:
	var s := stage.active
	var gate := s.room.get_node("Latch_d008")
	await drive([[2,"J"]])
	check(not s.player.is_on_floor(),"jump before interacting")
	await tap(KEY_UP)
	await frames(50)
	check(not s.state.has(FLAG) and gate.wall.collision_layer != 0,"airborne interaction")
	if not s.checkpoint():
		check(false,"checkpoint before blocked write")
		return false
	var before := FileAccess.get_file_as_bytes(stage.storage.path)
	var revision := s.state.revision
	stage.storage.blocked = true
	await tap(KEY_W)
	stage.storage.blocked = false
	check(gate.failed and gate.wall.collision_layer != 0 and not gate.opened and not s.state.has(FLAG)
			and not s.state.value.receipts.has(FLAG) and revision == s.state.revision
			and before == FileAccess.get_file_as_bytes(stage.storage.path),"blocked latch write")
	await tap(KEY_UP)
	if not s.state.has(FLAG) or not s.state.value.receipts.has(FLAG):
		check(false,"retry did not open")
		return false
	check(gate.opened and gate.travel>0 and gate.travel<1 and gate.wall.collision_layer != 0,"grille moving")
	var study := stage.approach_view
	var view := stage.world_view as Stage.QuayView
	var travel: float = gate.travel
	await tap(KEY_F6)
	check(study.is_visible_in_tree() and study.latch == gate and not view.spindle.visible
			and gate.travel>travel and gate.wall.collision_layer != 0,"grille keeps moving in the study")
	travel = gate.travel
	await tap(KEY_F6)
	check(view == stage.world_view and view.spindle.is_visible_in_tree() and not study.visible
			and gate.travel>travel and gate.travel<1 and not gate.arch.visible,"same sliding grille in Dawn")
	await frames(10)
	await tap(KEY_W)
	var saved := stage.storage.load_profile()
	check(s == stage.active and gate.wall.collision_layer == 0 and revision+1 == s.state.revision
			and saved.accepted and saved.payload.room=="P09" and FLAG in saved.payload.flags
			and int(saved.payload.receipts[FLAG].revision)==revision+1,"one durable unlock before crossing")
	return true

func door(key: Key, destination: String, expected_error := "") -> bool:
	var attempts := stage.passage_attempts
	press(key,true)
	for frame in 60:
		await process_frame
		if stage.crossing: break
	press(key,false)
	for frame in 120:
		await process_frame
		if not stage.crossing: break
	var s := stage.active
	print("d008 ",s.room.room_id," ",s.player.position," ",stage.last_error)
	var ok: bool = stage.passage_attempts == attempts+1 and stage.last_error == expected_error \
			and s.room.room_id == destination and s.controller.active and s.player.is_on_floor() \
			and (not expected_error.is_empty() or (s.state.value.entry == "d008" and stage.entry_trace.size()>1))
	check(ok,"gate to "+destination+" "+expected_error)
	return ok

func retry(id: String, receipt: Dictionary) -> void:
	var last := stage.active.lifetime
	await tap(KEY_F5)
	var s := stage.active
	var latch := s.room.get_node("Latch_d008")
	check(not last.active and s.room.room_id == id and s.state.value.entry == "d008"
			and s.state.has(FLAG) and s.state.value.receipts[FLAG] == receipt
			and latch.wall.collision_layer == 0 and s.controller.active and s.player.is_on_floor(),"F5 "+id)
	print("F5 ",id," ",s.player.position," revision ",s.state.revision)

func crossings() -> void:
	var s := stage.active
	var before := FileAccess.get_file_as_bytes(stage.storage.path)
	stage.storage.blocked = true
	var rollback := await door(KEY_A,"P09","room_transition_save_failed")
	stage.storage.blocked = false
	if not rollback: return
	check(stage.active == s and s.state.has(FLAG) and before == FileAccess.get_file_as_bytes(stage.storage.path),
			"failed crossing preserves opened visit")
	var old := stage.approach_view
	var mill := old.get_node("MillSound")
	if not await door(KEY_A,"P08"): return
	var saved := stage.storage.load_profile()
	stale_slot(saved.payload,true)
	await retry("P08",saved.payload.receipts[FLAG])
	check(not is_instance_valid(old) and not is_instance_valid(mill),"town releases the old study and mill")
	await tap(KEY_F6)
	if not await door(KEY_D,"P09"): return
	check(stage.geometry and stage.approach_view.is_visible_in_tree() and not stage.world_view.finished.visible
			and stage.approach_view.latch.travel == 1,"study returns through the raised wicket")
	await retry("P09",saved.payload.receipts[FLAG])
	await tap(KEY_F6)
	check(not stage.geometry and stage.world_view.finished.is_visible_in_tree()
			and stage.approach_view.latch.travel == 1,"retry kept the chosen view and raised wicket")
	stale_slot(stage.storage.load_profile().payload,false)
	check(stage.active.get_node("Feed").elapsed < 0,"no persistent bale")
	# Resume the very same town arrival in memory. Exercise both keyboard
	# retries and a fresh transfer without writing to the named slot.
	var path := stage.storage.path
	before = FileAccess.get_file_as_bytes(path)
	var memory := Stage.Retry.new()
	memory.saved = saved
	options.erase("slot")
	if not _launch("P08","d008",memory): return
	await frames(6)
	await retry("P08",saved.payload.receipts[FLAG])
	if not await door(KEY_D,"P09"): return
	await retry("P09",saved.payload.receipts[FLAG])
	check(before == FileAccess.get_file_as_bytes(path),"memory retry isolated")
	await drive([[55,"R"],[110,""]])
	print("d011 ",stage.active.player.position," ",stage.last_error)
	check(stage.last_error==DENIED and stage.active.room.room_id=="P09" and stage.active.controller.active
			and stage.active.player.is_on_floor() and stage.active.state.has(FLAG),"shortcut does not unlock workshop")

func stale_slot(payload: Dictionary, cached: bool) -> void:
	var old := WorldRoomDocument.read("res://rooms/world/P09.json")
	var sample := payload.duplicate(true)
	var old_room: Dictionary = sample.visited_states.P09 if cached else sample
	old_room.content_version = WorldRoomDocument.save_identity(old,stage.catalog.bundle_sha256)
	var store := Stage.Profile.new()
	store.configure_plains(slot+"_old")
	store.content_version = sample.content_version
	check(store.commit(sample,1),"write stale fixture")
	var before := FileAccess.get_file_as_bytes(store.path)
	var probe := Stage.new()
	probe.catalog = stage.catalog
	probe.slot = store.profile_id
	check(probe.startup_destination().get("error") == "room_content_save_version_mismatch"
			and before == FileAccess.get_file_as_bytes(store.path),"preserve stale P09 cached="+str(cached))
	for control in [probe.notice,probe.room_title,probe.curtain]: control.free()
	probe.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path))
