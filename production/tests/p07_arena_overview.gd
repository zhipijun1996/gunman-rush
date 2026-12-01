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
	var members := host.active.room.enemies
	var apart := false
	t.jump(true)
	for i in 95:
		await physics_frame
		var hero:Vector2=host.active.player.position
		var hopper:Vector2=members["yard_hopper"].motor.position
		var reserve:Vector2=members["reserve_grub"].motor.position
		if hopper.y < 555 and reserve.distance_to(hero)>45 and hopper.distance_to(hero)>45:
			apart = true
			break
	t.jump(false)
	var visible_formation: bool = apart and sealed() and fight.next_wave==2 and fight.waves[1].size()==3
	for id: String in fight.waves[1]:
		visible_formation = visible_formation and members.has(id) and not members[id].health.terminal
	if check(visible_formation,"photograph both closed gates and all three live reinforcements"):
		await photograph("room","phone-second_wave")
	return false

func photograph(full_name: String, phone_name: String) -> void:
	# Pausing simulation preserves the same rendered performance across both views.
	paused = true
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(media_path.path_join(phone_name + ".png")) != OK:
		check(false, "save the ordinary phone camera")
		return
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
	for i in 4:
		await process_frame
		(host.active.get_node("PassageScenery") as WorldBackdrop).refresh()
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
