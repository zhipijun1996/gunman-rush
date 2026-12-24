extends SceneTree
## Reuse the play host, keyboard/mouse replay and stage trace. Additional
## commands are touch events on visible content menu buttons.
const Stage = preload("res://game/room_play/stage/host.gd")
const Record = preload("res://game/room_play/stage/record.gd")
const Replay = preload("res://game/room_play/replay.gd")
var host := Stage.new()
var record := Record.new()
var replay := Replay.new()
var tap := Vector2.INF
var stopped := false
var picks := {}
var still_path := ""

func _initialize() -> void:
	call_deferred("_start")

func _fail(reason: String) -> void:
	stopped = true
	if replay.path: replay.finish()
	push_error(reason)
	quit(1)

func _start() -> void:
	var args := OS.get_cmdline_user_args()
	var error := replay.setup(args[0], args[1])
	if error: return _fail(error)
	seed(86)
	Engine.max_physics_steps_per_frame = 1
	host.start_room = args[3]
	host.start_edge = args[4]
	host.scripted = true
	if args[5]:
		host.slot = args[6]
		var target := "user://plains_m13_%s.json" % host.slot
		if DirAccess.copy_absolute(args[5], ProjectSettings.globalize_path(target)) != OK:
			return _fail("Cannot stage isolated native save")
	host.boundary.connect(func(edge): _fail("Reached play boundary " + edge))
	root.add_child(host)
	current_scene = host
	if host.last_error or not host.active: return _fail("Launch: "+host.last_error)
	record.process_mode = Node.PROCESS_MODE_ALWAYS
	host.add_child(record)
	if args.size() > 7:
		for t in args[7].split(","): picks[int(t)] = true
		still_path = args[2]
		record.setup(host, {"visible":false})
		RenderingServer.frame_post_draw.connect(_still)
	else:
		record.setup(host, {"frames":args[2],"visible":not args[2].is_empty(),"step":2})
	physics_frame.connect(_drive)
	process_frame.connect(_observe)

func _still() -> void:
	if not picks.erase(host.tick): return
	var image := root.get_texture().get_image()
	var path := still_path+"/%04d.jpg" % host.tick
	if image.save_jpg(path,.96) != OK: _fail("Write failed: "+path)

func _touch(down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 4
	event.position = tap
	event.pressed = down
	root.push_input(event,true)

func _press(text: String) -> void:
	var sites := host.active.content_sites
	var equipment := host.active.equipment_menu
	var buttons := []
	if sites and sites.menu and sites.menu.visible_panel():
		buttons = sites.menu.choices.get_children() + [sites.menu.dismiss]
	elif equipment.panel.is_visible_in_tree():
		buttons = [equipment.rest]
	else:
		return _fail("No menu for "+text+" at tick "+str(host.tick))
	if text.begins_with("#"):
		var id := text.substr(1)
		if not sites.rows.has(id): return _fail("Site not found: "+id)
		text = WorldContentSites.title(sites.rows[id].data)
	for button: Button in buttons:
		if button.text != text or button.disabled or not button.is_visible_in_tree(): continue
		tap = button.get_global_transform_with_canvas() * (button.size * 0.5)
		if not root.get_visible_rect().has_point(tap): return _fail("Offscreen button "+text)
		_touch(true)
		return
	_fail("No enabled button "+text+" at tick "+str(host.tick))

func _drive() -> void:
	if stopped: return
	host.tick += 1
	if replay.remaining == 0 and replay.segment + 1 >= replay.commands.size(): return _fail("Playback exhausted")
	if tap != Vector2.INF:
		_touch(false)
		tap = Vector2.INF
	var first := replay.remaining == 0
	var c := host.active.controller
	var active := c.active and not paused
	var keys: String = replay.commands[replay.segment + int(first)][1]
	var click := keys.begins_with("@")
	replay.drive(c.router,active and not click)
	if first and click: _press(keys.substr(1))
	if active and not click:
		c.router.set_look_axis(Replay.SOURCE,int("S" in keys)-int("U" in keys))

func _observe() -> void:
	if stopped or host.tick < 0: return
	if still_path: RenderingServer.render_loop_enabled = picks.has(host.tick)
	var done := record.observe(replay)
	var s := host.active
	var row: Dictionary = replay.trace.back()
	row.entry = s.state.value.entry
	row.interior = s.interior_id
	row.flags = s.state.value.flags.duplicate()
	row.receipts = s.state.value.receipts.keys()
	row.W = s.controller.traversal.wall_enabled
	row.D = s.controller.traversal.double_enabled
	row.segment = replay.segment
	row.paused = paused
	row.error = host.last_error
	if host.notice.visible: row.notice = host.notice.text
	if s.content_sites:
		var menu := s.content_sites.menu
		if menu and menu.visible_panel():
			row.menu = [menu.heading.text,menu.message.text]
			for b: Button in menu.choices.get_children(): row.menu.append(b.text)
	if s.equipment_menu and s.equipment_menu.panel.is_visible_in_tree():
		row.menu = [s.equipment_menu.title.text,s.equipment_menu.rest.text]
	if is_instance_valid(s.rest_sequence) and s.rest_sequence.active:
		row.rest_phase = s.rest_sequence.phase
	if s.room.room_id == "P08":
		row.town_return = s.get_meta(&"town_return",false)
		var shutter := s.get_node_or_null("CourtyardShutter") as StaticBody2D
		if shutter: row.shutter = shutter.collision_layer
	if done:
		stopped = true
		var error := replay.finish()
		if error: return _fail(error)
		print("P08_TRACE_COMPLETE ",replay.trace.size())
		quit()
