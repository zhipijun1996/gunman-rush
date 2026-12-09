extends SceneTree
## From the repository root, run the normal Godot launcher with
## --path production --script "$PWD/tools/room_review/play_candidate.gd" -- ROOM DOOR
## The isolated trial starts with the service gun. Add --hook for a return visit
## with H, or --smoke to verify the receiving door and exit without playing.

const RECORDS := "docs/project/worklines/room_rebuild/rooms"
const Opening := preload("res://tests/plains_start_input.gd")

class CandidateHost extends WorldGameHost:
	var candidates: Dictionary = {}

	func read_destination(id: String) -> Dictionary:
		if candidates.has(id):
			return candidates[id].duplicate(true)
		return super.read_destination(id)

var host: CandidateHost
var closing := false
var slot := "user://candidate_trial_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]

func _initialize() -> void:
	launch.call_deferred()

func load_candidates(candidates: Dictionary) -> String:
	var repo := ProjectSettings.globalize_path("res://").trim_suffix("/").get_base_dir()
	var records := repo.path_join(RECORDS)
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
		candidates[doc.room_id] = doc
	return ""

func launch() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		await finish(2, "用法 ROOM DOOR [--hook] [--smoke]")
		return
	for flag in args.slice(2):
		if flag not in ["--hook", "--smoke"]:
			await finish(2, "未知参数 " + flag)
			return
	var candidates := {}
	var error := load_candidates(candidates)
	if not error.is_empty():
		await finish(1, error)
		return
	var room := args[0].to_upper()
	var door := args[1]
	if not candidates.has(room):
		await finish(2, "可试玩的候选房 " + str(candidates.keys()))
		return
	var exits: Dictionary = candidates[room].exits
	if not exits.has(door):
		await finish(2, room + " 可用入口 " + str(exits.keys()))
		return
	if DisplayServer.get_name() == "headless" and not args.has("--smoke"):
		await finish(2, "手动试玩需要图形窗口。无显示验证请加 --smoke")
		return
	host = CandidateHost.new()
	host.candidates = candidates
	var profile := PlayableWorldSave.new()
	profile.configure_world(slot, false)
	host.storage = profile
	root.title = "失序之钟 · 候选试玩 " + room
	root.add_child(host)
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
		await finish(1, "候选入口未接通 " + host.last_error)
		return
	var arrival := host.active.player.position
	for frame in 12:
		await physics_frame
	if host.active.room.room_id != room or not host.active.controller.shoot_ability.enabled or host.active.controller.traversal.has_capability(&"grapple") != with_hook:
		await finish(1, "角色实际所在房间或装备与预设不符")
		return
	var loadout := "基础枪 + H" if with_hook else "基础枪"
	print("CANDIDATE READY ", room, " ", door, " ", arrival, " / ", loadout, " / 隔离存档 ", slot)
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
