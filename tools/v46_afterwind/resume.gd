extends SceneTree
# Run in a second process against the isolated save produced by smoke.gd.
func _initialize():
	call_deferred("run")
func run():
	var game=load("res://bell/main.tscn").instantiate()
	root.add_child(game)
	for j in 32:await physics_frame
	var ok=game.room==1 and game.has(1) and game.seeds&2 and game.now=="drive" and game.lift>.99
	print("AFTERWIND RESUME ok=",bool(ok)," room=",game.room," deck=",game.now," flags=",game.flags," seeds=",game.seeds)
	await game.session.audio_service.shutdown()
	for channel in game.music.get_children():channel.stop()
	for j in 20:await physics_frame
	game.queue_free()
	# Allow the audio thread to drain even with a fixed, accelerated simulation.
	for j in 12:
		OS.delay_msec(12)
		await process_frame
	for j in 6:await physics_frame
	quit(0 if ok else 1)
