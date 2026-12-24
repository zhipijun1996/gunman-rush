extends SceneTree
## Fresh isolated save, ordinary ground acquisition, then the P06 road at d006.
var shell: WorldShell
var host: WorldGameHost
var device := OS.get_environment("A7_DEVICE")
var mode := OS.get_environment("A7_MODE")
var folder := OS.get_environment("A7_OUT")
var damage: Array = []
var shots: Array = []

func ticks(count: int) -> void:
	for i in count: await physics_frame

func on_room(id: String) -> void:
	var s := host.active
	s.policy.batch_resolved.connect(on_damage)
	s.controller.shoot_ability.shot_fired.connect(on_shot)
	if device == "touch": s.touch_controls.set_enabled(true)
	if id != "P07": return
	# Boundary probes also enter via room_changed, sometimes with the stock copy.
	var draft := "res://arena7/room.json"
	if OS.get_environment("A7_STOCK") != "1" and FileAccess.file_exists(draft) \
			and FileAccess.get_sha256(draft) == FileAccess.get_sha256("res://rooms/world/P07.json"):
		mount_extension(s,"carrier")
		mount_extension(s,"flock")
		mount_extension(s,"framing")
	if OS.get_environment("A7_SLATE") != "0": mount_extension(s,"slate")

func mount_extension(s: OrdinaryRoomSession, module: String) -> void:
	var path := "res://arena7/%s.gd" % module
	if not FileAccess.file_exists(path): return
	var extension: Node = load(path).new()
	extension.name = module.capitalize() + "7"
	s.add_child(extension)
	extension.attach(s)
	print("P07 attached ",extension.name)

func on_damage(batch: Array[DamageResult]) -> void:
	for hit in batch:
		damage.append([hit.request.source_id,hit.request.target_id,hit.hp_lost])

func on_shot(direction: Vector2, id: int) -> void:
	shots.append([id,direction.x,direction.y])

func enter() -> bool:
	shell = preload("res://game/application/world_shell.tscn").instantiate()
	shell.storage = PlayableWorldSave.new()
	shell.storage.configure_world("user://arena7_%s.json" % Time.get_ticks_usec(), false)
	root.add_child(shell)
	await ticks(12)
	shell.request_new_game()
	await ticks(8)
	host = shell.world
	if not host or not await preload("res://tests/plains_start_input.gd").take_ground_gun(host):
		return false
	host.enter_room("P06","d006")
	await ticks(12)
	if host.active.room.room_id != "P06" or not host.active.player.is_on_floor(): return false
	var road := preload("res://tests/plains_touch_driver.gd").new()
	road.attach(host.active)
	host.room_changed.connect(on_room)
	road.move(1)
	for i in 240:
		await physics_frame
		if host.active.room.room_id == "P07" and not host.crossing:
			for j in 140:
				await physics_frame
				if host.active.player.is_on_floor():
					return host.active.state.value.entry == "d006" and host.active.state.has("gun")
	return false
