extends SceneTree
## godot --path production --script res://game/room_play/run.gd -- [P02 left]
## Add KEYS.json TRACE.json at --fixed-fps 60. Only archived inputs use legacy.
const Visit = preload("session.gd")
const Replay = preload("replay.gd")
const Stage = preload("stage/host.gd")
const Record = preload("stage/record.gd")
var stage: Stage
var record: Record
var view_held := false
var switches := []
const Document = "res://rooms/play/%s.json"
var visit: Visit
var replay: Replay
var options: Dictionary
var carry: Dictionary
var visits := {}
var next_room: Array
var server := ""
var stopped := false
var retry_held := false
var retry_pending := false

func _initialize() -> void:
	call_deferred("_start")

func _start() -> void:
	var args := Array(OS.get_cmdline_user_args())
	if args.size() == 1 and args[0].begins_with("server="):
		server = args[0].trim_prefix("server=")
		_poll()
	else:
		if args.is_empty(): args = ["P01","wake","slot=local"]
		_prepare(args)

func _poll() -> void:
	while not FileAccess.file_exists(server):
		OS.delay_msec(5)
	var args = JSON.parse_string(FileAccess.get_file_as_string(server))
	DirAccess.remove_absolute(server)
	if args == ["quit"]:
		quit()
	elif not args is Array or args.size() < 4:
		_fail("Server expects [room, entry, input, output, ...]")
	else:
		_prepare(args)

func _fail(reason: String) -> void:
	stopped = true
	push_error(reason)
	quit(1)

func _prepare(args: Array) -> void:
	var id: String = args[0] if args.size() else "P01"
	var entry: String = args[1] if args.size() > 1 else ""
	replay = null
	switches = []
	next_room = []
	stopped = false
	visits = {}
	var scripted: bool = args.size() > 3 and not "=" in args[2] and args[2] not in ["W","D","H","Q","discovered","world","legacy"]
	if scripted:
		replay = Replay.new()
		var error := replay.setup(args[2],args[3])
		if error: return _fail(error)
		Engine.max_physics_steps_per_frame = 1
	var flags := args.slice(4 if scripted else 2)
	options = {"visible":not scripted or "capture" in flags, "replay":scripted,
		"chain":not scripted or "chain" in flags, "nocache":"nocache" in flags}
	carry = {"W":"W" in flags, "D":"D" in flags, "H":"H" in flags, "Q":"Q" in flags,
		"discovered":"discovered" in flags}
	for arg: String in flags:
		var pair := arg.split("=",true,1)
		if pair.size() != 2: continue
		match pair[0]:
			"hp","ammo","energy","coins","gear": carry[pair[0]] = pair[1]
			"progress","filter","frames","map","step","view","slot": options[pair[0]] = pair[1]
			"camera": options.curve = JSON.parse_string(FileAccess.get_file_as_string(pair[1]))
			"toggle":
				for at in pair[1].split(","):
					if not at.is_valid_int() or int(at) < 0: return _fail("Invalid toggle tick")
					switches.append(int(at))
			"from": options.from = maxi(0,int(pair[1]))
	if options.get("view","") not in ["","geometry"]:
		return _fail("Unknown view")
	if (carry.H or carry.Q) and (options.has("slot") or "legacy" in flags):
		return _fail("H and Q require a world run without a save slot")
	if "legacy" in flags and ("world" in flags or options.has("slot") or Stage.ENTRIES.has(id) or Stage.RECEIVERS.has(id) or id == "P12"):
		return _fail("Legacy inputs require a compact room without a world slot")
	if "legacy" not in flags:
		if not _launch(id,entry): return
	elif not _arrive(id,entry): return
	physics_frame.connect(_drive)
	process_frame.connect(_observe)

func _arrive(id: String, entry: String) -> bool:
	if visit:
		root.remove_child(visit)
		visit.queue_free()
	seed(86)
	if not id.is_valid_identifier() or not FileAccess.file_exists(Document % id):
		_fail("Unknown room: "+id)
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(Document % id))
	if not data is Dictionary or data.get("id") != id:
		_fail("Invalid room: "+id)
		return false
	if entry.is_empty(): entry = data.entrance.keys()[0]
	entry = data.get("aliases",{}).get(entry,entry)
	visit = Visit.new()
	root.add_child(visit)
	current_scene = visit
	options.offset = replay.trace.size() if replay else 0
	var error := visit.build(data,entry,carry,options)
	if error:
		_fail(error)
		return false
	stopped = false
	return true

