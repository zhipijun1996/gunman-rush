extends SceneTree
## From the repository root, run the normal Godot launcher with
## --path production --script "$PWD/tools/room_review/play_candidate.gd" -- ROOM DOOR
## The isolated trial starts with the service gun. Add --hook for a return visit
## with H, or --smoke to verify the receiving door without playing.
## A registered candidate takes precedence. Use --bound to play the bound world.
## Add --trace=/absolute/path/new.json to record a whole-room crossing.
## With --exit=DOOR, only a successful crossing to that door counts.

const RECORDS := "docs/project/worklines/room_rebuild/rooms"
const Opening := preload("res://tests/plains_start_input.gd")

class CandidateHost extends WorldGameHost:
	var candidates: Dictionary = {}

	func read_destination(id: String) -> Dictionary:
		if candidates.has(id):
			return candidates[id].duplicate(true)
		return super.read_destination(id)

var candidate_paths := {}
var host: CandidateHost
var closing := false
var slot := "user://candidate_trial_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]

func _initialize() -> void:
	launch.call_deferred()

func load_candidates(candidates: Dictionary) -> String:
	var repo := ProjectSettings.globalize_path("res://").trim_suffix("/").get_base_dir()
	var records := repo.path_join(RECORDS)
	if not DirAccess.dir_exists_absolute(records):
		return ""
	for filename in DirAccess.get_files_at(records):
		if filename.get_extension() != "json":
			continue
		var record = JSON.parse_string(FileAccess.get_file_as_string(records.path_join(filename)))
		if not record is Dictionary:
			return "无效的房间记录 " + filename
		var trial: Dictionary = record.get("trial", {})
		if not trial.has("room_document"):
			continue
		var path := repo.path_join(trial.room_document)
		if not FileAccess.file_exists(path) or FileAccess.get_sha256(path) != trial.get("room_document_sha256", ""):
			return "候选房源与记录不符 " + filename
		var doc := WorldRoomDocument.read(path)
		if doc.has("error") or doc.get("room_id", "") != filename.get_basename():
			return "无法装载候选 " + filename
		# A frozen review package must carry the textures used by the real host.
		var scenery: Dictionary = doc.get("scenery", {})
		var pieces: Array = scenery.get("pieces", []).duplicate()
		pieces.append(scenery.get("wall", {}))
		pieces.append(scenery.get("midground", {}))
		pieces.append({"texture": scenery.get("backdrop", "")})
		for piece: Dictionary in pieces:
			var asset: String = piece.get("texture", "")
			if not asset.is_empty() and not ResourceLoader.exists(asset, "Texture2D"):
				return "%s 缺少试玩场景贴图 %s" % [doc.room_id, asset]
		candidates[doc.room_id] = doc
		candidate_paths[doc.room_id] = path
	return ""

func loading_curtain(room: String) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = 120
	root.add_child(layer)
	var shade := ColorRect.new()
	shade.color = Color("#18232b")
	layer.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var message := Label.new()
	message.text = "正在准备 %s 试玩…" % room
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message.add_theme_font_override("font", EquipmentMenu.UI_FONT)
	shade.add_child(message)
	message.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return layer

