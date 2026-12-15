extends "res://tests/plains_p06.gd"
## Real rooms, saves, physical contacts and touch overlay. Only setup uses
## entry fixtures. The road take has no room teleport, action replay or cuts.
var eye := preload("res://game/presentation/world/field_camera.gd").new()
var shot := ""
var trace: FileAccess
var frame_id := 0
var previous := Vector2.INF
var last_room := ""
var capture_dir := ""
var view: Node
var peak_step := 0.0
var transition_count := 0
var crossing_sign := 1.0
var prior_crossing := false
var pause_frames := 0

func rebind(id: String) -> void:
	var carrying: bool = touch.contacts.has(touch.MOVE) and host.crossing and host.active.state.value.entry == "d006"
	var handle: Variant = touch.contacts.get(touch.MOVE)
	super.rebind(id)
	if carrying: touch.contacts[touch.MOVE] = handle

func mark(label: String) -> void:
	print("ROUTE ",frame_id," ",host.active.room.room_id," ",label," ",player.position)

func measure() -> void:
	if shot.is_empty(): return
	if not eye.settled:
		verify(false,"continuous camera lost the room")
		return
	var id: String = host.active.room.room_id
	if previous.is_finite():
		var step := eye.center.distance_to(previous)
		peak_step = maxf(peak_step,step)
		var feet: Vector2 = eye.subject-eye.center+Vector2(400,243)
		if step>15.2 or host.curtain.visible or feet.y > 402 or feet.y < 54 or absf(feet.x-400)>340:
			failures += 1
			printerr("BAD FRAME ",frame_id," feet ",feet," ",step," curtain ",host.curtain.visible)
	# The road is level. A cross-room walk may wait for landing validation,
	# but cannot reverse the camera, drift vertically or double-step.
	if shot == "road" and eye.subject.x > 2850 and (host.crossing or prior_crossing):
		if not prior_crossing:
			crossing_sign = 1.0 if id == "P06" else -1.0
		var limit := player.tuning.ground_speed / Engine.physics_ticks_per_second
		pause_frames = pause_frames+1 if absf(eye.displacement.x)<.01 else 0
		verify(pause_frames<=3 and absf(eye.displacement.x)<=limit+.01, "bounded road handoff")
		verify(absf(eye.center.y-previous.y)<.01 and (eye.center.x-previous.x)*crossing_sign>=-.01, "continuous road follow")
	prior_crossing = host.crossing
	if id != last_room:
		mark("entry")
		if last_room != "":
			transition_count += 1
			verify(eye.displacement.length() < 18, "no actor snap at the seam")
		last_room = id
	previous = eye.center
	if trace:
		trace.store_csv_line([str(frame_id),shot,id,str(eye.subject.x),str(eye.subject.y),
			str(eye.center.x),str(eye.center.y),str(host.crossing),str(player.is_on_floor()),str(host.curtain.visible)])
	frame_id += 1

func picture() -> void:
	if shot.is_empty() or capture_dir.is_empty(): return
	var image := root.get_texture().get_image()
	if image.save_jpg(capture_dir.path_join("%05d.jpg" % frame_id),.95) != OK:
		printerr("capture failed")
		quit(1)

func begin(name: String) -> void:
	previous = Vector2.INF
	last_room = ""
	prior_crossing = false
	pause_frames = 0
	shot = name
	if view: view.visible = true

