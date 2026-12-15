extends SceneTree
## Continue only compatible coordinates, and isolate both native release slots.
var failed := false
var catalog := WorldContentCatalog.new()

func _initialize() -> void: run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		printerr("FAIL ", label)
		failed = true

func legacy_import(original: Dictionary, room_id: String, signature: String, release := 29) -> void:
	var folder := "user://migration_%s_%d_%d" % [room_id,release,OS.get_process_id()]
	DirAccess.make_dir_recursive_absolute(folder)
	var previous := WorldSaveService.new()
	previous.save_kind = "playable_world"
	previous.key_prefix = "gunman_rush.rebuild.world.v%d." % release
	previous.configure(folder.path_join("playable_world_v%d.json" % release),false,"migration")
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
	next.configure_legacy_import(folder.path_join(PlayableWorldSave.SLOT_PATH.get_file()),"migration")
	var foreign := progress.duplicate(true)
	foreign.content_version = "unknown earlier geometry".sha256_text()
	previous.content_version = foreign.content_version
	check(previous.commit(foreign,10),"write a valid envelope for unknown earlier geometry")
	var unrecognized := FileAccess.get_file_as_bytes(previous.path)
	check(next.startup_room().get("error")=="room_content_save_version_mismatch" and FileAccess.get_file_as_bytes(previous.path)==unrecognized,"unknown legacy layouts are preserved and cannot seed the new slot")
	previous.content_version = signature
	check(previous.commit(progress,11) and previous.commit(progress,12),"write independent legacy primary and backup")
	var primary := FileAccess.get_file_as_bytes(previous.path)
	var backup := FileAccess.get_file_as_bytes(previous.path+".backup")
	var boot := next.startup_room()
	check(boot.ok and boot.has_save and boot.room==room_id and next.web_storage_key()!=previous.web_storage_key(),"the current title discovers compatible previous progress")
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
		check(session.checkpoint() and next.load_profile().revision==13,"first checkpoint writes a current envelope")
		await session.audio_service.shutdown()
	session.free()
	check(FileAccess.get_file_as_bytes(previous.path)==primary and FileAccess.get_file_as_bytes(previous.path+".backup")==backup,"the source primary and backup remain byte-identical")
	check(next.reset_world() and not next.startup_room().has_save,"an explicit current-slot reset takes precedence over migration")
	for base: String in [previous.path,next.path]:
		for suffix: String in ["",".backup",".tmp",".corrupt"]:
			if FileAccess.file_exists(base+suffix): DirAccess.remove_absolute(base+suffix)
	DirAccess.remove_absolute(folder)

# Both fixtures came from the published room through the real opening, both
# road enemies and TG01. The first player still had an uncollected scout coin.
func reviewed_old_road(fixture_name: String, room_id: String, entry: String) -> void:
	var in_road := room_id == "P04"
	var slot := PlayableWorldSave.new()
	slot.configure_world("user://review_road_%d_%s_%s.json" % [OS.get_process_id(),room_id,entry], false)
	var fixture := FileAccess.get_file_as_bytes("res://tests/fixtures/"+fixture_name)
	var writer := FileAccess.open(slot.path, FileAccess.WRITE)
	writer.store_buffer(fixture)
	writer.close()
	var saved := slot.load_profile()
	if not saved.accepted:
		check(false, "read the native gear pickup save "+fixture_name)
		return
	var original: Dictionary = saved.payload.duplicate(true)
	var road := WorldRoomDocument.read(catalog.room_document("P04").path)
	var document := WorldRoomDocument.read(catalog.room_document(room_id).path)
	var expected_version := WorldRoomDocument.save_identity(road, catalog.bundle_sha256)
	if in_road and entry=="d010":
		# A legal return through the already discovered side passage.
		original.entry = entry
		original.flags.append("discover_p04_old_road_niche")
		slot.content_version = original.content_version
		check(slot.commit(original, saved.revision+1), "write the reviewed layout's previous shaft return")
	if not in_road:
		# This is the original departure snapshot format used when a player
		# saved on the far side of the shaft after claiming the gear.
		var old: Dictionary = original.duplicate(true)
		old.visited_states.P04 = {"enemies":old.enemies, "mechanisms":old.mechanisms}
		if fixture_name=="old_road_derrick_save.json":
			old.visited_states.P04.content_version = original.content_version
		old.enemies = {}
		old.mechanisms = {}
		old.room = room_id
		old.entry = entry
		old.content_version = "61ea41eb01d2033898c7330aae328f6a6be913b4cc3a3a16d6302eef4a157c14" # published v34 P17
		slot.content_version = old.content_version
		check(slot.commit(old, saved.revision+1), "save from the old receiving end of the shaft")
	var before := FileAccess.get_file_as_bytes(slot.path)
	var session := OrdinaryRoomSession.new()
	root.add_child(session)
	var error := session.open(document, slot, null, catalog)
	check(error.is_empty(), "continue published P04 progress from "+room_id+" "+error)
	if error.is_empty():
		var next: Dictionary = session.state.value
		var original_ravine: Dictionary = original.visited_states.P03
		var ravine_actors := expected_enemies("P03",original_ravine.enemies)
		check(next.room==room_id and next.entry==entry and session.player.position.distance_to(FixedWorldProvider.point(document.exits[entry].spawn))<2, "use the new authored standing pad for the same arrival door")
		check(next.gear_ids==original.gear_ids and next.receipts==original.receipts and next.inventory==original.inventory and next.services.gold==original.services.gold, "keep the actual TG01 carry state, all receipts, inventory and collected coins")
		check(next.flags==original.flags and next.cycle==original.cycle and next.hp==original.hp and next.visited_states.P03.enemies==ravine_actors and next.visited_states.P03.mechanisms==original.visited_states.P03.mechanisms, "unrelated progress survives and the cached ravine enemies follow their rebuilt terrain")
		var room_enemies: Dictionary = next.enemies if in_road else next.visited_states.P04.enemies
		if not in_road: check(next.visited_states.P04.get("content_version")==expected_version, "the cached road points at its current registered layout")
		for id: String in original.enemies:
			if not road.entities.has(id): continue
			var placed: Dictionary = road.entities[id]
			check(room_enemies.has(id) and room_enemies[id].health==0 and room_enemies[id].position==placed.properties.point, "a surviving placement keeps its same-cycle defeat on real geometry: "+id)
		for id: String in original.services.drops:
			var pending: Dictionary = next.services.drops[id]
			var prior: Dictionary = original.services.drops[id]
			check(pending.id==prior.id and pending.source==prior.source and pending.amount==prior.amount and pending.position==road.entities.bridge_scout.properties.point, "keep each loose coin collectible at a supported point")
		if in_road:
			check(not session.room_dressing.objects.wr_TG01.visible, "the old receipt hides the rebuilt gear and prevents a second claim")
		for frame in 6: await physics_frame
		check(session.player.is_on_floor() and session.state.value.services.gold==original.services.gold, "land on real terrain without claiming the scout's loose change")
		check(FileAccess.get_file_as_bytes(slot.path)==before, "migration operates in memory without touching the review save")
		check(session.checkpoint() and slot.load_profile().payload.content_version==WorldRoomDocument.save_identity(document, catalog.bundle_sha256), "the next successful checkpoint persists a current-domain save")
		await session.audio_service.shutdown()
		if not in_road:
			var arrival := OrdinaryRoomSession.new()
			root.add_child(arrival)
			session.state.value.visited_states.P04.content_version = "unrecognized road snapshot".sha256_text()
			var checkpoint_bytes := FileAccess.get_file_as_bytes(slot.path)
			check(arrival.open(road, slot, session, catalog, "d010")=="room_content_save_version_mismatch" and FileAccess.get_file_as_bytes(slot.path)==checkpoint_bytes, "refuse a foreign cached room without altering the current save")
			session.state.value.visited_states.P04.content_version = expected_version
			check(arrival.open(road, slot, session, catalog, "d010").is_empty(), "the migrated visit can cross back into the rebuilt road")
			if arrival.room != null:
				check(arrival.player.position.distance_to(FixedWorldProvider.point(road.exits.d010.spawn))<2 and not arrival.room_dressing.objects.wr_TG01.visible, "the return from the far side reuses the door pad and its existing gear receipt")
				await arrival.audio_service.shutdown()
			arrival.free()
	if is_instance_valid(session): session.free()
	if in_road:
		var rejected := document.duplicate(true)
		# A single collision vertex moves while every door, backdrop and reward stays put.
		rejected.entities.east_road.properties.points[0][0] += 1
		writer = FileAccess.open(slot.path, FileAccess.WRITE)
		writer.store_buffer(fixture)
		writer.close()
		session = OrdinaryRoomSession.new()
		root.add_child(session)
		check(session.open(rejected, slot, null, catalog)=="room_content_save_version_mismatch" and FileAccess.get_file_as_bytes(slot.path)==fixture, "moving an actual terrain vertex rejects an unaudited changed layout")
		session.free()
		var art_revision := document.duplicate(true)
		art_revision.scenery.pieces = []
		art_revision.root.properties.erase("terrain_paint")
		art_revision.lesson.check = "新的文字排版"
		check(WorldRoomDocument.save_identity(art_revision,catalog.bundle_sha256)==expected_version, "changing static scenery and text retains the opted-in layout identity")
		session = OrdinaryRoomSession.new()
		root.add_child(session)
		check(session.open(art_revision, slot, null, catalog).is_empty() and session.state.value.receipts==original.receipts, "the published save opens through the normal room after an art-only change")
		if session.room != null: await session.audio_service.shutdown()
		session.free()
		art_revision.scenery["terrace_lesson"] = {"event":"verify_interaction"}
		check(WorldRoomDocument.save_identity(art_revision,catalog.bundle_sha256)!=expected_version, "a gameplay consumer nested in scenery still affects the layout identity")
	for suffix: String in ["",".backup",".tmp",".corrupt"]:
		if FileAccess.file_exists(slot.path+suffix): DirAccess.remove_absolute(slot.path+suffix)

