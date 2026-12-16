extends "res://arena7/capture.gd"
## Real room sessions. Only the P06 road start is staged, as in entry.gd.
var events: FileAccess
var phase := "start"
var scenario := OS.get_environment("A7_CASE")
var last_save := ""

func run() -> void:
	seed(71045)
	RenderingServer.render_loop_enabled = false
	if not await enter():
		printerr("Entry failed")
		quit(1)
		return
	trace = FileAccess.open(folder.path_join("trace.ndjson"),FileAccess.WRITE)
	events = FileAccess.open(folder.path_join("events.ndjson"),FileAccess.WRITE)
	if scenario == "death":
		await death()
	else:
		await win()
	events.close()
	trace.close()
	await preload("res://tests/world_audio_cleanup.gd").drain(shell)
	shell.queue_free()
	await ticks(3)
	print("end ",tick)
	quit()

func event() -> void:
	var s := host.active
	var row := {"phase":phase,"t":tick,"room":s.room.room_id,"entry":s.state.value.entry,"gun":s.state.has("gun"),"rest":s.state.value.rest}
	row["attempts"] = host.passage_attempts
	row["error"] = host.last_error
	row["notice"] = host.notice.text if host.notice.visible else ""
	for enc in s.encounters:
		if enc.encounter.id == "enc_P07":
			row["sealed"] = enc.arena.sealed
			row["abandon"] = enc.arena.failed
			row["pending"] = s.pending_defeats.size()
	var disk := FileAccess.get_sha256(shell.storage.path)
	if disk != last_save:
		last_save = disk
		row["save"] = disk
		DirAccess.copy_absolute(shell.storage.path,folder.path_join("slot-%d.json"%tick))
	events.store_line(JSON.stringify(row))

func walk(step: Dictionary, age := 0) -> void:
	damage.clear()
	shots.clear()
	var action := driver.apply(host.active,device,step,age)
	await process_frame
	await physics_frame
	sample(action)
	event()
	tick += 1

func approach() -> void:
	for step: Dictionary in [{"n":23,"x":1},{"n":38,"x":1,"jump":true},{"n":12,"x":1},{"n":8,"x":1,"jump":true},{"n":125,"x":1}]:
		for age in int(step.n):
			await walk(step,age)

func death() -> void:
	phase = "approach"
	await approach()
	phase = "back"
	for i in 40: await walk({"x":-1})
	phase = "wait"
	for i in 2000:
		await walk({})
		if host.active.room.room_id != "P07" and not host.crossing: break
	if host.active.room.room_id == "P07": return
	phase = "respawn"
	await walk({})
	host.enter_room("P06","d006")
	await ticks(12)
	phase = "road"
	for i in 300:
		await walk({"x":1} if host.active.room.room_id == "P06" else {})
		if host.active.room.room_id == "P07" and not host.crossing and host.active.player.is_on_floor(): break
	phase = "retry"
	await approach()
	for i in 130: await walk({})

func crossing(axis: int) -> void:
	for i in 250:
		await walk({"x":axis})
		if host.crossing: break
	for i in 130:
		await walk({})
		if not host.crossing: break

func walk_to(target: float) -> void:
	var sign_x := signf(target-host.active.player.position.x)
	var remaining := 0
	for i in 480:
		var p := host.active.player
		if sign_x*(target-p.position.x)<2.2: break
		if p.is_on_wall() and p.is_on_floor() and remaining==0: remaining = 28
		await walk({"x":sign_x,"jump":remaining>0})
		remaining = maxi(0,remaining-1)
	for i in 40:
		await walk({})
		if host.active.player.is_on_floor(): break

func tap_three() -> void:
	for i in 36: await walk({"use":i%12==0})

func win() -> void:
	phase = "approach"
	await approach()
	phase = "back"
	for i in 24: await walk({"x":-1})
	var arena = host.active.encounters[0]
	phase = "fight"
	for i in 1800:
		var retreat: bool = arena.next_wave==1 and arena.arena.remaining>0
		await walk({"x":-1,"use":i%20==0} if retreat else {"fire":"nearest","every":15},0 if retreat else i)
		if arena.arena.cleared: break
		if host.crossing: return
	if not arena.arena.cleared: return
	phase = "decline"
	await walk_to(1878)
	phase = "bypass"
	await walk_to(2140)
	await crossing(1)
	if host.active.room.room_id != "P07": return
	phase = "return"
	await walk_to(1878)
	phase = "accept"
	await walk({"use":true})
	for i in 70: await walk({})
	phase = "repeat"
	await tap_three()
	phase = "exit"
	await crossing(1)
	if host.active.room.room_id != "P08": return
	phase = "visit"
	await crossing(-1)
	if host.active.room.room_id != "P07": return
	await walk_to(1878)
	await tap_three()
	await walk_to(1150)
	phase = "title"
	shell.open_pause()
	shell.return_title()
	if shell.world != null:
		paused = false
		return
	await ticks(6)
	phase = "load"
	shell.continue_game()
	host = shell.world
	host.room_changed.connect(on_room)
	on_room(host.active.room.room_id)
	for i in 12: await walk({})
	await walk_to(1878)
	await tap_three()
	await walk_to(1150)