func road() -> bool:
	host.enter_room("P05","d005")
	await ticks(18)
	begin("road")
	await ticks(42)
	touch.jump(true)
	if not verify(await cross("P06","d005") and await stand(1638),"climb through d005"): return false
	mark("mill floor")
	if not verify(await walk(1020) and await jump(1056,1581),"press feed clutch"): return false
	await ticks(12)
	var lift: WorldMovingPlatform=host.active.room.element_runtime.nodes.feed_pan
	if not verify(await jump_onto_pan(1137,lift),"board live hoist"): return false
	mark("ride")
	for i in 320:
		await physics_frame
		if lift.position.y < 1310: break
	if not verify(lift.carries_player() and await jump(1309,1201),"reach lip"): return false
	if not verify(await walk(1438) and await stand(1293) and await jump_onto_pan(1540,balance.carriers[1]),"reach west pan"):return false
	mark("load")
	if not verify(await loaded_transfer() and await walk(1583) and await jump(1798,834,Vector2(-.3,1),16),"load and leave paired pans"):return false
	mark("upper road")
	if not verify(await walk(2060) and await jump(2250,860) and await jump(2370,834),"drain crossing"): return false
	if not verify(await walk(2625) and await stand(834),"approach road seam"): return false
	mark("hold right")
	touch.move(1)
	for i in 170:
		await physics_frame
		if host.active.room.room_id == "P07" and not host.crossing and player.position.x>125: break
	if not verify(host.active.room.room_id=="P07" and player.position.x>125 and player.position.x<156,"continuous stick into P07"):return false
	touch.move(0)
	await ticks(25)
	if not verify(absf(player.velocity.x)<1 and player.is_on_floor(),"release actually stops"):return false
	mark("turn back")
	touch.move(-1)
	for i in 170:
		await physics_frame
		if host.active.room.room_id=="P06" and not host.crossing and player.position.x<2630: break
	touch.move(0)
	await ticks(48)
	return verify(host.active.room.room_id=="P06" and player.position.x<2630 and player.is_on_floor() and host.passage_attempts==3,"go back without re-press or bounce")

func roof() -> bool:
	host.enter_room("P10","d014")
	await ticks(30)
	begin("roof")
	await ticks(34)
	if not verify(await stand(2927) and await walk(840) and await cross("P06","d014") and await stand(82),"drop through d014"): return false
	await ticks(24)
	if not verify(await walk(1427) and await stand(497),"walk off upper shoulder"):return false
	await ticks(40)
	return true

func run() -> void:
	await start_host()
	if not await preload("res://tests/plains_start_input.gd").take_ground_gun(host):
		quit(1)
		return
	eye.host = host
	eye.origins.P06 = Vector2.ZERO
	var mill := host.read_destination("P06")
	var broken := host.read_destination("P07").duplicate(true)
	broken.exits.d006.span[0] += 1
	verify(not eye.connect_rooms(mill,"d006",broken),"reject partial overlaps")
	broken.exits.d006.span[0] -= 1
	broken.exits.d006.direction = [1,0]
	verify(not eye.connect_rooms(mill,"d006",broken),"reject equal normals")
	for row in [["d005","P05"],["d006","P07"],["d014","P10"]]:
		verify(eye.connect_rooms(mill,row[0],host.read_destination(row[1])),"consistent seam "+row[0])
	eye.origins.P12 = Vector2.ZERO
	verify(not eye.connect_rooms(host.read_destination("P12"),"d246",host.read_destination("Z01")),"indoor excluded")
	eye.origins.erase("P12")
	verify(eye.origins.P07==Vector2(2950,350),"P07 aligns with the mill road")
	host.add_child(eye)
	host.field_camera = eye
	var args := OS.get_cmdline_user_args()
	if args.size() == 2:
		printerr("Expected trace.csv, frames directory and art root")
		quit(1)
		return
	if args.size() >= 1:
		trace = FileAccess.open(args[0],FileAccess.WRITE)
		if not trace:
			printerr("Unable to open trace output")
			quit(1)
			return
		trace.store_line("frame,take,room,x,y,camera_x,camera_y,crossing,grounded,cover")
	if args.size() >= 2:
		capture_dir = args[1]
		view = load(args[2].path_join("field.gd")).new()
		root.add_child(view)
		root.canvas_cull_mask = 2
		view.setup(eye,args[2])
		RenderingServer.frame_post_draw.connect(picture)
	process_frame.connect(measure)
	var success := await road()
	mark("road end")
	shot = ""
	if success: success = await roof()
	mark("roof end")
	shot = ""
	process_frame.disconnect(measure)
	if view:
		RenderingServer.frame_post_draw.disconnect(picture)
		view.free()
	if trace: trace.close()
	verify(transition_count==4 and success,"all filmed edges")
	await stop_host()
	print("FIELD ROUTE failures=",failures," swaps=",transition_count," frames=",frame_id," peak_step=",peak_step)
	quit(1 if failures else 0)