## Both native layouts were captured on the return from P20. The newer one
## has already paid the five scout coins, with the three grub coins still loose.
func previous_channel(source: String, in_room: bool) -> void:
	var file_bytes := FileAccess.get_file_as_bytes(source)
	var old_payload: Dictionary = JSON.parse_string(file_bytes.get_string_from_utf8()).payload
	var slot := PlayableWorldSave.new()
	var folder := "user://prior_weir_%d_%s" % [OS.get_process_id(), in_room]
	DirAccess.make_dir_recursive_absolute(folder)
	slot.configure_legacy_import(folder.path_join(PlayableWorldSave.SLOT_PATH.get_file()))
	var source_slot := folder.path_join("playable_world_v37.json") if in_room else slot.path
	var channel := WorldRoomDocument.read(catalog.room_document("P19").path)
	var cellar := WorldRoomDocument.read(catalog.room_document("P20").path)
	if in_room:
		check(DirAccess.copy_absolute(source,source_slot)==OK,"install the actual preceding P19 slot")
	else:
		var progress := old_payload.duplicate(true)
		progress.room="P20"
		progress.entry="d331"
		progress.content_version="179c0c8dba91a2366acd74237a4b5af8296320abca3b4f86de3f13bc3d536001" # published v37 P20
		progress.enemies={}
		progress.mechanisms={}
		slot.content_version=progress.content_version
		check(slot.commit(progress,100),"save a P20 visit retaining the preceding channel snapshot")
	var before := FileAccess.get_file_as_bytes(source_slot)
	var session := OrdinaryRoomSession.new()
	root.add_child(session)
	var error := session.open(channel if in_room else cellar,slot,null,catalog)
	check(error.is_empty(),"open the P19/P20 route with a preceding weir save: "+error)
	if error.is_empty():
		if not in_room:
			var back := OrdinaryRoomSession.new()
			root.add_child(back)
			error=back.open(channel,null,session,catalog,"d331")
			check(error.is_empty(),"re-enter the rebuilt weir from the old P20 visit")
			await session.audio_service.shutdown()
			session.free()
			session=back
		if error.is_empty():
			for frame in 8: await physics_frame
			var value := session.state.value
			check(session.player.is_on_floor() and session.player.position.distance_to(FixedWorldProvider.point(channel.exits.d331.spawn))<3,"the original door reaches today's supported outlet")
			check(value.receipts==old_payload.receipts and value.services.gold==old_payload.services.gold,"migration preserves the patrol receipt without paying it again")
			var scout_was_defeated: bool = old_payload.enemies.get("silt_channel_scout",{}).get("health",1)==0
			check(session.room.enemies.dry_bank_grub.health.terminal and session.room.enemies.silt_channel_scout.health.terminal==scout_was_defeated,"restore each existing patrol and introduce the scout only in the older single-patrol save")
			var retained: Dictionary=value.services.drops
			check(retained.size()==old_payload.services.drops.size(),"retain every individual loose coin")
			for id: String in old_payload.services.drops:
				check(retained.has(id) and retained[id].source==old_payload.services.drops[id].source and retained[id].amount==old_payload.services.drops[id].amount,"preserve the identity and amount of "+id)
				if retained.has(id):
					var actor_id := "silt_channel_scout" if retained[id].source.begins_with("enemy:P19/silt_channel_scout:") else "dry_bank_grub"
					check(FixedWorldProvider.point(retained[id].safe).distance_to(FixedWorldProvider.point(channel.entities[actor_id].properties.point))<40,"retain the reachable bank of each loose coin")
			if in_room: check(FileAccess.get_file_as_bytes(source_slot)==before and not FileAccess.file_exists(slot.path),"native resume leaves the preceding file intact until a write")
			check(session.checkpoint() and slot.load_profile().payload.content_version==WorldRoomDocument.save_identity(channel,catalog.bundle_sha256),"checkpoint the relocated room on its actual identity")
			var continued := OrdinaryRoomSession.new()
			root.add_child(continued)
			var reopened := continued.open(channel,slot,null,catalog)
			check(reopened.is_empty(),"reload the migrated two-bank checkpoint")
			if reopened.is_empty():
				for frame in 8: await physics_frame
				check(continued.room.enemies.silt_channel_scout.health.terminal==scout_was_defeated and continued.room.enemies.dry_bank_grub.health.terminal,"a repeated load keeps both patrol outcomes")
				check(continued.state.value.receipts==old_payload.receipts and continued.services.ledger().gold==old_payload.services.gold and continued.state.value.services.drops.size()==old_payload.services.drops.size(),"reloading does not re-award collected coins or create more loose units")
				await continued.audio_service.shutdown()
			continued.free()
			await session.audio_service.shutdown()
	session.free()
	for name: String in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)

