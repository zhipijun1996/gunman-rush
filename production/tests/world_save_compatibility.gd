extends SceneTree
## Continue only compatible coordinates, and isolate both native release slots.
var failed := false
var catalog := WorldContentCatalog.new()

func _initialize() -> void: run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		printerr("FAIL ", label)
		failed = true

func legacy_import(original: Dictionary, room_id: String, signature: String) -> void:
	var folder := "user://migration_%s_%d" % [room_id,OS.get_process_id()]
	DirAccess.make_dir_recursive_absolute(folder)
	var previous := WorldSaveService.new()
	previous.save_kind = "playable_world"
	previous.key_prefix = "gunman_rush.rebuild.world.v29."
	previous.configure(folder.path_join("playable_world_v29.json"),false,"migration")
	var progress := original.duplicate(true)
	progress.room = room_id
	progress.services.gold = 17.0
	progress.gear_ids.carried = ["TG02"]
	progress.inventory.time_gear = 1
	if room_id=="P16":
		# The fragment and the loose purse have independent receipts.
		progress.inventory.health_shard = 1
		var shard: Dictionary = catalog.lookup("rewards","wr_P16_primary").row
		progress.receipts.wr_P16_primary = {"source":"wr_P16_primary","source_hash":MetaSaveService.canonical_json(shard).sha256_text(),"revision":9}
	progress.content_version = signature
	var next := PlayableWorldSave.new()
	next.configure_world(folder.path_join(PlayableWorldSave.SLOT_PATH.get_file()),false,"migration")
	var foreign := progress.duplicate(true)
	foreign.content_version = "unknown earlier geometry".sha256_text()
	previous.content_version = foreign.content_version
	check(previous.commit(foreign,10),"write a valid envelope for unknown earlier geometry")
	var unrecognized := FileAccess.get_file_as_bytes(previous.path)
	check(not next.startup_room().has_save and FileAccess.get_file_as_bytes(previous.path)==unrecognized,"unknown v29 layouts are preserved and cannot seed the new slot")
	previous.content_version = signature
	check(previous.commit(progress,11) and previous.commit(progress,12),"write independent v29 primary and backup")
	var primary := FileAccess.get_file_as_bytes(previous.path)
	var backup := FileAccess.get_file_as_bytes(previous.path+".backup")
	var boot := next.startup_room()
	check(boot.ok and boot.has_save and boot.room==room_id and next.web_storage_key()!=previous.web_storage_key(),"the v34 title discovers compatible previous progress")
	check(not FileAccess.file_exists(next.path),"reading from the title does not create a replacement file")
	var session := OrdinaryRoomSession.new()
	root.add_child(session)
	var result := session.open(WorldRoomDocument.read(catalog.room_document(room_id).path),next,null,catalog)
	check(result.is_empty(),"restore previously reached room "+room_id+" "+result)
	if result.is_empty():
		check(session.state.revision==12 and session.services.ledger().gold==17 and "TG02" in session.state.value.gear_ids.carried,"keep revision, currency and unique gear")
		if room_id=="P16":
			check(session.state.value.inventory.health_shard==1 and session.state.value.receipts.has("wr_P16_primary") and not session.state.value.receipts.has("income:coin20_P16"),"a claimed health shard stays claimed without claiming the separate coin purse")
		if room_id=="P04":
			await physics_frame
			await physics_frame
			var binding := catalog.room_document("P04")
			var gate: Dictionary = WorldRoomDocument.read(binding.path).exits.d003
			check(session.state.value.entry=="d003" and session.player.position.distance_to(FixedWorldProvider.point(gate.spawn))<2,"resume the expanded old road on the original d003 apron")
		check(session.checkpoint() and next.load_profile().revision==13,"first checkpoint writes a v34 envelope")
		await session.audio_service.shutdown()
	session.free()
	check(FileAccess.get_file_as_bytes(previous.path)==primary and FileAccess.get_file_as_bytes(previous.path+".backup")==backup,"the v29 primary and backup remain byte-identical")
	check(next.reset_world() and not next.startup_room().has_save,"an explicit v34 reset takes precedence over migration")
	for base: String in [previous.path,next.path]:
		for suffix: String in ["",".backup",".tmp",".corrupt"]:
			if FileAccess.file_exists(base+suffix): DirAccess.remove_absolute(base+suffix)
	DirAccess.remove_absolute(folder)

func run() -> void:
	check(catalog.load_locked().ok and catalog.load_bindings("res://config/imported_world/bindings.json").ok,"load current world")
	var doc := WorldRoomDocument.read(catalog.room_document("P01").path)
	var path := "user://world_fingerprint_%s.json" % OS.get_process_id()
	var slot := PlayableWorldSave.new()
	slot.configure_world(path,false,"test")
	var session := OrdinaryRoomSession.new()
	root.add_child(session)
	check(session.open(doc,slot,null,catalog).is_empty(),"open current room")
	check(session.checkpoint(),"save current room")
	await session.audio_service.shutdown()
	session.free()
	var saved := slot.load_profile()
	check(saved.accepted and saved.payload.room=="P01","read current slot")
	session = OrdinaryRoomSession.new()
	root.add_child(session)
	check(session.open(doc,slot,null,catalog).is_empty(),"continue from same geometry")
	await session.audio_service.shutdown()
	session.free()
	await legacy_import(saved.payload,"P01","824587dd0133c6a40522f2e5294c0654e11b73d374892cf3e8bf91fa78307deb")
	await legacy_import(saved.payload,"P16","93076b47040ac8a1b1b6aef8c686e18b91f9b0844a04ff1eeb79434e7adce701")
	await legacy_import(saved.payload,"P04","a42956f6a3cfb785d4bc95cc3dd36b8e5c26d5d65dc2c7c208f634e42b2f571b")
	var old: Dictionary = saved.payload.duplicate(true)
	old.content_version = "different map and room geometry".sha256_text()
	slot.content_version = old.content_version
	check(slot.commit(old,saved.revision+1),"write foreign envelope")
	var bytes := FileAccess.get_file_as_bytes(path)
	session = OrdinaryRoomSession.new()
	root.add_child(session)
	var err := session.open(doc,slot,null,catalog)
	check(err=="room_content_save_version_mismatch" and session.room==null,"refuse stale coordinates")
	check(FileAccess.get_file_as_bytes(path)==bytes,"foreign slot stays intact")
	session.free()
	for suffix: String in ["",".backup",".tmp",".corrupt"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	print("WORLD SAVE COMPATIBILITY failures=",int(failed))
	quit(int(failed))
