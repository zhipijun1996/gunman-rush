extends "res://tests/plains_p08.gd"
const ISSUED_TOWNS := [
	"d2de65aed205451ce3dbf1030b533ac4c537abd988ab3b7a8752616051cc0a59",
	"622ea2a5ef689ace492ed12432a0b474d75c8a646b7c1ec177e0ba9c5cceb61d",
]

## Load the earlier P08 revision on the first visit. Start a fresh production
## host against that untouched native slot, then walk to the west station.
class EarlierHost extends WorldGameHost:
	func read_destination(id: String) -> Dictionary:
		if id == "P08":
			return WorldRoomDocument.read(OS.get_cmdline_user_args()[0])
		return super.read_destination(id)

func run() -> void:
	working_room = "P08"
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not FileAccess.file_exists(args[0]):
		printerr("Expected the path to the earlier v45 P08.json")
		quit(1)
		return
	var store := PlayableWorldSave.new()
	store.configure_world(slot, false)
	host = EarlierHost.new()
	host.storage = store
	host.room_changed.connect(rebind)
	root.add_child(host)
	await ticks(8)
	if not proof(await preload("res://tests/plains_start_input.gd").take_ground_gun(host), "start a native profile with the ground pickup"):
		quit(1)
		return
	host.enter_room("P08", "d007")
	await ticks(8)
	if not proof(host.active.room.room_id == "P08" and await stand(850), "open earlier P08"):
		quit(1)
		return
	await stop_host()
	var old_slot := FileAccess.get_file_as_bytes(slot)
	var old: Dictionary = JSON.parse_string(old_slot.get_string_from_utf8()).payload
	print("Earlier P08 ", old.content_version)
	await start_host()
	if host.active == null:
		printerr(host.last_error)
		quit(1)
		return
	var room := host.active
	print("Current P08 ", room.state.value.content_version)
	proof(room.room.room_id == "P08" and room.state.value.entry == old.entry and await stand(850), "supported d007 entry")
	proof(old.content_version in ISSUED_TOWNS and room.state.value.content_version != old.content_version, "adopt the new content identity")
	proof(room.state.value.receipts == old.receipts and room.state.value.flags == old.flags and room.state.value.rest == old.rest and room.services.ledger().gold == old.services.gold, "preserve receipts, flags, rest and coins")
	proof(old_slot == FileAccess.get_file_as_bytes(slot), "untouched slot after continue")
	proof(await walk(570) and await stand(850), "walk to the west station after continue")
	await stop_host()
	for suffix in ["", ".backup"]:
		if FileAccess.file_exists(slot + suffix): DirAccess.remove_absolute(slot + suffix)
	print("PLAINS P08 MIGRATION checks=", checks, " failures=", failures)
	quit(1 if failures else 0)