func published_plains_chests(original: Dictionary) -> void:
	var layouts := {
		"P01":"ce4465ed5a3892ce40051893c4b34c9affbe6d9a080f82e5a99696e2cd52b365",
		"P03":"0d69a4fe02606520baa06f497d724995063175979c944f5daa75ecf0eab6be6a",
		"P16":"e6f51f99635ad0f153ddb19a0ffb176683e4d2d31b909f3ec0df346840f40346",
		"P17":"7438bacc70b531b09fb52b26901090bb6875436588712d41d0a900f2d78d94d4",
		"P19":"b24a3d3f5ade8b6f9b146c997c9f39dd993f0fea7b103c6fa4e25b24839da0ad"}
	var contents := {"P01":"p01_loft_coin_chest","P03":"scatter22_P03","P16":"coin20_P16","P17":"scatter22_P17"}
	var progress := original.duplicate(true)
	progress.visited_states={}
	for id: String in layouts:
		progress.visited_states[id]={"content_version":layouts[id],"mechanisms":{},"enemies":{}}
		if contents.has(id):
			var key: String=contents[id] if id=="P01" else "income:"+str(contents[id])
			var digest: String
			if id=="P01":
				var doc:=WorldRoomDocument.read(catalog.room_document(id).path)
				var action: Dictionary=doc.actions.filter(func(row):return row.id==key)[0]
				digest=MetaSaveService.canonical_json(action).sha256_text()
			else:
				var amount:=int(catalog.lookup("coin_caches",contents[id]).row.amount)
				digest=str(amount).sha256_text()
			progress.receipts[key]={"source":key,"source_hash":digest,"revision":2}
	progress.services.gold=57
	progress.gear_ids.carried=["TG02"]
	progress.inventory.time_gear=1
	var relic: Dictionary=catalog.lookup("rewards","wr_TG02").row
	progress.receipts.wr_TG02={"source":"wr_TG02","source_hash":MetaSaveService.canonical_json(relic).sha256_text(),"revision":3}
	for id: String in layouts:
		var slot:=PlayableWorldSave.new()
		slot.configure_world("user://review_pickups_%s_%d.json"%[id,OS.get_process_id()],false)
		progress.room=id
		progress.entry=""
		progress.content_version=layouts[id]
		slot.content_version=layouts[id]
		check(slot.commit(progress,5),"write an already-collected checkpoint from the published "+id)
		var saved_bytes:=FileAccess.get_file_as_bytes(slot.path)
		var room:=OrdinaryRoomSession.new()
		root.add_child(room)
		var doc:=WorldRoomDocument.read(catalog.room_document(id).path)
		var opened:=room.open(doc,slot,null,catalog)
		check(opened.is_empty(),"continue all previous reward/terrain layouts from "+id+" "+opened)
		if opened.is_empty():
			for other: String in layouts:
				var other_doc:=WorldRoomDocument.read(catalog.room_document(other).path)
				check(room.state.value.visited_states[other].content_version==WorldRoomDocument.save_identity(other_doc,catalog.bundle_sha256),"prior visit from %s to %s is ready for its return"%[id,other])
			if contents.has(id):
				var chest:=room.room.physical_action(contents[id]) as WorldCoinChest
				check(chest!=null and chest.opened(),"the original receipt opens the replacement "+id+" chest")
			check(room.state.value.receipts==JSON.parse_string(saved_bytes.get_string_from_utf8()).payload.receipts and room.services.ledger().gold==57 and room.state.value.gear_ids.carried==["TG02"] and not room.acquisition.active,"retain each receipt and gear without another payout or ceremony")
			check(FileAccess.get_file_as_bytes(slot.path)==saved_bytes and room.checkpoint(),"reading preserves the original until the next accepted write")
			await room.audio_service.shutdown()
		room.free()
		for suffix: String in ["",".backup",".tmp"]:
			if FileAccess.file_exists(slot.path+suffix): DirAccess.remove_absolute(slot.path+suffix)

func expected_enemies(room: String, old: Dictionary) -> Dictionary:
	var doc:=WorldRoomDocument.read(catalog.room_document(room).path)
	var next:=old.duplicate(true)
	for id: String in next:
		var actor: Dictionary=next[id]
		var point: Array=doc.entities[id].properties.point
		for key: String in ["position","home","attack_origin","attack_goal"]: actor[key]=point
		actor.erase("corpse")
	return next