func launch() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		await finish(2, "用法 ROOM DOOR [--bound] [--hook] [--smoke] [--trace=/path/new.json] [--exit=DOOR]")
		return
	var trace_path := ""
	var expected_exit := ""
	for flag in args.slice(2):
		if flag.begins_with("--trace=") and trace_path.is_empty() and flag.trim_prefix("--trace=").is_absolute_path():
			trace_path = flag.trim_prefix("--trace=")
			continue
		if flag.begins_with("--exit=") and expected_exit.is_empty() and flag.length() > 7:
			expected_exit = flag.trim_prefix("--exit=")
			continue
		if flag not in ["--hook", "--smoke", "--bound"]:
			await finish(2, "未知参数 " + flag)
			return
	if not expected_exit.is_empty() and trace_path.is_empty():
		await finish(2, "--exit 需要 --trace")
		return
	var candidates := {}
	if not args.has("--bound"):
		var error := load_candidates(candidates)
		if not error.is_empty():
			await finish(1, error)
			return
	var room := args[0].to_upper()
	var door := args[1]
	if DisplayServer.get_name() == "headless" and not args.has("--smoke"):
		await finish(2, "手动试玩需要图形窗口。无显示验证请加 --smoke")
		return
	host = CandidateHost.new()
	var candidate := candidates.has(room)
	if candidate:
		host.candidates = candidates
	var profile := PlayableWorldSave.new()
	profile.configure_world(slot, false)
	host.storage = profile
	root.title = "正在准备房间试玩 " + room
	var curtain := loading_curtain(room)
	root.add_child(host)
	var bound := host.catalog.room_document(room)
	if not candidate and not bound.ok:
		await finish(2, room + " 无候选或已绑定房源")
		return
	var source_path: String = candidate_paths[room] if candidate else bound.path
	var doc := host.read_destination(room)
	var exits: Dictionary = doc.get("exits", {})
	if not exits.has(door):
		await finish(2, room + " 可用入口 " + str(exits.keys()))
		return
	if not await Opening.take_ground_gun(host):
		await finish(1, "未能取得初始枪")
		return
	# Starting beyond a hidden passage reproduces the discovery already made on
	# its approach. The normal world gate still evaluates every later crossing.
	var contract: Dictionary = host.catalog.lookup("doors", door).row
	var discovery: Dictionary = contract.get("discovery", {})
	var state := host.active.state
	var progress := state.candidate()
	if room == discovery.get("target_room", ""):
		var event: String = discovery.get("event", "")
		if not event.is_empty() and event not in progress.flags:
			progress.flags.append(event)
	var with_hook: bool = args.has("--hook") or "H" in contract.get("requires", [])
	if with_hook and "H" not in progress.flags:
		progress.flags.append("H")
	if progress != state.candidate() and not state.commit(progress, state.revision):
		await finish(1, "未能还原所选入口的来向状态")
		return
	host.enter_room(room, door)
	if not host.last_error.is_empty() or host.active.room.room_id != room or host.active.state.value.entry != door:
		await finish(1, "房间入口未接通 " + host.last_error)
		return
	if not trace_path.is_empty():
		var tracer = load(get_script().resource_path.get_base_dir().path_join("candidate_route_trace.gd")).new()
		host.add_child(tracer)
		var err: Error = tracer.begin(host, room, door, source_path, trace_path, expected_exit)
		if err != OK:
			await finish(2, "无法开始路线记录 " + error_string(err) + " " + trace_path)
			return
	var arrival := host.active.player.position
	for frame in 12:
		await physics_frame
	if host.active.room.room_id != room or not host.active.controller.shoot_ability.enabled or host.active.controller.traversal.has_capability(&"grapple") != with_hook:
		await finish(1, "角色实际所在房间或装备与预设不符")
		return
	curtain.queue_free()
	root.title = "失序之钟 · " + room
	host.room_changed.connect(func(actual_room: String):
		root.title = "失序之钟 · " + actual_room
		print("PLAY ROOM ", actual_room))
	var loadout := "基础枪 + H" if with_hook else "基础枪"
	var label := "CANDIDATE" if candidate else "BOUND"
	print(label, " READY ", room, " ", door, " ", arrival, " / ", loadout, " / 隔离存档 ", slot)
	print("SOURCE ", source_path, " sha256=", FileAccess.get_sha256(source_path))
	if candidate and bound.ok:
		print("BOUND REFERENCE ", bound.path, " sha256=", FileAccess.get_sha256(bound.path))
	auto_accept_quit = false
	root.close_requested.connect(finish.bind(0))
	if args.has("--smoke"):
		await finish(0)

func finish(code: int, reason := "") -> void:
	if closing:
		return
	closing = true
	if not reason.is_empty():
		printerr(reason)
	if is_instance_valid(host):
		if is_instance_valid(host.active):
			await host.active.audio_service.shutdown()
		host.free()
	quit(code)

func _finalize() -> void:
	for suffix in ["", ".backup", ".corrupt", ".tmp"]:
		var path := ProjectSettings.globalize_path(slot + suffix)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
