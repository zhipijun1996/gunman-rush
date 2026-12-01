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

# The parent executes its complete control sequence through the second wave.
# Return false here after the photo so that its later combat steps are skipped.
var captured := false

func take_wave_two() -> bool:
	await cross_with_shuttle()
	check(captured, "survey the moving shuttle over the active low patrol")
	return false

func ride(shuttle: WorldShotRail, stop: int) -> bool:
	if stop != 1: return false
	t.fire(Vector2.RIGHT)
	t.move(1)
	await ticks(8)
	t.move(0)
	for frame in 110:
		await physics_frame
		if shuttle.moving_progress >= 0.15 and shuttle.carries_player() and separated_cast():
			await photograph("room", "phone-second_wave")
			captured = true
			return false
	return false

func separated_cast() -> bool:
	var session := host.active
	if not sealed() or fight.next_wave != 2:
		return false
	var actors := session.room.enemies
	for id in fight.waves[1]:
		if not actors.has(id) or actors[id].health.terminal:
			return false
	var reserve: EnemyActor = actors["reserve_grub"]
	var position := reserve.motor.global_position
	var sentry: EnemyActor = actors["ridge_lookout"]
	if position.distance_to(session.player.global_position) < 32:
		return false
	if position.x < 1146 or sentry.motor.global_position.y > position.y - 100:
		return false
	var corpse_positions: Array[Vector2] = []
	for id in fight.waves[0]:
		if not actors.has(id):
			continue
		var actor: EnemyActor = actors[id]
		if not actor.health.terminal:
			return false
		var remains := EnemyPresentationBinding.remains(actor.motor.get_node("Presentation"))
		if is_instance_valid(remains) and remains.visible:
			if position.distance_to(remains.global_position) < 37:
				return false
			corpse_positions.append(remains.global_position)
	print("P07 cast player=", session.player.global_position, " reserve=", position,
			" high sentry=", sentry.motor.global_position, " remains=", corpse_positions)
	return true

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