func expected_rest(before: Dictionary) -> Dictionary:
	var doc:=WorldRoomDocument.read(catalog.room_document(before.room).path)
	var entry: String=before.get("entry","")
	if doc.room_id=="P04" and entry.is_empty(): entry="d003"
	var point: Array=doc.root.properties.start_point if entry.is_empty() else doc.exits[entry].spawn
	return {"room":before.room,"entry":entry,"point":point}

func expected_release(before: Dictionary) -> Dictionary:
	var next:=before.duplicate(true)
	var doc:=WorldRoomDocument.read(catalog.room_document(next.room).path)
	next.content_version=WorldRoomDocument.save_identity(doc,catalog.bundle_sha256)
	next.enemies=expected_enemies(next.room,before.enemies)
	next.rest=expected_rest(before.rest)
	for id: String in next.visited_states:
		var cached:=WorldRoomDocument.read(catalog.room_document(id).path)
		next.visited_states[id].content_version=WorldRoomDocument.save_identity(cached,catalog.bundle_sha256)
		next.visited_states[id].enemies=expected_enemies(id,before.visited_states[id].enemies)
	# Only the in-flight spatial effects expire. Verify timers, cooldowns and
	# the rest of the native ledger by comparing the complete dictionaries.
	next.services.effects.erase("field")
	var issuers:={"chest:P03/scatter22_P03":"scatter22_P03","chest:P05/scatter22_P05":"scatter22_P05",
		"chest:P06/scatter22_P06":"scatter22_P06","chest:P06/coin20_P06":"cart_purse","enemy:P04/road_grub:cycle:1.0":"road_grub"}
	for coin: Dictionary in next.services.drops.values():
		var rebuilt:=WorldRoomDocument.read(catalog.room_document(coin.room).path)
		var placement: Dictionary=rebuilt.entities[issuers[coin.source]].properties
		coin.position=placement.get("point",placement.get("position"))
		coin.safe=coin.position.duplicate()
		coin.velocity=[0,0]
		coin.settled=false
		coin.returning=false
	return next

func released_road_slots() -> void:
	var folder:="user://published_road_slots_%d"%OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(folder)
	var previous:=folder.path_join("playable_world_v34.json")
	var slot:=PlayableWorldSave.new()
	slot.configure_legacy_import(folder.path_join(PlayableWorldSave.SLOT_PATH.get_file()))
	for sample: String in ["old_road_review_save.json","old_road_derrick_save.json","v34_old_road_last.json"]:
		var fixture:="res://tests/fixtures/"+sample
		DirAccess.copy_absolute(fixture,previous)
		var before: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(fixture)).payload
		var loaded:=slot.load_profile()
		check(loaded.accepted and not loaded.get("payload",{}).is_empty(),"restore a real native v34 old-road slot: "+sample)
		if loaded.accepted and not loaded.payload.is_empty():
			var now: Dictionary=loaded.payload
			check(now.room=="P04" and now.gear_ids==before.gear_ids and now.receipts==before.receipts,"all published road layouts retain their actual gear identity and receipts")
			if sample=="v34_old_road_last.json": check(now.enemies==expected_enemies("P04",before.enemies) and now.mechanisms==before.mechanisms and now.rest==expected_rest(before.rest),"restore the patrols at their placements and the east-side rest on the new apron")
		check(not FileAccess.file_exists(slot.path) and FileAccess.get_file_as_bytes(previous)==FileAccess.get_file_as_bytes(fixture),"opening the title leaves both release slots untouched")
	var older:=WorldSaveService.new()
	older.save_kind="playable_world"
	older.configure(folder.path_join("playable_world_v29.json"),false)
	var payload: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/v34_old_road_last.json")).payload
	payload.content_version="a42956f6a3cfb785d4bc95cc3dd36b8e5c26d5d65dc2c7c208f634e42b2f571b"
	older.content_version=payload.content_version
	check(older.commit(payload,1),"install an older eligible profile beneath v34")
	var reset:=WorldSaveService.new()
	reset.save_kind="playable_world"
	reset.configure(previous,false)
	reset.content_version="playable_world_new_game".sha256_text()
	check(reset.commit({"new_game":true},1) and not slot.startup_room().has_save,"a deliberate newer reset cannot resurrect the older release")
	for name: String in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)

## Real published native profiles. The last v38 fork includes a live patrol and three loose coins.
## Open the ordinary title and continue button, then checkpoint and open again.
func published_forest_approach(fixture: String, release: int) -> void:
	var original := FileAccess.get_file_as_bytes(fixture)
	var before: Dictionary = JSON.parse_string(original.get_string_from_utf8()).payload
	var folder := "user://published_forest_%d"%OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(folder)
	var older := folder.path_join("playable_world_v%d.json"%release)
	for suffix: String in ["",".backup"]:
		check(DirAccess.copy_absolute(fixture,older+suffix)==OK,"install the published forest arrival")
	var slot := PlayableWorldSave.new()
	slot.configure_legacy_import(folder.path_join(PlayableWorldSave.SLOT_PATH.get_file()))
	if release==38:
		var imported:=slot.load_profile()
		var expected:=expected_release(before)
		check(imported.accepted and imported.payload==expected and imported.revision==JSON.parse_string(original.get_string_from_utf8()).profile_revision,
			"translate room coordinates and spatial effects while retaining the full journal and revision")
	var scene: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	for first: bool in [true,false]:
		var shell := scene.instantiate() as WorldShell
		shell.storage=slot
		root.add_child(shell)
		await process_frame
		var resume := shell.page_host.find_child("ContinueAdventure",true,false) as Button
		check(shell.page==&"title" and resume!=null and not resume.disabled,"the published profile enables its actual continue button")
		if resume!=null and not resume.disabled:
			resume.pressed.emit()
		for frame in 8: await physics_frame
		if shell.world==null or shell.world.active==null:
			check(false,"title could not open P05")
		else:
			var host:=shell.world
			var room:=host.active
			check(room.room.room_id=="P05" and room.state.value.entry==before.entry and room.player.is_on_floor()
				and room.player.position.distance_to(FixedWorldProvider.point(host.active_doc.exits[before.entry].spawn))<3,
				"stand on the new formal forest road at the old door")
			check(room.state.value.receipts==before.receipts and room.state.value.gear_ids==before.gear_ids
				and room.state.value.inventory==before.inventory and room.state.value.flags==before.flags
				and room.services.ledger().gold==before.services.gold and room.state.value.rest==expected_rest(before.rest) and not room.acquisition.active,
				"restore sidearm and TG01 exactly once, on the registered rest-room landing or replaying an award")
			var road: Dictionary=room.state.value.visited_states.P04
			var new_road:=WorldRoomDocument.read(catalog.room_document("P04").path)
			check(road.content_version==WorldRoomDocument.save_identity(new_road,catalog.bundle_sha256)
				and road.enemies==expected_enemies("P04",before.visited_states.P04.enemies) and road.mechanisms==before.visited_states.P04.mechanisms,
				"P04 restores both live patrols at their registered placements")
			if first: check(not FileAccess.file_exists(slot.path),"title and read-only resume leave the current slot empty")
			check(room.checkpoint(),"checkpoint the formal P05")
		check(await preload("world_audio_cleanup.gd").drain(shell),"release title and field audio")
		shell.free()
		await process_frame
		check(FileAccess.get_file_as_bytes(older)==original and FileAccess.get_file_as_bytes(older+".backup")==original,"both original release files remain byte-identical")
	for name: String in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)

