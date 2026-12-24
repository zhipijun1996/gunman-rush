extends SceneTree
const Stage = preload("res://game/room_play/stage/host.gd")
func _initialize():
	call_deferred("_capture")
func _capture():
	seed(86)
	var host = Stage.new()
	host.start_room = "P12"
	host.start_edge = "bottom"
	host.scripted = true
	root.add_child(host)
	current_scene = host
	if host.last_error or not host.active:
		quit(1)
		return
	var dims = Vector2i(2075, 2300)
	root.content_scale_size = dims
	root.size = dims
	var camera = Camera2D.new()
	host.add_child(camera)
	camera.position = Vector2(dims)*.5
	camera.make_current()
	host.game_hud.set_overlay_hidden(true)
	host.active.equipment_menu.hide()
	host.room_title.hide()
	for i in 5:
		await physics_frame
		host.tick += 1
	camera.force_update_scroll()
	await RenderingServer.frame_post_draw
	var image = root.get_texture().get_image()
	var error = image.save_png(OS.get_cmdline_user_args()[0])
	print("P12 panorama ",image.get_size()," ",error, " ",camera.get_screen_center_position())
	await host.active.audio_service.shutdown()
	host.free()
	quit(0 if error==OK and image.get_size()==dims else 1)
