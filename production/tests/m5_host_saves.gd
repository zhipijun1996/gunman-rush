extends "res://tests/plains_route_driver.gd"
## Rebuild v45 pre-change slots from native issued play sessions. Only the
## P06/P07 layout signatures and uncollected coin placements are backdated.
const Revisions := preload("res://game/platform/persistence/world_room_save_revisions.gd")
const OLD := {
	"P06": "17aed4c7c65275441a2fd6f900c225ce37cc077a8f20b44c4beb20186c03cb75",
	"P07": "f2fd55b2a79f382c94bc460dd4a6848df7d13eb455b01608ccdaf4dfe943840d"
}
const OLD_CHESTS := {
	"chest:P06/coin20_P06": [1328,889],
	"chest:P06/scatter22_P06": [1272,145]
}
var catalog := WorldContentCatalog.new()

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL M5 SAVE ", message)
	return ok

func previous_slot(source: String, release: int) -> Dictionary:
	var native: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/" + source + ".json"))
	var restored := Revisions.migrate({"payload":native.payload, "revision":native.profile_revision},release,catalog)
	if not check(restored.accepted, source + " legacy file recognized"): return {}
	var old: Dictionary = restored.payload
	if OLD.has(old.room): old.content_version = OLD[old.room]
	for id: String in OLD:
		if old.visited_states.has(id): old.visited_states[id].content_version = OLD[id]
	for drop: Dictionary in old.services.drops.values():
		if OLD_CHESTS.has(drop.source):
			drop.position = OLD_CHESTS[drop.source]
			drop.safe = drop.position
	return old

func exercise(source: String, release: int, reject := false) -> void:
	var old := previous_slot(source, release)
	if old.is_empty(): return
	if reject:
		old.visited_states[old.room].content_version = "unissued".sha256_text()
	var store := PlayableWorldSave.new()
	store.configure_world(slot,false)
	store.content_version = old.content_version
	if not check(store.commit(old, 1), source + " write isolated slot"): return
	var original := FileAccess.get_file_as_bytes(slot)
	await start_host()
	check(original == FileAccess.get_file_as_bytes(slot), source + " opening preserves original bytes")
	if reject:
		check(host.active == null and host.last_error == "room_content_save_version_mismatch", source + " reject foreign visit")
	elif check(host.active != null, source + " continue " + host.last_error):
		await check_resumed(old)
	await stop_host()
	for suffix in ["", ".backup", ".tmp", ".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(slot + suffix))

func check_resumed(old: Dictionary) -> void:
	var s := host.active
	var value := s.state.value
	check(value.room == old.room and value.entry == old.entry and s.player.is_on_floor(), "stable original door " + old.room)
	check(value.flags == old.flags and value.services.gold == old.services.gold and value.receipts == old.receipts and value.rest == old.rest, "progress, rest and wallet")
	for id: String in OLD:
		var doc := WorldRoomDocument.read(catalog.room_document(id).path)
		var current := WorldRoomDocument.save_identity(doc,catalog.bundle_sha256)
		check(current == Revisions.issued().v45_room_revisions[id].current, id + " certified layout")
		if id == value.room: check(value.content_version == current, id + " active signature")
		if value.visited_states.has(id): check(value.visited_states[id].content_version == current, id + " cached signature")
	if value.room == "P08":
		if not check(await side("P07","d007",-1), "walk back from P08 after migration"): return
		s = host.active
	if s.room.room_id == "P07" and s.state.has("encounter_P07_clear"):
		var fight := s.encounters.front() as WorldRoomEncounter
		check(fight.arena.cleared and fight.arena.entry_gate.active and fight.arena.exit_gate.active and s.room.enemies.is_empty(), "cleared P07 stays open")
		check(not fight.confirm() and s.services.ledger().gold == 35 and s.state.value.receipts == old.receipts, "no repeat payout")
	else:
		if s.room.room_id == "P07":
			check(not s.state.has("encounter_P07_clear") and await side("P06","d006",-1), "leave before first warning")
			s = host.active
		var drops: Dictionary = s.services.ledger().drops
		var amount := 0
		for coin: Dictionary in drops.values():
			if coin.room != "P06": continue
			var chest := s.room.physical_action(coin.source.get_slice("/",1)) as WorldCoinChest
			var issued: Dictionary = old.services.drops[coin.id]
			check(chest != null and chest.opened() and coin.source == issued.source and coin.amount == issued.amount and FixedWorldProvider.point(coin.safe).is_equal_approx(chest.position), "original loose unit at its new chest " + coin.id)
			amount += int(coin.amount)
		check(amount == 47 and drops.size() == old.services.drops.size(), "retain both outstanding mill purses")
	check(s.checkpoint() and s.state.storage.load_profile().payload.content_version == s.state.value.content_version, "write authenticated checkpoint")

func run() -> void:
	if check(catalog.load_locked().ok and catalog.load_bindings("res://config/imported_world/bindings.json").ok, "load locked world"):
		await exercise("pr175/P07",43)
		await exercise("pr175/P08",43)
		await exercise("v41_mill_p06",41)
		await exercise("v41_mill_p07",41)
		await exercise("pr175/P07",43,true)
		await exercise("v41_mill_p06",41,true)
	print("M5 SAVE failures=", failures, " checks=", checks)
	quit(int(failures > 0))