## Published v38 native saves from commit 54b265aa. Three of the six issued
## coins had been collected and the other three were still on the old shelf.
func fork_chest_from_previous_layout(fixture_name: String) -> void:
	var bytes := FileAccess.get_file_as_bytes("res://tests/fixtures/"+fixture_name)
	var old: Dictionary = JSON.parse_string(bytes.get_string_from_utf8()).payload
	var slot := PlayableWorldSave.new()
	var folder:="user://fork_chest_%d"%OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(folder)
	slot.configure_legacy_import(folder.path_join(PlayableWorldSave.SLOT_PATH.get_file()))
	var source_slot:=folder.path_join("playable_world_v38.json")
	var writer:=FileAccess.open(source_slot,FileAccess.WRITE)
	writer.store_buffer(bytes)
	writer.close()
	var host:=WorldGameHost.new()
	host.storage=slot
	root.add_child(host)
	for tick in 8: await physics_frame
	check(host.active!=null and host.active.room.room_id==old.room,"continue published "+old.room+" from the published v38 slot: "+host.last_error)
	if host.active!=null:
		var first:=host.active
		check(first.player.is_on_floor() and first.player.position.distance_to(FixedWorldProvider.point(host.active_doc.exits[old.entry].spawn))<3,
			"old "+old.room+" arrival remains supported at its own gate")
		check(not FileAccess.file_exists(slot.path) and FileAccess.get_file_as_bytes(source_slot)==bytes and first.state.value.receipts==old.receipts,
			"read-only resume keeps the original envelope and every committed receipt")
		if old.visited_states.has("P06"):
			var receiving_road:=WorldRoomDocument.read(catalog.room_document("P06").path)
			check(first.state.value.visited_states.P06.content_version==WorldRoomDocument.save_identity(receiving_road,catalog.bundle_sha256),
				"the saved return through d005 can revisit the new P06 bank")
			var confirmed: Dictionary=first.state.value.visited_states.P06
			var unverified:=confirmed.duplicate(true)
			unverified.erase("content_version")
			first.state.value.visited_states.P06=unverified
			host.enter_room("P06","d005")
			check(host.active==first and host.last_error=="room_content_save_version_mismatch" and not FileAccess.file_exists(slot.path) and FileAccess.get_file_as_bytes(source_slot)==bytes,
				"an unsigned P06 snapshot cannot select a landing or rewrite the source checkpoint")
			first.state.value.visited_states.P06=confirmed
		if old.room!="P05":
			var doc:=WorldRoomDocument.read(catalog.room_document("P05").path)
			check(first.state.value.visited_states.P05.content_version==WorldRoomDocument.save_identity(doc,catalog.bundle_sha256),
				"migrate the cached fork on the far side of its upper exit")
			if old.visited_states.has("F01"):
				var forest:=WorldRoomDocument.read(catalog.room_document("F01").path)
				check(first.state.value.visited_states.F01.content_version==WorldRoomDocument.save_identity(forest,catalog.bundle_sha256),"the forest forecourt cached on the same journey remains revisitable")
			var gate: Dictionary = host.active_doc.exits[old.entry]
			var shaft_x := FixedWorldProvider.point(gate.point).x
			var toward := signf(shaft_x-first.player.position.x)
			var body := first.player.get_node("CollisionShape2D") as CollisionShape2D
			var drop_x := shaft_x+toward*(body.shape as RectangleShape2D).size.x*0.5
			first.controller.router.set_move_axis(toward)
			for tick in 200:
				await physics_frame
				if host.active!=first and not host.crossing: break
				if host.active==first and (drop_x-first.player.position.x)*toward<=0:
					first.controller.router.set_move_axis(0)
			host.active.controller.router.set_move_axis(0)
			check(host.active!=first and host.active.room.room_id=="P05" and host.active.state.value.entry==old.entry
				and host.last_error.is_empty(),"walk from the restored P06 apron back through its physical d005 mouth")
			for tick in 8: await physics_frame
		var room:=host.active
		var chest:=room.room.physical_action("scatter22_P05") as WorldCoinChest
		check(chest!=null and room.room.room_id=="P05" and room.player.is_on_floor(),"restore the physical fork, chest and standing apron")
		if chest!=null:
			var ledger:=room.services.ledger()
			check(chest.opened() and room.state.value.receipts==old.receipts and room.state.value.gear_ids==old.gear_ids
				and room.state.value.rest==expected_rest(old.rest) and room.state.value.cycle==old.cycle and ledger.gold==3,
				"the old chest stays open and the three loose coins do not enter the wallet on load")
			var identities_ok: bool=ledger.drops.size()==old.services.drops.size()
			for id: String in old.services.drops:
				var drop: Dictionary=ledger.drops.get(id,{})
				var previous: Dictionary=old.services.drops[id]
				identities_ok=identities_ok and drop.get("id")==id and drop.get("source")==previous.source and drop.get("amount")==previous.amount and FixedWorldProvider.point(drop.safe).distance_to(chest.position)<1
			check(identities_ok,"all pending units keep their own ID, amount and source and return to the relocated chest")
			var new_patrol: EnemyActor=room.room.enemies.get("ditch_patrol")
			check(new_patrol!=null and not new_patrol.health.terminal,"the formerly empty ditch receives its new live patrol")
			if old.entry=="d004":
				var strip:=FixedWorldProvider.rect(host.active_doc.entities.marker_briar.properties.bounds)
				var hp:=room.controller.actor_resources.health.current
				for anchor: Dictionary in room.room.retry_anchors:
					if FixedWorldProvider.rect(anchor.bounds).intersects(strip):
						room.player.reset_at(FixedWorldProvider.point(anchor.point))
						for tick in 6: await physics_frame
						break
				if room.controller.actor_resources.health.current==hp:
					room.player.reset_at(Vector2(strip.get_center().x,strip.position.y-12))
				for tick in 65:
					await physics_frame
					if room.controller.actor_resources.health.current<hp: break
				for tick in 150:
					await physics_frame
					if not host.crossing: break
				check(room.controller.actor_resources.health.current==hp-1 and room.controller.active and room.player.is_on_floor()
					and chest.opened() and room.services.ledger().gold==3 and room.services.ledger().drops.size()==3
					and room.state.value.receipts==old.receipts,"retrying the new thorn hazard keeps all old pickup and issue receipts")
			room.player.reset_at(chest.position)
			for tick in 90:
				await physics_frame
				if room.services.ledger().drops.is_empty(): break
			check(not chest.open_chest(room.state.revision) and room.services.ledger().gold==6 and room.services.ledger().drops.is_empty(),
				"collect the remaining three by contact once and reject another chest opening")
			check(room.checkpoint(),"persist the resumed fork")
			var back := "F01" if old.room=="P06" else "P04"
			var edge := "d222" if back=="F01" else "d004"
			if old.room=="P05" and old.entry=="d005":
				back="P06"
				edge="d005"
			host.enter_room(back,edge)
			for tick in 8: await physics_frame
			check(host.active.room.room_id==back and host.active.player.is_on_floor(),"revisit "+back+" on its supported entry")
			host.enter_room("P05",edge)
			for tick in 8: await physics_frame
			check(host.active.room.room_id=="P05" and host.active.services.ledger().gold==6 and host.active.services.ledger().drops.is_empty()
				and host.active.room.physical_action("scatter22_P05").opened(),"a second crossing keeps a single payout")
		await host.active.audio_service.shutdown()
	host.free()
	for tick in 2: await physics_frame
	check(FileAccess.get_file_as_bytes(source_slot)==bytes,"checkpoints on the current release preserve the original v38 file")
	for name: String in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)

