extends "res://tests/plains_route_driver.gd"
## Isolated P11 entry. Record even a press, drag and release in the same tick.
class TapeTouch extends "res://tests/plains_touch_driver.gd":
	var tape: FileAccess
	var origin: int

	func event(op: String, index: int, point: Vector2) -> void:
		if tape:
			tape.store_csv_line([str(Engine.get_physics_frames()-origin), op, str(index),
				"%.9f" % point.x, "%.9f" % point.y])

	func finger(index: int, point: Vector2, down: bool) -> void:
		event("down" if down else "up", index, point)
		super.finger(index, point, down)

	func drag(index: int, point: Vector2) -> void:
		event("drag", index, point)
		super.drag(index, point)

var film: Node
var m7_route := OS.get_environment("M7_ROUTE").to_lower()
var m7_entry := OS.get_environment("M7_ENTRY")
var m7_out := OS.get_environment("M7_OUT")
var m7_trace: FileAccess
var m7_passages: Array[String] = []
var m7_previous := ""
var m7_hp := -1
var m7_initial: Dictionary
var m7_hands := TapeTouch.new()

func _initialize() -> void:
	touch = m7_hands
	if not OS.get_environment("M7_FILM").is_empty():
		film = load(OS.get_environment("M7_FILM")).new()
	m7_run.call_deferred()

func cue(label: String) -> void:
	var s := host.active
	print("M7 ",Engine.get_process_frames()," ",Engine.get_physics_frames()," ",s.room.room_id," ",s.player.position," hp=",s.controller.actor_resources.health.current," gold=",s.services.ledger().gold," ",label)

func m7_arrival(room: String, edge: String, ok: bool) -> void:
	m7_passages.append(room + "/" + edge + ("" if ok else "/blocked"))
	cue("crossing " + m7_passages[-1] + " " + host.last_error)
	if not ok or not host.last_error.is_empty(): failures += 1

func m7_tick() -> void:
	var s := host.active
	if not is_instance_valid(s): return
	var p := s.player
	var id := s.room.room_id
	var hp := s.controller.actor_resources.health.current
	if id != m7_previous:
		cue("entry " + str(s.state.value.entry) + " flags=" + str(s.state.value.flags))
		m7_previous = id
	if hp != m7_hp:
		m7_hp = hp
		cue("health")
	m7_trace.store_csv_line([str(Engine.get_process_frames()),str(Engine.get_physics_frames()),id,
		str(p.position.x),str(p.position.y),str(hp),str(p.is_on_floor()),str(host.crossing),
		str(s.state.revision),str(s.services.ledger().gold),str(touch.contacts),
		str(Engine.get_physics_frames()-m7_hands.origin),str(p.velocity.x),str(p.velocity.y),
		str(s.state.value.receipts.has("income:scatter22_P11"))])

func m7_start() -> bool:
	if Engine.physics_ticks_per_second != 60: return false
	if m7_route == "p11" and m7_entry != "d013": return false
	if m7_route == "p11_back" and m7_entry != "d012": return false
	var file := "res://tests/fixtures/pr175/P08.json"
	if DirAccess.copy_absolute(file, ProjectSettings.globalize_path(slot)) != OK: return false
	await start_host()
	if not host.active or host.active.room.room_id != "P08": return false
	print("M7 SEGMENT isolated door setup P11 ", m7_entry)
	host.enter_room("P11",m7_entry)
	if not host.last_error.is_empty() or host.active.room.room_id != "P11":
		printerr("P11 setup failed ",host.last_error)
		return false
	m7_initial = host.active.state.value.duplicate(true)
	return m7_initial.entry == m7_entry

func m7_replay(path: String) -> bool:
	var data := FileAccess.open(path,FileAccess.READ)
	if not data or data.get_line() != "dt,op,finger,x,y": return false
	while not data.eof_reached():
		var row := data.get_csv_line()
		if row.size() != 5: return false
		var dt := int(row[0]) + m7_hands.origin - Engine.get_physics_frames()
		if dt < 0: return false
		if dt: await ticks(dt)
		var index := int(row[2])
		var point := Vector2(float(row[3]), float(row[4]))
		match row[1]:
			"down","up": touch.finger(index,point,row[1] == "down")
			"drag": touch.drag(index,point)
			"end": return true
			_: return false
	return false

func m7_path() -> bool:
	var replay := OS.get_environment("M7_REPLAY")
	if not replay.is_empty(): return await m7_replay(replay)
	await ticks(26)
	var method := "m7_" + m7_route
	if not has_method(method):
		printerr("Missing route method ",method)
		return false
	cue("start " + m7_route)
	var ok: bool = await call(method)
	await ticks(42 if ok else 3)
	return ok

func m7_run() -> void:
	if not await m7_start():
		if host: await stop_host()
		quit(1)
		return
	m7_trace = FileAccess.open(m7_out + "/trace.csv",FileAccess.WRITE)
	m7_trace.store_line("frame,tick,room,x,y,hp,floor,crossing,revision,gold,contacts,dt,vx,vy,chest")
	m7_hands.tape = FileAccess.open(m7_out + "/tape.csv",FileAccess.WRITE)
	m7_hands.tape.store_line("dt,op,finger,x,y")
	m7_hands.origin = Engine.get_physics_frames()
	physics_frame.connect(m7_tick)
	host.crossing_finished.connect(m7_arrival)
	if film: film.begin(root)
	var ok := await m7_path()
	m7_hands.event("end" if ok else "failed",0,Vector2.ZERO)
	if film: await film.finish()
	physics_frame.disconnect(m7_tick)
	m7_trace.close()
	m7_hands.tape.close()
	cue("end " + host.last_error + " receipts=" + str(host.active.state.value.receipts.keys()))
	if DirAccess.copy_absolute(ProjectSettings.globalize_path(slot),m7_out + "/finish.json") != OK: ok = false
	if m7_route in ["p11","p11_back"]:
		var room := "P10" if m7_route == "p11" else "P12"
		var edge := "d012" if m7_route == "p11" else "d013"
		ok = ok and m7_passages == [room + "/" + edge] and host.active.room.room_id == room
		ok = ok and host.active.state.value.entry == edge and host.active.player.is_on_floor()
	ok = ok and not host.crossing and host.last_error.is_empty() and failures == 0
	print("M7 doors ",m7_passages)
	await stop_host()
	if is_instance_valid(film): film.free()
	print("M7 ", "PASS " if ok else "FAIL ", m7_route)
	quit(0 if ok else 1)
