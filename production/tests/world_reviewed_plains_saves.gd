extends SceneTree
## Native d7c183c0 checkpoints. P03 is the backup between collecting crest
## coins four and five. P08 comes from walking east after the P07 payout.
const BOSS_SLOTS := "res://tests/fixtures/v43_boss_arenas/"
const FIXTURES := "res://tests/fixtures/pr175/"
const ShellScene := preload("res://game/application/world_shell.tscn")
var serial := 0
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

func install(id: String, source: String = "") -> PlayableWorldSave:
	if source.is_empty(): source = FIXTURES + id + ".json"
	var envelope: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(source))
	var store := PlayableWorldSave.new()
	serial += 1
	store.configure_world(folder.path_join("%s-%d.json" % [id, serial]), false, envelope.profile_id)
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

func continued(id: String, gold: int, fixture := "") -> void:
	if fixture.is_empty(): fixture = FIXTURES + id + ".json"
	var slot := install(id, fixture)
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
		"P16":
			var chest := room.room.physical_action("coin20_P16") as WorldCoinChest
			var drops: Dictionary = room.services.ledger().drops
			if check(chest != null and chest.opened() and drops.keys() == old.services.drops.keys() and not drops.is_empty(), "P16 retains the opened purse and outstanding units"):
				for coin: Dictionary in drops.values():
					var original: Dictionary = old.services.drops[coin.id]
					check(coin.source == original.source and coin.amount == original.amount and FixedWorldProvider.point(coin.safe).is_equal_approx(chest.position), "P16 moves each original unit to the new bank")
				check(room.checkpoint() and slot.load_profile().payload.content_version == WorldRoomDocument.save_identity(host.active_doc,host.catalog.bundle_sha256), "P16 saves the authenticated bank layout")
		"P08":
			check(room.state.value.visited_states.P07.content_version != old.visited_states.P07.content_version, "the formal town also authenticates the cached P07 revision")
			room.controller.router.set_move_axis(-1)
			for frame in 240:
				await physics_frame
				if host.active != room and not host.crossing: break
			host.active.controller.router.set_move_axis(0)
			check(host.active.room.room_id == "P07" and host.active.state.value.entry == "d007" and host.last_error.is_empty(), "walk from the rebuilt town back across d007")
	if id in ["P07", "P08"] and host.active.room.room_id == "P07":
		var fight: WorldRoomEncounter = host.active.encounters[0]
		check(fight.arena.cleared and fight.arena.entry_gate.active and fight.arena.exit_gate.active and not fight.battle_active(), "cleared P07 keeps both shutters open after the new wave roster")
		check(not fight.confirm() and not host.active.room.enemies.has("yard_hopper") and host.active.services.ledger().gold == 35 and host.active.state.value.receipts == old.receipts, "P07 cannot spawn the extra fighter or repay 35 on confirmation")
	await release(shell)
	check(FileAccess.get_file_as_bytes(fixture) == bytes, id + " archive retains original bytes after play")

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

func reject(id: String, cached: bool, neighbor := "P07", source := "") -> void:
	var slot := install(id, source)
	var issued := slot.load_profile()
	var bad: Dictionary = issued.payload
	var unknown := "unpublished PR175 revision".sha256_text()
	if cached: bad.visited_states[neighbor].content_version = unknown
	else: bad.content_version = unknown
	slot.content_version = bad.content_version
	check(slot.commit(bad, issued.revision + 1), "create checksum-valid foreign layout")
	var before := FileAccess.get_file_as_bytes(slot.path)
	var host := WorldGameHost.new()
	host.storage = slot
	root.add_child(host)
	await ticks(8)
	if cached and id != neighbor and host.active: host.enter_room(neighbor, str(bad.entry))
	check(host.last_error == "room_content_save_version_mismatch" and (host.active == null or (cached and id != neighbor and host.active.room.room_id == id)), "refuse unknown active or cached " + id + " layout explicitly")
	check(FileAccess.get_file_as_bytes(slot.path) == before, "rejection preserves the source envelope")
	if host.active: await host.active.audio_service.shutdown()
	host.free()
	await process_frame