## Native checkpoints written on either side of d005 by the issued rooms:
## v38 (893f2a9d) and v41 (6f8b3723), with TG01 and three loose P05 coins.
func issued_mill_apron(start: String, release := 41) -> void:
	var sample := "res://tests/fixtures/v%d_%s_d005.json" % [release,start.to_lower()]
	var original := FileAccess.get_file_as_bytes(sample)
	var before: Dictionary = JSON.parse_string(original.get_string_from_utf8()).payload
	var folder := "user://mill_apron_%d_%s_%d" % [release,start,OS.get_process_id()]
	DirAccess.make_dir_recursive_absolute(folder)
	var path := folder.path_join(PlayableWorldSave.SLOT_PATH.get_file())
	var source := folder.path_join("playable_world_v%d.json" % release)
	var slot := PlayableWorldSave.new()
	slot.configure_legacy_import(path)
	check(DirAccess.copy_absolute(sample,source)==OK,"install actual native checkpoint on "+start)
	var host := WorldGameHost.new()
	host.storage=slot
	root.add_child(host)
	for frame in 10: await physics_frame
	if host.active==null:
		check(false,"open issued "+start+" through the world host: "+host.last_error)
	else:
		var current_doc:=WorldRoomDocument.read(catalog.room_document("P06").path)
		var current:=WorldRoomDocument.save_identity(current_doc,catalog.bundle_sha256)
		var expected:=expected_release(before)
		check(host.active.state.value==expected,"migrate the cached P06 visit and eastern road patrol while preserving all reward and player state")
		check(host.active.player.is_on_floor() and host.active.state.value.entry=="d005" and host.active.player.position.distance_to(FixedWorldProvider.point(host.active_doc.exits.d005.spawn))<3,"stand on the actual P05/P06 d005 apron")
		check(FileAccess.get_file_as_bytes(source)==original and not FileAccess.file_exists(path),"opening an issued checkpoint never writes on read")
		var other := "P05" if start=="P06" else "P06"
		for dest: String in [other,start]:
			host.enter_room(dest,"d005")
			for frame in 8: await physics_frame
			var active:=host.active
			check(active.room.room_id==dest and active.player.is_on_floor() and host.last_error.is_empty(),"revisit adjacent room "+dest)
			check(active.services.ledger().gold==before.services.gold and active.state.value.gear_ids==before.gear_ids and active.state.value.receipts==before.receipts,"crossing preserves currency, collected gear and all receipts")
			if dest=="P06":
				var till:=active.room.physical_action("coin20_P06") as WorldCoinChest
				var shoulder:=active.room.physical_action("scatter22_P06") as WorldCoinChest
				check(till!=null and shoulder!=null and not till.opened() and not shoulder.opened(),"both newly built P06 chests start available")
		check(host.active.checkpoint(),"save the resumed apron into the active v43 slot")
		var committed:=slot.load_profile()
		check(committed.accepted and committed.payload.visited_states.P06.content_version==current and committed.payload.services.gold==3,"persist translated P06 visit and original wallet")
		await host.active.audio_service.shutdown()
	host.free()
	check(FileAccess.get_file_as_bytes(source)==original,"first v43 checkpoint leaves the old release slot intact")
	for name: String in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)

