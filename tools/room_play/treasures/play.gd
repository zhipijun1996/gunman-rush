extends SceneTree
## Play through the shared host and normal input router. The only extra camera
## is a separate, non-replay mode for the full-room reference.
const Stage = preload("res://game/room_play/stage/host.gd")
const Record = preload("res://game/room_play/stage/record.gd")
const Replay = preload("res://game/room_play/replay.gd")
var host := Stage.new()
var record: Record
var replay := Replay.new()
var stopped := false
var packet := ""
var sent := -1

func _initialize() -> void:
	call_deferred("_start")

func _fail(reason: String) -> void:
	stopped = true
	if replay.path: replay.finish()
	push_error(reason)
	quit(1)

func _start() -> void:
	var args := OS.get_cmdline_user_args()
	seed(86)
	Engine.max_physics_steps_per_frame = 1
	host.start_room = args[0]
	host.start_edge = args[1]
	host.scripted = true
	host.boundary.connect(func(edge): _fail("Reached play boundary " + edge))
	root.add_child(host)
	current_scene = host
	if host.last_error or not host.active: return _fail("Launch: "+host.last_error)
	print("ROOM ",host.active.room.room_id," ",host.active.state.value.entry," ",host.active_doc.bounds)
	if args.size() == 3:
		await _panorama(args[2])
		return
	var error := replay.setup(args[2],args[3])
	if error: return _fail(error)
	record = Record.new()
	record.process_mode = Node.PROCESS_MODE_ALWAYS
	host.add_child(record)
	packet = args[4]
	record.setup(host,{"visible":not packet.is_empty()})
	if packet: RenderingServer.frame_post_draw.connect(_frame)
	physics_frame.connect(_drive)
	process_frame.connect(_observe)

func _panorama(path: String) -> void:
	var bounds := FixedWorldProvider.rect(host.active_doc.bounds)
	var origin := bounds.position.floor()
	var dims := Vector2i(bounds.end.ceil()-origin)
	root.content_scale_size = dims
	root.size = dims
	var camera := Camera2D.new()
	host.add_child(camera)
	camera.position = origin + Vector2(dims)*0.5
	camera.make_current()
	host.game_hud.set_overlay_hidden(true)
	host.active.equipment_menu.hide()
	host.room_title.hide()
	host.notice.hide()
	for i in 5:
		await physics_frame
		host.tick += 1
	camera.force_update_scroll()
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var center := camera.get_screen_center_position()
	print("PANORAMA ",image.get_size()," center ",center)
	if image.get_size() != dims or not center.is_equal_approx(camera.position):
		return _fail("Panorama bounds mismatch")
	if image.save_png(path) != OK: return _fail("Cannot save panorama")
	await host.active.audio_service.shutdown()
	host.free()
	quit()

func _drive() -> void:
	if stopped: return
	host.tick += 1
	var c := host.active.controller
	var active := c.active and not paused
	replay.drive(c.router,active)
	if active:
		var keys: String = replay.commands[replay.segment][1]
		c.router.set_look_axis(Replay.SOURCE,int("S" in keys)-int("U" in keys))

func _observe() -> void:
	if stopped or host.tick < 0: return
	if packet: RenderingServer.render_loop_enabled = host.tick % 2 == 0
	var done := record.observe(replay)
	var s := host.active
	var row: Dictionary = replay.trace.back()
	row.entry = s.state.value.entry
	row.flags = s.state.value.flags.duplicate()
	row.receipts = s.state.value.receipts.keys()
	row.W = s.controller.traversal.wall_enabled
	row.D = s.controller.traversal.double_enabled
	row.segment = replay.segment
	row.paused = paused
	row.error = host.last_error
	if host.notice.visible: row.notice = host.notice.text
	if done:
		stopped = true
		var error := replay.finish()
		if error: return _fail(error)
		print("TRACE_COMPLETE ",replay.trace.size())
		quit()

func _frame() -> void:
	if host.tick < 0 or host.tick % 2 or sent == host.tick: return
	# Single-slot stream with backpressure. Python reads only closed packets.
	var deadline := Time.get_ticks_msec()+30000
	while FileAccess.file_exists(packet):
		if Time.get_ticks_msec()>deadline: return _fail("Video consumer stalled")
		OS.delay_msec(2)
	var image := root.get_texture().get_image()
	if image.get_size() != Vector2i(1280,720): return _fail("Unexpected viewport")
	var file := FileAccess.open(packet+".part",FileAccess.WRITE)
	if not file: return _fail("Cannot open video packet")
	file.store_32(host.tick)
	file.store_buffer(image.save_jpg_to_buffer(.96))
	file.close()
	if DirAccess.rename_absolute(packet+".part",packet) != OK: return _fail("Cannot send video packet")
	sent = host.tick