func _launch(id: String, entry: String, memory: Stage.Retry = null) -> bool:
	if stage:
		root.remove_child(stage)
		stage.queue_free()
	seed(86)
	stage = Stage.new()
	stage.storage = memory
	stage.start_room = id
	stage.start_edge = entry
	stage.slot = options.get("slot","")
	stage.wall_climb = carry.get("W",false)
	stage.double_jump = carry.get("D",false)
	stage.grapple = carry.H
	stage.recoil_guard = carry.Q
	stage.nocache = options.nocache
	stage.scripted = options.replay
	stage.geometry = options.get("view") == "geometry"
	stage.boundary.connect(func(edge):
		var room := stage.active.room.room_id
		if replay and (Stage.RETURN_ROOMS.has(room) or room in ["P12","P09"]):
			stage.boundary_edge = edge
			_freeze()
		else: _stop("已到试玩边界  "+edge))
	root.add_child(stage)
	current_scene = stage
	if stage.last_error or not stage.active:
		_fail("Cannot enter "+id+" "+stage.last_error)
		return false
	if replay:
		record = Record.new()
		stage.add_child(record)
		record.setup(stage,options)
	stopped = false
	return true

func _toggle() -> void:
	options.view = "" if options.get("view") == "geometry" else "geometry"
	var geometry: bool = options.view == "geometry"
	if stage: stage.select(geometry)
	elif options.visible: Visit.Views.select(visit.room,geometry)

func _drive() -> void:
	if not replay:
		var retry := Input.is_key_pressed(KEY_F5)
		if retry and not retry_held and not paused: retry_pending = true
		# A landing probe still awaits physics frames on the old host.
		# Restart only after the crossing has committed or rolled back.
		if retry_pending and not paused and (not stage or not stage.crossing):
			retry_pending = false
			if stage:
				if not _launch(stage.active.room.room_id,stage.active.state.value.entry,stage.retry_memory()): return
			else:
				next_room = [visit.data.id, visit.entry]
		retry_held = retry
		var swap := Input.is_key_pressed(KEY_F6)
		if swap and not view_held: _toggle()
		view_held = swap
	elif replay.trace.size() in switches:
		_toggle()
	if stage:
		if stopped: return
		stage.tick += 1
		if replay: replay.drive(stage.active.controller.router,stage.active.controller.active and not paused)
		return
	if not next_room.is_empty():
		var target := next_room
		next_room = []
		if not _arrive(target[0],target[1]): return
	if stopped: return
	var active := visit.begin_tick()
	if replay: replay.drive(visit.controller.router,active)

func _observe() -> void:
	if stopped: return
	if stage:
		if not replay or stage.tick < 0: return
	else:
		if visit.tick < 0: return
		visit.finish_tick()
	if replay and (record.observe(replay) if stage else replay.observe(visit,options.chain)):
		var error := replay.finish()
		if error: return _fail(error)
		if server.is_empty():
			quit()
		else:
			physics_frame.disconnect(_drive)
			process_frame.disconnect(_observe)
			current_scene.queue_free()
			visit = null
			stage = null
			record = null
			RenderingServer.render_loop_enabled = true
			call_deferred("_poll")
		return
	if stage: return
	visit.events = []
	if not options.chain: return
	if visit.controller.actor_resources.health.terminal:
		_stop("倒下了")
	elif visit.passage:
		if visit.data.links.has(visit.passage):
			next_room = visit.data.links[visit.passage]
			carry = visit.resources_at_exit()
			# Only travel resources transfer. Local pickups and discovery
			# resume on re-entry to their own room within this run.
			visits[visit.data.id] = {}
			for key in ["coins","gear","discovered"]:
				visits[visit.data.id][key] = carry[key]
				carry.erase(key)
			carry.merge(visits.get(next_room[0],{}))
		else:
			_stop("已到试玩边界  "+visit.passage)

func _freeze() -> void:
	# The boundary freezes this instance until F5 replaces it. Actors and
	# projectiles with their own pausable mode must stop with their bodies.
	for node in current_scene.find_children("*","",true,false):
		if node.process_mode == Node.PROCESS_MODE_PAUSABLE:
			node.process_mode = Node.PROCESS_MODE_INHERIT
	current_scene.process_mode = Node.PROCESS_MODE_DISABLED

func _stop(message: String) -> void:
	if replay:
		_fail("Chain ended before input: "+message)
		return
	stopped = true
	_freeze()
	var overlay := CanvasLayer.new()
	overlay.layer = 20
	current_scene.add_child(overlay)
	var label := Label.new()
	label.text = message+"    F5  重试本房"
	label.add_theme_font_override("font",EquipmentMenu.UI_FONT)
	label.add_theme_font_size_override("font_size",22)
	label.add_theme_color_override("font_outline_color",Color("193847"))
	label.add_theme_constant_override("outline_size",10)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	overlay.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