## These three checkpoints are native PR169 (6e60a609) saves. They were
## recorded after the two mill chests issued 47 uncollected coins. The road
## checkpoint also has five loose ravine coins and three from the defeated road grub.
func issued_formal_mill(start: String, release := 41) -> void:
	var folder := "user://published_mill_%s_%d" % [start,OS.get_process_id()]
	DirAccess.make_dir_recursive_absolute(folder)
	var source := folder.path_join("playable_world_v%d.json"%release)
	var fixture := "res://tests/fixtures/v42_mill_neighbor.json" if release==42 else "res://tests/fixtures/v41_mill_%s.json" % start.to_lower()
	var bytes := FileAccess.get_file_as_bytes(fixture)
	var original: Dictionary = JSON.parse_string(bytes.get_string_from_utf8())
	check(DirAccess.copy_absolute(fixture,source)==OK,"install the PR169 "+start+" checkpoint")
	var slot:=PlayableWorldSave.new()
	slot.configure_legacy_import(folder.path_join(PlayableWorldSave.SLOT_PATH.get_file()))
	var translated:=slot.load_profile()
	var expected:=expected_release(original.payload)
	check(translated.accepted and translated.get("payload")==expected and translated.revision==original.profile_revision,
		"keep the complete native "+start+" journal and translate each affected cached room")
	var scene_rooms: Array
	match start:
		"P04": scene_rooms=[["P04","d003"],["P03","d003"]]
		"P07": scene_rooms=[["P07","d006"],["P06","d006"]]
		"P06": scene_rooms=[["P06","d014"],["P10","d014"],["P06","d014"]]
	for fresh: bool in [true,false]:
		var host:=WorldGameHost.new()
		host.storage=slot
		root.add_child(host)
		for tick in 10: await physics_frame
		if host.active==null:
			check(false,"open native "+start+" through the world host: "+host.last_error)
			host.free()
			break
		if fresh: check(not FileAccess.file_exists(slot.path),"read the PR169 profile without creating a v43 slot")
		for destination: Array in scene_rooms:
			if host.active.room.room_id!=destination[0]: host.enter_room(destination[0],destination[1])
			for tick in 10: await physics_frame
			var room:=host.active
			var id: String=destination[0]
			check(room.room.room_id==id and host.last_error.is_empty() and room.player.is_on_floor()
				and room.player.position.distance_to(FixedWorldProvider.point(host.active_doc.exits[destination[1]].spawn))<3,
				"the rebuilt "+id+" restores and supports the body at "+str(destination[1]))
			check(room.services.ledger().gold==3 and room.state.value.gear_ids==original.payload.gear_ids
				and room.state.value.receipts==original.payload.receipts and room.state.value.flags==original.payload.flags,
				"previous awards, W, TG01, wallet and opened chest receipts survive the visit to "+id)
			if id=="P06":
				for chest: String in ["coin20_P06","scatter22_P06"]:
					var box:=room.room.physical_action(chest) as WorldCoinChest
					check(box!=null and box.opened() and not box.open_chest(room.state.revision),"the issued mill chest rejects a second payout: "+chest)
			if id=="P04":
				check(room.room.enemies.road_grub.health.terminal and not room.room.enemies.bridge_scout.health.terminal,"only the old east-side defeat is restored at the new patrol site")
			if id=="P03":
				check(room.room.physical_action("scatter22_P03").opened(),"restore the ravine chest at its current placement")
			var face:=0
			for unit: Dictionary in room.services.ledger().drops.values():
				if unit.room=="P06": face+=int(unit.amount)
			check(face==47,"all 47 issued mill coins remain in the world")
		check(host.active.checkpoint(),"commit the migrated route")
		await host.active.audio_service.shutdown()
		host.free()
		await process_frame
		check(FileAccess.get_file_as_bytes(source)==bytes,"a successful v43 save preserves the original "+start+" bytes")
		# Resume the new slot at the last completed destination.
		scene_rooms=[scene_rooms.back()]
	for name: String in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)

## Native P07 was a receiver in v42. A valid checksum does not grant a
## previously unbound room or authorize an unknown layout inside a visit.
## A station marks its current room for renewal on departure. The next room
## transition consumes the marker, keeping the dead enemy dead until then.
func refresh_after_migration(marker_only: bool) -> void:
	var folder:="user://old_station_%d_%d"%[int(marker_only),OS.get_process_id()]
	DirAccess.make_dir_recursive_absolute(folder)
	var fixture: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/v41_mill_p04.json"))
	var before: Dictionary=fixture.payload
	if marker_only: before.visited_states.P04={"refresh_on_leave":true}
	else: before.visited_states.P04.refresh_on_leave=true
	var writer:=WorldSaveService.new()
	writer.save_kind="playable_world"
	writer.content_version=before.content_version
	writer.configure(folder.path_join("playable_world_v41.json"),false)
	check(writer.commit(before,fixture.profile_revision),"install the station's pre-departure state")
	var bytes:=FileAccess.get_file_as_bytes(writer.path)
	var slot:=PlayableWorldSave.new()
	slot.configure_legacy_import(folder.path_join(PlayableWorldSave.SLOT_PATH.get_file()))
	var host:=WorldGameHost.new()
	host.storage=slot
	root.add_child(host)
	for tick in 8: await physics_frame
	if host.active==null:
		check(false,"load rest marker on the real enemy patrol: "+host.last_error)
	else:
		check(host.active.room.enemies.road_grub.health.terminal and host.active.state.value.visited_states.P04.get("refresh_on_leave",false),
			"the old defeated actor remains until departure from the rested room")
		host.enter_room("P03","d003")
		for tick in 8: await physics_frame
		check(host.active.room.room_id=="P03" and host.active.state.value.visited_states.P04.enemies.is_empty()
			and not host.active.state.value.visited_states.P04.has("refresh_on_leave"),"leaving consumes the carried refresh marker")
		host.enter_room("P04","d003")
		for tick in 8: await physics_frame
		check(host.active.room.room_id=="P04" and not host.active.room.enemies.road_grub.health.terminal
			and host.active.state.value.cycle==before.cycle and host.active.state.value.receipts==before.receipts
			and host.active.services.ledger().gold==before.services.gold,"returning renews the patrol once without advancing the cycle or reissuing rewards")
		await host.active.audio_service.shutdown()
	host.free()
	check(FileAccess.get_file_as_bytes(writer.path)==bytes,"the station source stays byte-identical")
	for file: String in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)

