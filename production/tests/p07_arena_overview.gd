extends "res://tests/plains_p07.gd"
## Capture real P06→P07 arrival, or defeat wave one with the ordinary pistol.
## Run separately with -- --arrival (open), and without arguments (sealed).
## P07_REPLAY_OUTPUT selects the destination folder.

func run() -> void:
	RenderingServer.render_loop_enabled = false
	if media_path.is_empty():
		media_path = OS.get_user_data_dir().path_join("p07-arena-review")
	media_path = ProjectSettings.globalize_path(media_path)
	DirAccess.make_dir_recursive_absolute(media_path)
	if "--arrival" in OS.get_cmdline_user_args():
		if await approach():
			await photograph("room-open", "phone-arrival")
	else:
		await play()
	paused = false
	if is_instance_valid(shell):
		await preload("res://tests/world_audio_cleanup.gd").drain(shell)
		shell.queue_free()
	await ticks(3)
	quit(int(failures > 0))

# Observe the actual second bell. Both gates are closed and all three
# combatants have formed up on their real bodies after the spawn warning.
func take_wave_two() -> bool:
	if not await drive(SECOND.slice(0,2)): return false
	t.move(0)
	for frame in 24:
		if fight.next_wave == 2: break
		await physics_frame
		observe()
	var members := host.active.room.enemies
	var ready: bool = fight.next_wave == 2 and sealed() and fight.waves[1].size() == 3
	for id: String in fight.waves[1]:
		ready = ready and members.has(id) and not members[id].health.terminal
	if check(ready, "photograph both closed gates and all three live reinforcements"):
		# Let the actors sample their first pose and the plunge acquire its mark.
		await ticks(2)
		await photograph("room","phone-second_wave")
	return false

func photograph(full_name: String, phone_name: String) -> void:
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(media_path.path_join(phone_name + ".png")) != OK:
		check(false, "save the ordinary phone camera")
		return
	# Capture the live HUD before freezing the scene for its full survey.
	paused = true
	var bounds := FixedWorldProvider.rect(host.active_doc.bounds)
	var raster := Vector2i(bounds.size)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = raster
	for layer: CanvasLayer in shell.find_children("*", "CanvasLayer", true, false):
		layer.hide()
	var survey := Camera2D.new()
	survey.process_mode = Node.PROCESS_MODE_ALWAYS
	host.active.add_child(survey)
	survey.position = bounds.get_center()
	survey.make_current()
	survey.force_update_scroll()
	var art := host.active.get_node("Slate7")
	art.get_node("Vista").set_center(art.clock, survey.position)
	for i in 4:
		await process_frame

	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if not check(image.get_size() == raster and (root.get_canvas_transform() * bounds.position).is_zero_approx(),
			"full survey has native raster and origin"):
		return
	var result := image.save_png(media_path.path_join(full_name + ".png"))
	print("ARENA OVERVIEW ", full_name, " native=", image.get_size(), " sealed=", sealed(),
			" wave=", fight.next_wave, " image=", result)
	if result != OK:
		check(false, "save native room survey")
