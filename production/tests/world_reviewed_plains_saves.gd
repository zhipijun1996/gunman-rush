extends SceneTree
## Native d7c183c0 checkpoints. P03 is the backup between collecting crest
## coins four and five. P08 comes from walking east after the P07 payout.
const FIXTURES := "res://tests/fixtures/pr175/"
const ShellScene := preload("res://game/application/world_shell.tscn")
var folder := "user://reviewed_plains_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
var failures := 0
var checks := 0

func _initialize() -> void: run.call_deferred()

func check(ok: bool, message: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL REVIEWED PLAINS ", message)
	return ok

func ticks(count: int) -> void:
	for i in count: await physics_frame

func install(id: String) -> PlayableWorldSave:
	var source := FIXTURES + id + ".json"
	var envelope: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(source))
	var store := PlayableWorldSave.new()
	store.configure_world(folder.path_join(id + ".json"), false, envelope.profile_id)
	check(DirAccess.copy_absolute(source, store.path) == OK, id + " copy issued checkpoint")
	return store

func on_title(store: PlayableWorldSave) -> WorldShell:
	var shell := ShellScene.instantiate() as WorldShell
	shell.storage = store
	root.add_child(shell)
	await process_frame
	return shell

func release(shell: WorldShell) -> void:
	await preload("world_audio_cleanup.gd").drain(shell)
	shell.free()
	await process_frame

func continued(id: String, gold: int) -> void:
	var slot := install(id)
	var bytes := FileAccess.get_file_as_bytes(slot.path)
	var old: Dictionary = JSON.parse_string(bytes.get_string_from_utf8()).payload
	var shell := await on_title(slot)
	shell.continue_game()
	await ticks(10)
	if not check(shell.page == &"play" and shell.world != null, id + " title Continue enters play"):
		await release(shell)
		return
	var host := shell.world
	var room := host.active
	check(room.room.room_id == id and room.state.value.entry == old.entry and room.player.is_on_floor(), id + " restores its real entry with support")
	check(room.state.value.receipts == old.receipts and room.state.value.flags == old.flags and room.state.value.rest == old.rest and room.services.ledger().gold == gold, id + " retains receipts, flags, rest and wallet")
	check(FileAccess.get_file_as_bytes(slot.path) == bytes, id + " Continue leaves the issued slot bytes untouched")
	match id:
		"P01":
			var chest := room.room.physical_action("p01_loft_coin_chest") as WorldCoinChest
			check(chest != null and chest.opened() and room.room.enemies.well_grub.health.terminal and room.services.ledger().drops.is_empty(), "P01 five loft coins and three from the defeated patrol stay paid")
			check(not room.state.value.mechanisms.has("culvert_seal") and not room.state.value.visited_states.P01.mechanisms.has("culvert_seal"), "remove the retired seal from active and cached P01")
		"P03":
			await partial_chest(room, old)
		"P05":
			var original := room.room.physical_action("scatter22_P05") as WorldCoinChest
			var orchard := room.room.physical_action("orchard_pocket_chest") as WorldCoinChest
			check(original != null and original.opened() and room.room.enemies.ditch_patrol.health.terminal, "P05 restored chest and patrol stay paid")
			check(orchard != null and not orchard.opened() and not room.room.enemies.orchard_watchman.health.terminal, "new orchard chest and guard remain available")
			if orchard:
				room.player.reset_at(orchard.position)
				await ticks(8)
				check(orchard.open_chest(room.state.revision) and orchard.opened() and not orchard.open_chest(room.state.revision), "new four-coin chest can be opened once after Continue")
		"P08":
			check(room.state.value.visited_states.P07.content_version != old.visited_states.P07.content_version, "unchanged P08 authenticates the cached P07 revision")
			room.controller.router.set_move_axis(-1)
			for frame in 240:
				await physics_frame
				if host.active != room and not host.crossing: break
			host.active.controller.router.set_move_axis(0)
			check(host.active.room.room_id == "P07" and host.active.state.value.entry == "d007" and host.last_error.is_empty(), "walk back across d007 from the unchanged neighbor")
	if id in ["P07", "P08"] and host.active.room.room_id == "P07":
		var fight: WorldRoomEncounter = host.active.encounters[0]
		check(fight.arena.cleared and fight.arena.entry_gate.active and fight.arena.exit_gate.active and not fight.battle_active(), "cleared P07 keeps both shutters open after the new wave roster")
		check(not fight.confirm() and not host.active.room.enemies.has("yard_hopper") and host.active.services.ledger().gold == 35 and host.active.state.value.receipts == old.receipts, "P07 cannot spawn the extra fighter or repay 35 on confirmation")
	await release(shell)
	check(FileAccess.get_file_as_bytes(FIXTURES + id + ".json") == bytes, id + " archive retains original bytes after play")

func partial_chest(room: OrdinaryRoomSession, old: Dictionary) -> void:
	var chest := room.room.physical_action("scatter22_P03") as WorldCoinChest
	var outstanding := "drop_chest:P03/scatter22_P03/unit_4"
	var drops: Dictionary = room.services.ledger().drops
	if not check(chest != null and chest.opened() and drops.keys() == [outstanding], "P03 keeps the issued chest and exact outstanding coin"):
		return
	var coin: Dictionary = drops[outstanding]
	check(coin.source == old.services.drops[outstanding].source and coin.id == outstanding and coin.amount == 1 and FixedWorldProvider.point(coin.safe).is_equal_approx(chest.position), "outstanding unit has its original identity at the new chest")
	room.player.reset_at(chest.position)
	for i in 90:
		await physics_frame
		if room.services.ledger().drops.is_empty(): break
	var receipt := "income:pickup:" + outstanding
	check(room.services.ledger().gold == 8 and room.services.ledger().drops.is_empty() and room.state.value.receipts.has(receipt) and not chest.open_chest(room.state.revision), "physical contact collects the last coin exactly once")
	check(room.checkpoint() and room.state.storage.load_profile().payload.services.gold == 8, "the completed P03 payout survives checkpoint reload")

func reject(id: String, cached: bool) -> void:
	var slot := install(id)
	var issued := slot.load_profile()
	var bad: Dictionary = issued.payload
	var unknown := "unpublished PR175 revision".sha256_text()
	if cached: bad.visited_states.P07.content_version = unknown
	else: bad.content_version = unknown
	slot.content_version = bad.content_version
	check(slot.commit(bad, issued.revision + 1), "create checksum-valid foreign layout")
	var before := FileAccess.get_file_as_bytes(slot.path)
	var host := WorldGameHost.new()
	host.storage = slot
	root.add_child(host)
	await ticks(8)
	if cached and host.active: host.enter_room("P07", "d007")
	check(host.last_error == "room_content_save_version_mismatch" and (host.active == null or (cached and host.active.room.room_id == id)), "refuse unknown active or cached " + id + " layout explicitly")
	check(FileAccess.get_file_as_bytes(slot.path) == before, "rejection preserves the source envelope")
	if host.active: await host.active.audio_service.shutdown()
	host.free()
	await process_frame

func run() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	for row: Array in [["P01",8],["P03",7],["P05",9],["P07",35],["P08",35]]:
		await continued(row[0], row[1])
	await reject("P01", false)
	await reject("P08", true)
	for name: String in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)
	print("WORLD REVIEWED PLAINS SAVES checks=%d failures=%d" % [checks, failures])
	quit(int(failures != 0))