# Two independent checkpoints from v43 before the west apron became the full
# market. One is parked in the apron; the other has already walked back to P07.
func town_checkpoint(id: String, file: String) -> void:
	var source := "res://tests/fixtures/" + file
	var slot := install(id, source)
	var original := FileAccess.get_file_as_bytes(slot.path)
	var old: Dictionary = JSON.parse_string(original.get_string_from_utf8()).payload
	var shell := await on_title(slot)
	shell.continue_game()
	await ticks(10)
	if not check(shell.page == &"play" and shell.world != null, "restore issued " + file):
		await release(shell)
		return
	var host := shell.world
	var room := host.active
	var doc := WorldRoomDocument.read(host.catalog.room_document("P08").path)
	var target := WorldRoomDocument.save_identity(doc, host.catalog.bundle_sha256)
	var revised: Dictionary = room.state.value if id == "P08" else room.state.value.visited_states.P08
	check(revised.content_version == target and target != (old.content_version if id == "P08" else old.visited_states.P08.content_version), "authenticate the issued town apron before upgrading it")
	check(room.room.room_id == id and room.state.value.entry == "d007" and room.player.is_on_floor(), "resume standing at the original side of d007")
	check(FileAccess.get_file_as_bytes(slot.path) == original, "Continue preserves the issued file before an actual save")
	var dest := "P07" if id == "P08" else "P08"
	room.controller.router.set_move_axis(-1 if id == "P08" else 1)
	for frame in 240:
		await physics_frame
		if host.active != room and not host.crossing: break
	host.active.controller.router.set_move_axis(0)
	check(host.active.room.room_id == dest and host.last_error.is_empty() and host.active.player.is_on_floor(), "use the real d007 after Continue")
	check(host.active.state.value.flags == old.flags and host.active.state.value.receipts == old.receipts and host.active.state.value.rest == old.rest and host.active.services.ledger().gold == 35, "retain gun, victory, wallet and rest without granting town arrival or unlocked doors")
	var committed: Dictionary = slot.load_profile().payload
	check(committed.room == dest and (committed if dest == "P08" else committed.visited_states.P08).content_version == target, "the first room transition writes the authenticated town")
	await release(shell)
	shell = await on_title(slot)
	shell.continue_game()
	await ticks(10)
	check(shell.page == &"play" and shell.world != null and shell.world.active.room.room_id == dest and shell.world.active.services.ledger().gold == 35, "a fresh title resumes the upgraded checkpoint")
	await release(shell)
	check(FileAccess.get_file_as_bytes(source) == original, "source checkpoint remains immutable")

# Each checkpoint was written by the issued receiver with the original door as entry.
func promoted_apron(id: String) -> void:
	var source := "res://tests/fixtures/v43_aprons/" + id + ".json"
	var slot := install(id, source)
	var before: Dictionary = slot.load_profile().payload
	var shell := await on_title(slot)
	shell.continue_game()
	await ticks(10)
	if check(shell.page == &"play" and is_instance_valid(shell.world) and is_instance_valid(shell.world.active), id + " resumes from the old receiver"):
		var room := shell.world.active
		var doc := shell.world.active_doc
		var current := WorldRoomDocument.save_identity(doc, shell.world.catalog.bundle_sha256)
		check(room.room.room_id == id and room.state.value.content_version == current and current != before.content_version, id + " loaded the authored layout")
		check(room.state.value.entry == before.entry and room.player.is_on_floor() and room.player.position.distance_to(FixedWorldProvider.point(doc.exits[before.entry].spawn)) < 3, id + " kept the issued door and landed safely")
		var rest: Dictionary = before.rest.duplicate(true)
		if id == "P09":
			rest.point = doc.exits.d008.spawn
		check(room.state.value.flags == before.flags and room.state.value.receipts == before.receipts and room.state.value.rest == rest, id + " kept progress and restored the rest on the current floor")
		check(room.checkpoint() and slot.load_profile().payload.content_version == current, id + " saves the authenticated layout")
	await release(shell)

