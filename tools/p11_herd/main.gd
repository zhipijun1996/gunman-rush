extends SceneTree

const World = preload("res://world.gd")
var args := {}
var route := {}
var world
var log_file: FileAccess
var ticks := -1
var run_id := 0
var wallet := preload("res://wallet.gd").new()

func _initialize():
	Engine.physics_ticks_per_second = 60
	for arg in OS.get_cmdline_user_args():
		var pair := arg.split("=",true,1)
		if pair.size() == 2:
			args[pair[0]] = pair[1]
	if args.has("route"):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(args.route))
		if not parsed is Dictionary or not parsed.has("inputs"):
			push_error("Invalid route")
			quit(1)
			return
		route = parsed
	ticks = int(args.get("ticks",route.get("ticks",900 if args.has("route") else -1)))
	if args.has("log"):
		log_file = FileAccess.open(args.log, FileAccess.WRITE)
		if log_file == null:
			push_error("Could not open log " + args.log)
			quit(1)
			return
	root.title = "P11"
	if not wallet.prepare(preload("res://level.gd").RACK):
		push_error("P11 requires exactly one five-value coin")
		quit(1)
		return
	# Return tapes start after the outbound pickup, including its real receipt.
	if args.get("claimed","0") == "1" and not wallet.collect():
		quit(1)
		return
	start.call_deferred(int(args.get("port",route.get("port",2))))

func start(port: int):
	if world:
		world.free()
	run_id += 1
	world = World.new()
	root.add_child(world)
	current_scene = world
	world.setup(port, wallet, args, route, ticks >= 0)

func complete_tick():
	if log_file:
		var result: Dictionary = world.snapshot()
		result.run = run_id
		log_file.store_line(JSON.stringify(result))
	if world.tick + 1 == ticks:
		print("P11 ", JSON.stringify(world.snapshot()))
		if log_file: log_file.close()
		if DisplayServer.get_name() != "headless":
			_drain_audio.call_deferred()
		else:
			quit()

func _drain_audio():
	# Do not advance physics or append route samples during the mixer tail.
	world.process_mode = Node.PROCESS_MODE_DISABLED
	for voice in world.find_children("*","AudioStreamPlayer2D",true,false):
		voice.stop()
		voice.stream = null
	var audio := GameAudio.for_origin(world) as GameAudio
	if audio: await audio.shutdown()
	for i in 6: await process_frame
	quit()

func retry(port: int):
	start.call_deferred(port)
