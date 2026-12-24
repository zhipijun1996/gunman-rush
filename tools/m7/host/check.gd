extends SceneTree

func _initialize() -> void:
	RenderingServer.render_loop_enabled = false
	run.call_deferred()

func run() -> void:
	var launch := preload("res://m7/entry.gd").new()
	root.add_child(launch)
	var ok := await launch.enter(OS.get_environment("M7_ROOM"), OS.get_environment("M7_ENTRY"))
	if ok:
		var session := launch.host.active
		print("M7 sample ",session.player.position," floor=",session.player.is_on_floor()," HP=",session.controller.actor_resources.health.current)
		var path := OS.get_environment("M7_STILL")
		if not path.is_empty():
			RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
			ok = root.get_texture().get_image().save_png(path) == OK
	await preload("res://tests/world_audio_cleanup.gd").drain(launch.shell)
	launch.queue_free()
	for i in 3: await physics_frame
	quit(0 if ok else 1)