func foreign_neighbor() -> void:
	var source:=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/v42_mill_neighbor.json")) as Dictionary
	var folder:="user://unrecognized_v42_%d"%OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(folder)
	var writer:=WorldSaveService.new()
	writer.save_kind="playable_world"
	writer.configure(folder.path_join("playable_world_v42.json"),false)
	var slot:=PlayableWorldSave.new()
	slot.configure_legacy_import(folder.path_join(PlayableWorldSave.SLOT_PATH.get_file()))
	for attempt: String in ["unknown_active","unknown_cached","unsigned_cache","malformed_cache","malformed_switch","malformed_refresh","future_room"]:
		var old:Dictionary=source.payload.duplicate(true)
		match attempt:
			"unknown_active": old.content_version="unpublished P07".sha256_text()
			"unknown_cached": old.visited_states.P06.content_version="unpublished mill".sha256_text()
			"unsigned_cache": old.visited_states.P06.erase("content_version")
			"malformed_cache": old.visited_states.P06.enemies={"bogus":{"health":0}}
			"malformed_switch": old.visited_states.P06.mechanisms={"lever":["invalid state"]}
			"malformed_refresh": old.visited_states.P06.refresh_on_leave="true"
			"future_room": old.room="P08"
		writer.content_version=old.content_version
		check(writer.commit(old,source.profile_revision),"write intact old checksum for "+attempt)
		var before:=FileAccess.get_file_as_bytes(writer.path)
		var rejected:=slot.load_profile()
		check(not rejected.accepted and rejected.reason=="room_content_save_version_mismatch" and not FileAccess.file_exists(slot.path) and FileAccess.get_file_as_bytes(writer.path)==before,
			"refuse "+attempt+" without altering either slot")
	for bad_field: String in ["inventory","rest"]:
		var bad: Dictionary=source.payload.duplicate(true)
		if bad_field=="inventory": bad.inventory.time_gear={}
		else: bad.rest.entry=["invalid gate"]
		writer.content_version=bad.content_version
		check(writer.commit(bad,source.profile_revision) and writer.commit(bad,source.profile_revision+1),"make checked primary and backup with a malformed "+bad_field)
		var bytes:=FileAccess.get_file_as_bytes(writer.path)
		check(not slot.load_profile().accepted and not FileAccess.file_exists(slot.path) and FileAccess.get_file_as_bytes(writer.path)==bytes,
			"invalid "+bad_field+" is refused before typed gameplay APIs")
	writer.content_version="foreign reset".sha256_text()
	check(writer.commit({"new_game":true},source.profile_revision+1) and not slot.load_profile().accepted,"a marker with a foreign content signature cannot silently mask progression")
	var version_one: Dictionary=source.payload.duplicate(true)
	version_one.services={"version":1,"gold":3,"drops":version_one.services.drops,"owned":{},"equipped":[]}
	writer.content_version=version_one.content_version
	check(writer.commit(version_one,source.profile_revision+2),"install the earlier world ledger without a spatial equipment field")
	var normalized:=slot.load_profile()
	check(normalized.accepted and normalized.payload.services.version==2 and normalized.payload.services.gold==3
		and normalized.payload.services.drops.size()==version_one.services.drops.size(),"normalize the historical ledger and translate its outstanding coin units")
	for file:String in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)

func run() -> void:
	check(catalog.load_locked().ok and catalog.load_bindings("res://config/imported_world/bindings.json").ok,"load current world")
	foreign_neighbor()
	await refresh_after_migration(false)
	await refresh_after_migration(true)
	var physical: Dictionary={"x":500.0,"y":500.0,"isotropic":true}
	check(WorldContentRoomBridge.valid_room_scale(physical,physical),"accept the locked v43 geometry unit")
	var historical: Dictionary={"x":300,"y":300,"isotropic":true}
	check(WorldContentRoomBridge.valid_room_scale(historical,historical),"accept the independently declared historical 300 unit")
	check(not WorldContentRoomBridge.valid_room_scale({"x":0,"y":0,"isotropic":true},{"x":0,"y":0,"isotropic":true}),"reject matching but nonpositive geometry units")
	check(not WorldContentRoomBridge.valid_room_scale(physical,{"x":300.0,"y":300.0,"isotropic":true}),"reject disagreement with the independent authoring measure")
	check(not WorldContentRoomBridge.valid_room_scale({"x":500,"y":300,"isotropic":true},physical),"reject a distorted room scale")
	var doc := WorldRoomDocument.read(catalog.room_document("P01").path)
	var path := "user://world_fingerprint_%s.json" % OS.get_process_id()
	var slot := PlayableWorldSave.new()
	slot.configure_world(path,false,"test")
	var session := OrdinaryRoomSession.new()
	root.add_child(session)
	check(WorldRoomDocument.save_identity(doc,catalog.bundle_sha256)==(JSON.stringify(doc)+":"+catalog.bundle_sha256).sha256_text(), "existing rooms keep their published full-document identity")
	var future_mode := doc.duplicate(true)
	future_mode.save_layout_version = 2
	check(WorldRoomDocument.view(future_mode).get("error")=="room_save_layout_version_invalid", "an unknown fingerprint mode cannot silently change a room's save contract")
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
	released_road_slots()
	await published_plains_chests(saved.payload)
	await issued_mill_apron("P06")
	await issued_mill_apron("P05")
	await issued_mill_apron("P06",38)
	for start: String in ["P04","P06","P07"]: await issued_formal_mill(start)
	await issued_formal_mill("P07",42)
	await legacy_import(saved.payload,"P06","7b32af79508d58c0cae13e66edb23bf51f1ea669ba18f119b299d36167ee4c78",41)
	await published_forest_approach("res://tests/fixtures/v37_forest_approach.json",37)
	await published_forest_approach("res://tests/fixtures/v38_final_fork.json",38)
	for name: String in ["v38_p05_open.json","v38_p06_revisit.json","v38_p05_upper_apron.json"]:
		await fork_chest_from_previous_layout(name)
	await legacy_import(saved.payload,"P05","d75d8b621eadd1ee94894524eecebbfa618ba581e8fe682d4be51b67e99269f9",34)
	for source: String in ["res://tests/fixtures/v37_p19_outlet.json","res://tests/fixtures/v37_p19_both_patrols.json"]:
		await previous_channel(source,true)
		await previous_channel(source,false)
	await legacy_import(saved.payload,"P16","c904ab34b06e39fe0a7812ed890466e15fc6d180e5251fb90644cd80d011e85a",34)
	await legacy_import(saved.payload,"P19","852f8168d2a27f231dd2b29efbac54efca6a4a76264abc43811496708ee51bfb",34)
	await legacy_import(saved.payload,"P19","525e53314a771de7f7e67ac43e19825dd0d428b8cc36dfe586d6c1f80ac2c909")
	await legacy_import(saved.payload,"P16","93076b47040ac8a1b1b6aef8c686e18b91f9b0844a04ff1eeb79434e7adce701")
	await legacy_import(saved.payload,"P04","a42956f6a3cfb785d4bc95cc3dd36b8e5c26d5d65dc2c7c208f634e42b2f571b")
	for fixture: String in ["old_road_review_save.json","old_road_derrick_save.json"]:
		await reviewed_old_road(fixture,"P04","d003")
		await reviewed_old_road(fixture,"P04","d010")
		await reviewed_old_road(fixture,"P17","d010")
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
