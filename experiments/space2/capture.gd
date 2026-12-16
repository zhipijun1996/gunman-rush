extends SceneTree
## Capture directly from the game viewport. Capture at 30 fps with the production 60 Hz physics rate.
var atlas := OS.get_cmdline_user_args().has("--atlas")
var raised := OS.get_cmdline_user_args().has("--raised")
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
	if raised:
		# Simulate the same route at 60 Hz. Only draw the full-size viewport once the lift is usable.
		RenderingServer.render_loop_enabled = false
		process_frame.connect(_watch_lift)
	RenderingServer.frame_post_draw.connect(frame)

func _watch_lift() -> void:
	if room.mechanism.shortcut_open:
		process_frame.disconnect(_watch_lift)
		RenderingServer.render_loop_enabled = true
	elif room.exit_id or room.tick > 6000:
		push_error("Route did not open the high crossing")
		quit(2)

func frame() -> void:
	rendered += 1
	if atlas:
		if rendered != 5:
			return
		var img := root.get_texture().get_image()
		print("ROOM MAP ", img.get_size(), " transform ", root.canvas_transform)
		quit(img.save_png(OS.get_environment("SPACE_OUT").path_join("raised.png" if raised else "atlas.png")))
	else:
		var file := folder.path_join("%05d.jpg" % (rendered - 1))
		if root.get_texture().get_image().save_jpg(file, 0.95) != OK:
			push_error("Cannot capture " + file)
			quit(2)