# Captured before resizing either boss arena. The P21/P18 pair straddles
# d401 after the 45-coin victory. P22 samples come from the shipping H-return
# route at the bench, after the kill, and after collecting the separate B28.
func boss_checkpoint(name: String, arena_id: String) -> void:
	var slot := install(name, BOSS_SLOTS + name + ".json")
	var original := FileAccess.get_file_as_bytes(slot.path)
	var before: Dictionary = slot.load_profile().payload
	var shell := await on_title(slot)
	shell.continue_game()
	await ticks(12)
	if not check(shell.page == &"play" and is_instance_valid(shell.world) and is_instance_valid(shell.world.active), name + " continues from the old slot"):
		await release(shell)
		return
	var host := shell.world
	var room := host.active
	var target := WorldRoomDocument.save_identity(host.read_destination(arena_id), host.catalog.bundle_sha256)
	var active: bool = before.room == arena_id
	var issued: Dictionary = before if active else before.visited_states[arena_id]
	var restored: Dictionary = room.state.value if active else room.state.value.visited_states[arena_id]
	check(issued.content_version != target and restored.content_version == target, name + " authenticates the previous boss layout")
	check(before.room == room.room.room_id and room.state.value.entry == before.entry and room.player.is_on_floor(), name + " resumes at the same entry with floor support")
	check(room.state.value.rest == before.rest and room.state.value.cycle == before.cycle, name + " keeps the saved rest and death cycle")
	check(FileAccess.get_file_as_bytes(slot.path) == original, name + " Continue leaves the original slot intact")
	if not active:
		room.controller.router.set_move_axis(-1)
		if arena_id == "P22":
			# Continue places the player on the P10 crown's receiving lip.
			# Step under its opening before jumping through d595.
			var lip := FixedWorldProvider.point(host.active_doc.exits.d595.point).x + 18.0
			for frame in 45:
				if room.player.position.x <= lip: break
				await physics_frame
			room.controller.router.set_move_axis(0)
			room.controller.router.set_jump_held(&"keyboard_mouse", true)
		for frame in 240:
			await physics_frame
			if host.active != room and not host.crossing: break
		if not check(host.active.room.room_id == arena_id and host.active.state.value.entry == before.entry and host.last_error.is_empty() and host.active.player.is_on_floor(), name + " reenters the updated arena through the paired door"):
			await release(shell)
			return
		room = host.active
	var fight: WorldRoomEncounter = room.encounters[0]
	var paid: bool = before.flags.has("encounter_" + arena_id + "_clear")
	check(fight.arena.cleared == paid and (fight.boss == null) == paid and not fight.confirm(), name + " neither refights a cleared boss nor pays on restore")
	check(room.state.value.flags == before.flags and room.state.value.receipts == before.receipts and room.services.ledger().gold == before.services.gold, name + " preserves all flags, receipts and gold")
	check(room.services.ledger().owned == before.services.owned and not room.services.active("B28"), name + " retains the independent spring claim and loadout")
	if name == "P22-rest": await death_at_migrated_bench(host)
	if name == "P22-cleared":
		# The old checkpoint is on the bench; test the actual current pickup
		# at its moved alcove after Continue has established the old victory.
		var reward := FixedWorldProvider.point(host.active_doc.sites.wr20_equipment_B28.at)
		room.player.reset_at(reward)
		await ticks(12)
		room.controller.router.request_action(&"interact")
		await ticks(12)
		if room.acquisition.active: await room.acquisition.finished
		room.controller.router.request_action(&"interact")
		await ticks(12)
		check(room.state.value.receipts.has("wr20_equipment_B28") and room.services.ledger().owned.get("B28") == 1 and room.services.ledger().gold == before.services.gold, "the old victory unlocks one deliberate spring pickup in the resized alcove")
	check(host.active.checkpoint() and slot.load_profile().payload.content_version == target, name + " commits the updated arena identity on a real checkpoint")
	await release(shell)

func death_at_migrated_bench(host: WorldGameHost) -> void:
	var life := host.active
	var saved: Dictionary = life.state.value
	var bench := FixedWorldProvider.point(saved.rest.point)
	check(life.player.position.distance_to(bench) < 3 and saved.visited_states.P22 == {"refresh_on_leave":true}, "the previous P22 bench and first-visit marker survive Continue")
	await ticks(45)
	var health := life.controller.actor_resources.health
	var hit := DamageRequest.new()
	hit.target_id = &"player"
	hit.source_id = &"migration_regression"
	hit.event_id = &"migrated_bench_fatal"
	hit.actor_epoch = life.lifetime.actor_epoch
	hit.token = life.lifetime.token()
	hit.health_epoch = health.epoch
	hit.amount = health.capacity
	if not check(life.policy.submit(hit), "submit fatal damage to the restored session"): return
	for frame in 550:
		await physics_frame
		if host.active != life and not host.crossing and host.active.controller.active: break
	var retry := host.active
	check(retry != life and retry.state.value.cycle == saved.cycle + 1 and retry.player.is_on_floor() and retry.player.position.distance_to(bench) < 4, "death returns to the original supported P22 bench exactly once")
	check(retry.encounters[0].boss != null and not retry.encounters[0].boss.engaged and not retry.state.has("encounter_P22_clear") and not retry.services.ledger().owned.has("B28"), "restored defeat retries the guardian with both rewards outstanding")

func run() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	for row: Array in [["P01",8],["P03",7],["P05",9],["P07",35],["P08",35]]:
		await continued(row[0], row[1])
	# Native checkpoint from the 03f9990 P16 room immediately after opening its purse.
	await continued("P16", 0, "res://tests/fixtures/v45_p16_bank.json")
	for id: String in ["P09","P10","P12","P13","P21"]:
		await promoted_apron(id)
	await town_checkpoint("P08", "v43_town_apron.json")
	await town_checkpoint("P07", "v43_road_after_town.json")
	for fixture: String in ["P21-paid", "P18-return"]: await boss_checkpoint(fixture, "P21")
	for fixture: String in ["P22-rest", "P22-cleared", "P10-return"]: await boss_checkpoint(fixture, "P22")
	await reject("P21", false, "", BOSS_SLOTS + "P21-paid.json")
	await reject("P22", true, "P22", BOSS_SLOTS + "P22-rest.json")
	await reject("P10", true, "P22", BOSS_SLOTS + "P10-return.json")
	await reject("P08", false)
	await reject("P07", true, "P08", "res://tests/fixtures/v43_road_after_town.json")
	await reject("P01", false)
	await reject("P08", true)
	for name: String in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)
	print("WORLD REVIEWED PLAINS SAVES checks=%d failures=%d" % [checks, failures])
	quit(int(failures != 0))
