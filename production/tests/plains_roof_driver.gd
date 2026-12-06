extends "res://tests/plains_route_driver.gd"
## Tests use real touch input in the shipping world. A caller can retain a short
## section of the same route for visual review using --frames= and --clip=.
var capture_dir := ""
var capture_segment := ""
var capturing := false
var saved_frames := 0
var working_room := ""

func proof(condition: bool, label: String) -> bool:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL ",working_room," ",label," at ",host.active.player.position," error ",host.last_error)
	else:
		print("PASS ",working_room," ",label)
	return condition

func frame_drawn() -> void:
	if capturing and Engine.get_physics_frames()%2==0:
		var image:=root.get_texture().get_image()
		image.resize(800,450,Image.INTERPOLATE_NEAREST)
		image.save_jpg(capture_dir+"/%04d.jpg"%saved_frames,0.85)
		saved_frames+=1

func record(segment: String) -> void:
	capturing=not capture_dir.is_empty() and capture_segment==segment
	if not capture_dir.is_empty(): RenderingServer.render_loop_enabled=capturing

func configure_capture() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--frames="):capture_dir=arg.trim_prefix("--frames=")
		if arg.begins_with("--clip="):capture_segment=arg.trim_prefix("--clip=")
	if not capture_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(capture_dir)
		RenderingServer.frame_post_draw.connect(frame_drawn)
		RenderingServer.render_loop_enabled=false
func save_review_arrival(id: String) -> void:
	var destination := OS.get_environment("GUNMAN_REVIEW_ARRIVAL_" + id)
	if not destination.is_empty():
		if DirAccess.copy_absolute(ProjectSettings.globalize_path(slot), destination) != OK:
			push_error("Cannot preserve the authored arrival save: " + id)

func prepare(id: String,edge: String) -> bool:
	working_room=id
	configure_capture()
	await start_host()
	if not await preload("plains_start_input.gd").take_ground_gun(host):return proof(false,"opening service weapon")
	host.enter_room(id,edge)
	await ticks(14)
	return proof(host.active.room.room_id==id and host.last_error=="","enter the authored room")

func gain(id: String) -> bool:
	var state:=host.active.state
	var progress:=state.candidate()
	if not id in progress.flags: progress.flags.append(id)
	return state.commit(progress,state.revision)

func finish() -> void:
	capturing=false
	await process_frame
	await stop_host()
	for suffix in ["",".bak",".backup",".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+suffix))
	print("PLAINS ",working_room," failures=",failures," checks=",checks)
	quit(1 if failures else 0)
