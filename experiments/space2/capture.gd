extends SceneTree
## Capture directly from the game viewport. Capture at 30 fps with the production 60 Hz physics rate.
var atlas := OS.get_cmdline_user_args().has("--atlas")
var shot := "atlas"
var folder := OS.get_environment("SPACE_FRAMES")
var rendered := 0
var room

func _initialize() -> void:
	launch.call_deferred()

func launch() -> void:
	if atlas:
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		root.size = Vector2i(4720,2720)
	room = load("res://space2/main.tscn").instantiate()
	root.add_child(room)
	current_scene = room
	if atlas:
		room.camera.zoom = Vector2(1.6,1.6)
		room.camera.force_update_scroll()
	for state in ["raised", "reunion"]:
		if OS.get_cmdline_user_args().has("--" + state):
			shot = state
	if shot != "atlas":
		# Wait for the real input replay to reach this state. No forced flags.
		RenderingServer.render_loop_enabled = false
		process_frame.connect(_watch_state)
	RenderingServer.frame_post_draw.connect(frame)

func _watch_state() -> void:
	var reached := false
	if shot == "reunion":
		reached = room.ferry.saved and room.ferry.phase == "home"
	else:
		reached = room.mechanism.shortcut_open
	if reached:
		process_frame.disconnect(_watch_state)
		RenderingServer.render_loop_enabled = true
	elif room.exit_id or room.tick > 6000:
		push_error("Route did not reach %s" % shot)
		quit(2)

func frame() -> void:
	rendered += 1
	if atlas:
		if rendered != 5:
			return
		var img := root.get_texture().get_image()
		print("ROOM MAP ", img.get_size(), " transform ", root.canvas_transform)
		quit(img.save_png(OS.get_environment("SPACE_OUT").path_join(shot + ".png")))
	else:
		var file := folder.path_join("%05d.jpg" % (rendered - 1))
		if root.get_texture().get_image().save_jpg(file, 0.95) != OK:
			push_error("Cannot capture " + file)
			quit(2)
