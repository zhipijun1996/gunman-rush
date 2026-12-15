extends SceneTree
## Native restarts across the v34 burrow and the v41 mill.
var failures := 0
var host := WorldGameHost.new()

func _initialize() -> void: run.call_deferred()

func check(value: bool, label: String) -> void:
	if not value:
		failures += 1
		printerr("FAIL branch restart ",label)

func ticks(count: int) -> void:
	for i in count: await physics_frame

func at_site(id: String) -> void:
	host.active.player.reset_at(FixedWorldProvider.point(host.active_doc.sites[id].at))
	await ticks(8)
	check(host.active.player.is_on_floor(),"stand at "+id)

func press() -> void:
	host.active.controller.router.request_action(&"interact")
	await ticks(4)

## A second profile was written by the issued v41 mill after both chests paid
## out. The reload stage starts in a new process and must prefer the v43 slot.
func restart_mill(stage: String, release: int) -> void:
	var folder := "user://mill_profile_%d"%release
	DirAccess.make_dir_recursive_absolute(folder)
	var prior := folder.path_join("playable_world_v%d.json"%release)
	var fixture := "res://tests/fixtures/v41_mill_p06.json" if release==41 else "res://tests/fixtures/v42_mill_neighbor.json"
	if stage=="import": check(DirAccess.copy_absolute(fixture,prior)==OK,"install the issued mill profile")
	var slot:=PlayableWorldSave.new()
	slot.configure_legacy_import(folder.path_join(PlayableWorldSave.SLOT_PATH.get_file()))
	host=WorldGameHost.new()
	host.storage=slot
	root.add_child(host)
	await ticks(8)
	if host.active!=null:
		var on_road: bool = stage=="reload" or release==42
		if stage=="import": check(not FileAccess.file_exists(slot.path),"first continue imports the issued profile without creating a v43 slot")
		if on_road:
			check(host.active.room.room_id=="P07" and host.active.state.value.entry=="d006" and host.active.player.is_on_floor(),"restore the P07 neighbor on the registered western pad")
			host.enter_room("P06","d006")
			await ticks(8)
		else: check(host.active.room.room_id=="P06" and host.active.state.value.entry=="d014","first process imports the v41 tower arrival")
		var room:=host.active
		var face:=0
		for unit: Dictionary in room.services.ledger().drops.values():
			if unit.room=="P06": face+=int(unit.amount)
		check(room.room.room_id=="P06" and room.player.is_on_floor() and room.services.ledger().gold==3 and face==47
			and room.room.physical_action("coin20_P06").opened() and room.room.physical_action("scatter22_P06").opened(),
			"both issued chests, 47 uncollected coins and the wallet survive the process boundary")
		if stage=="import":
			host.enter_room("P07","d006")
			await ticks(8)
			check(host.active.room.room_id=="P07" and host.active.checkpoint(),"persist the current mill visit from the neighboring road")
		await host.active.audio_service.shutdown()
	else: check(false,"the genuine mill profile opens: "+host.last_error)
	host.free()
	check(FileAccess.get_file_as_bytes(prior)==FileAccess.get_file_as_bytes(fixture),"the previous game's checkpoint remains byte-identical")

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=2 or args[0] not in ["import","reload"] or not args[1].get_file().begins_with("gunman-branch-save-") or not OS.get_user_data_dir().begins_with(args[1]+"/"):
		printerr("FAIL branch restart requires an isolated native data directory")
		quit(1)
		return
	var previous:="user://playable_world_v34.json"
	var fixture_path:="res://tests/fixtures/v34_burrow_equipment.json"
	var fixture:=FileAccess.get_file_as_bytes(fixture_path)
	if args[0]=="import":
		for suffix: String in ["",".backup"]:
			check(DirAccess.copy_absolute(fixture_path,previous+suffix)==OK,"install the native v34 burrow slot")
	var slot:=PlayableWorldSave.new()
	slot.configure_legacy_import(PlayableWorldSave.SLOT_PATH)
	host.storage=slot
	root.add_child(host)
	await ticks(10)
	var room:=host.active
	if room==null:
		printerr("FAIL branch restart cannot open ",host.last_error)
		quit(1)
		return
	check(room.state.value.receipts.has("wr_P17_primary") and room.services.ledger().owned.get("G02")==1,"keep the original burrow equipment receipt and ownership")
	if args[0]=="import":
		check(room.room.room_id=="P17" and room.state.value.entry=="d010" and room.player.is_on_floor(),"open the old receiving apron on the formal room's supported arrival")
		check(not FileAccess.file_exists(slot.path),"opening the old save has not written the new slot")
		await at_site("wr_P17_primary")
		var revision:=room.state.revision
		await press()
		check(room.state.revision==revision and room.services.ledger().owned.G02==1,"the relocated equipment cannot be claimed a second time")
		room.content_sites.menu.close()
		check(not room.state.value.receipts.has("income:scatter22_P17"),"already owning the equipment leaves the scattered coins available")
		var chest := room.room.physical_action("scatter22_P17")
		room.player.reset_at(chest.position)
		await ticks(8)
		await press()
		for frame in 180:
			if room.services.ledger().gold==7: break
			await physics_frame
		check(room.state.value.receipts.has("income:scatter22_P17") and room.services.ledger().gold==7,"open the burrow chest and collect its seven coins")
		# The room suites own the walk. Enter at the surveyed corridor and use its
		# real downward crossing, then collect the gear on its authored shelf.
		host.enter_room("P19","d330")
		await ticks(8)
		var gate: Dictionary=host.active_doc.exits.d331
		host.active.player.reset_at(FixedWorldProvider.point(gate.point))
		await host.transfer("d331","P20")
		await ticks(6)
		check(host.active.room.room_id=="P20","enter the new gear room through the loop")
	else:
		check(room.room.room_id=="P20" and room.state.value.entry=="d331" and room.player.is_on_floor(),"fresh native process reloads the gear room on its actual door pad")
	if host.active.room.room_id=="P20":
		var dressing:=host.active.room_dressing as WorldRoomDressing
		if args[0]=="import": check(dressing.objects.wr_TG03.visible,"the newly constructed room offers TG03 once")
		await at_site("wr_TG03")
		var revision:=host.active.state.revision
		await press()
		check(host.active.state.value.gear_ids.carried==["TG03"] and host.active.state.value.inventory.time_gear==1 and not dressing.objects.wr_TG03.visible,"collect the unique gear identity and suppress its scene object")
		if args[0]=="reload": check(host.active.state.revision==revision,"repeating the pickup after restarting cannot add a receipt")
		check(host.active.services.ledger().gold==7 and host.active.state.value.receipts.has("wr_TG03"),"save the independent coin and gear receipts")
	check(FileAccess.get_file_as_bytes(previous)==fixture and FileAccess.get_file_as_bytes(previous+".backup")==fixture,"both original v34 envelopes stay byte-identical")
	if host.active.acquisition.active: await host.active.acquisition.finished
	await host.active.audio_service.shutdown()
	host.free()
	for release in [41,42]: await restart_mill(args[0],release)
	print("BRANCH SAVE RESTART ",args[0]," failures=",failures)
	quit(1 if failures else 0)
