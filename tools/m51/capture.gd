extends "res://tests/m5/take.gd"
## External Movie Maker harness. Input, route, save and trace come from M5.
## Rendering is disabled outside the review window. The AVI still includes
## every process frame and its original audio, including the unused preroll.
var last_phase := ""

func _initialize() -> void:
	RenderingServer.render_loop_enabled = mode == "full"
	RenderingServer.frame_post_draw.connect(_track_frame)
	super._initialize()

func _track_frame() -> void:
	print("DRAW ",Engine.get_process_frames())

func record() -> void:
	super.record()
	if mode == "nest":
		RenderingServer.render_loop_enabled = index >= 1460 and index < 2080
	if host.active.room.room_id == "P06":
		var phase: String = host.active.get_node("Plains06").ferry.phase
		if phase != last_phase:
			print("PHASE ",phase," tick=",index," frame=",Engine.get_process_frames())
			last_phase = phase

func run() -> void:
	if mode not in ["chest-old","chest-new"]:
		await super.run()
		return
	root.add_child(launcher)
	if not await launcher.enter("P06"):
		push_error("Cannot enter P06")
		quit(1)
		return
	host = launcher.host
	var camera := host.active.camera
	camera.set_physics_process(false)
	camera.global_position = Vector2(495,1475)
	camera.force_update_scroll()
	_hide_layers(root)
	var samples := []
	for i in 3:
		var sprite := WorldCoinChest.Art.new()
		host.active.room.add_child(sprite)
		sprite.configure(WorldCoinChest.tier([5,20,40][i]),Vector2(375+120*i,1545))
		if mode == "chest-old":
			sprite.texture = preload("res://assets/objects/chests/coin_chest_motion.png")
		samples.append(sprite)
		print("SAMPLE ",i," ",sprite.position," ",sprite.texture.resource_path)
	for i in 6: await physics_frame
	RenderingServer.render_loop_enabled = true
	for i in 3: await RenderingServer.frame_post_draw
	print("CHESTS center=",camera.get_screen_center_position()," zoom=",camera.zoom)
	for i in 90:
		await process_frame
		if i == 0: print("CHESTS START ",Engine.get_process_frames())
		if i in [18,36,54]:
			var slot := int(i/18)-1
			samples[slot].play_open()
			GameAudio.cue(samples[slot],&"chest_reveal")
			print("OPEN ",slot," ",Engine.get_process_frames())
		await RenderingServer.frame_post_draw
		if i in [10,81]:
			var file := "closed" if i == 10 else "opened"
			root.get_texture().get_image().save_png(target+"/"+file+".png")
			print("POSE ",file," ",Engine.get_process_frames())
	print("CHESTS END ",Engine.get_process_frames())
	RenderingServer.render_loop_enabled = false
	await preload("res://tests/world_audio_cleanup.gd").drain(launcher.shell)
	launcher.queue_free()
	for i in 3: await physics_frame
	quit()
