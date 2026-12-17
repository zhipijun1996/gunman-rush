extends "res://tests/plains_p08.gd"
# Full takes load the unmodified issued P08 slot exactly once. Segment probes
# start at a selected door and never serve as evidence of a continuous crossing.
var film: Node
var m7_route := OS.get_environment("M7_ROUTE")
var m7_out := OS.get_environment("M7_OUT")
var m7_trace: FileAccess
var m7_previous := ""
var m7_seams: Array[String] = []
var m7_hp := -1
var m7_passages: Array[String] = []
var m7_initial: Dictionary

func m7_arrival(room: String, edge: String, ok: bool) -> void:
	m7_passages.append(room + "/" + edge + ("" if ok else "/blocked"))
	cue("crossing " + m7_passages[-1])
	if not host.last_error.is_empty() and m7_route != "locked":
		failures += 1

func _initialize() -> void:
	if OS.has_environment("M7_FILM"):
		film = load(OS.get_environment("M7_FILM")).new()
	m7_run.call_deferred()

func cue(label: String) -> void:
	var s := host.active
	print("M7 ", Engine.get_process_frames(), " ", Engine.get_physics_frames(), " ", s.room.room_id, " ", s.player.position, " hp=", s.controller.actor_resources.health.current, " ", label)

func m7_tick() -> void:
	var s := host.active
	if not is_instance_valid(s): return
	var p := s.player
	var id := s.room.room_id
	var hp := s.controller.actor_resources.health.current
	if id != m7_previous:
		m7_seams.append(id)
		cue("entry " + str(s.state.value.entry) + " flags=" + str(s.state.value.flags))
		m7_previous = id
	if hp != m7_hp:
		m7_hp = hp
		cue("health")
	m7_trace.store_csv_line([str(Engine.get_process_frames()),str(Engine.get_physics_frames()),id,str(p.position.x),str(p.position.y),str(hp),str(p.is_on_floor()),str(host.crossing),str(s.state.revision),str(s.services.ledger().gold),str(touch.contacts)])

func m7_start() -> bool:
	var file := "res://tests/fixtures/pr175/P08.json"
	if DirAccess.copy_absolute(file, ProjectSettings.globalize_path(slot)) != OK: return false
	await start_host()
	if not host.active or host.active.room.room_id != "P08":
		printerr("FAIL issued P08 checkpoint ", host.last_error)
		return false
	var state := host.active.state
	if not state.has("encounter_P07_clear") or state.has("town_arrival") or state.has("W"): return false
	m7_initial = state.value.duplicate(true)
	if m7_route in ["main","back"]: return true
	return await m7_setup_probe()

func m7_run() -> void:
	if not await m7_start():
		quit(1)
		return
	m7_trace = FileAccess.open(m7_out + "/trace.csv",FileAccess.WRITE)
	m7_trace.store_line("frame,tick,room,x,y,hp,floor,crossing,revision,gold,contacts")
	physics_frame.connect(m7_tick)
	host.crossing_finished.connect(m7_arrival)
	if film: film.begin(root)
	await ticks(16)
	var ok := await m7_path()
	cue("end " + host.last_error + " flags=" + str(host.active.state.value.flags) + " receipts=" + str(host.active.state.value.receipts.keys()))
	await ticks(42 if ok else 3)
	if film: await film.finish()
	physics_frame.disconnect(m7_tick)
	m7_trace.close()
	if DirAccess.copy_absolute(ProjectSettings.globalize_path(slot), m7_out + "/finish.json") != OK: ok = false
	if ok and m7_route in ["main","back"]:
		var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(m7_out + "/finish.json"))
		ok = m7_check_save(saved.payload) and m7_check_save(host.active.state.value)
	print("M7 doors ",m7_passages)
	await stop_host()
	if film and is_instance_valid(film): film.free()
	print("M7 ", "PASS " if ok and failures == 0 else "FAIL ", m7_route," ",m7_seams)
	quit(0 if ok and failures == 0 else 1)

func m7_path() -> bool:
	var steps := ["P08","P12","P11","P10","P06","P07","station"]
	if m7_route == "back":
		steps = ["P08","P12","P11","P10_back","P11_back","P12_back"]
	elif m7_route == "no_wall":
		steps = ["no_wall","P07"]
	elif m7_route == "reverse":
		steps = ["climb","P10_east","P11_back","P12_back"]
	elif m7_route != "main":
		steps = [m7_route]
	for step: String in steps:
		cue("start " + step)
		var action := "m7_" + step.to_lower()
		if step == "station" and not has_method(action): action = "m7_default_station"
		if not has_method(action) or not await call(action): return false
	if m7_route in ["main","back"]:
		var doors := ["P12/d016","Z01/d246","P12/d246","P11/d013","P10/d012"]
		doors.append_array(["P06/d014","P07/d006","P08/d007"] if m7_route == "main" else ["P11/d012","P12/d013","P08/d016"])
		return m7_passages == doors and host.active.player.is_on_floor() and not host.crossing
	if m7_route == "reverse":
		return m7_passages == ["P10/d014","P11/d012","P12/d013","P08/d016"] and not host.active.state.value.receipts.has("wr_P12_primary")
	if m7_route == "no_wall":
		return m7_passages == ["P07/d006","P08/d007"] and not host.active.state.has("W")
	return true

func m7_check_save(v: Dictionary) -> bool:
	var earned := m7_route == "main"
	if v.room != "P08" or v.entry != ("d007" if earned else "d016"): return false
	if v.cycle != m7_initial.cycle or v.rest != m7_initial.rest: return false
	if v.receipts.has("wr_P12_primary") != earned or int(v.inventory.get("capacity_upgrades",0)) != int(earned): return false
	for key in ["town_arrival","heart_inspected","encounter_P07_clear"]:
		if key not in v.flags or not v.receipts.has(key): return false
	for key in ["W","H","D","Q"]:
		if key in v.flags: return false
	for key: String in m7_initial.receipts:
		if v.receipts.get(key) != m7_initial.receipts[key]: return false
	return not v.receipts.has("income:scatter22_P06") and v.receipts.has("wr_Z01_inspection")

func m7_default_station() -> bool:
	return await walk(300) and await stand(850) and host.active.content_sites.near("tp_P08")

func m7_p06() -> bool:
	if not await stand(82) or not await walk(1394): return false
	touch.interact()
	await ticks(10)
	if host.active.room.physical_action("scatter22_P06").opened(): return false
	await descend()
	if not await stand(1152): return false
	cue("foot")
	return await m7_east_road()

func m7_east_road() -> bool:
	if not await walk(1526) or not await jump(1660,986,Vector2.DOWN,15): return false
	if not await walk(2095) or not await stand(986): return false
	if not await jump(2350,1232): return false
	if not await jump(2590,1032,Vector2(-1,.9),14): return false
	if not await jump(2800,834,Vector2(-1,.9),14): return false
	return await side("P07","d006",1)

func m7_p07() -> bool:
	if not await stand(484) or not host.active.room.enemies.is_empty(): return false
	if not await walk(180) or not await jump(520,604) or not await walk(986): return false
	if not await jump(1330,604,Vector2.LEFT,12): return false
	if not await walk(1540): return false
	if not await jump(1722,548): return false
	if not await jump(2070,500,Vector2.LEFT,11) or not await walk(2150) or not host.active.room.enemies.is_empty(): return false
	return await side("P08","d007",1)
