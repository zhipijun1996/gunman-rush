extends RefCounted
## Old slots are read in release order. Opening a migrated checkpoint never
## overwrites its original file, backup, or browser key.
const RoomRevisions := preload("world_room_save_revisions.gd")
const SOURCES := {
	41:{"bundle":"012fd7bfad4e14f14aa82704bda5c66c686f76198b430683d6b5dcf6229e4cef","rooms":["F01","F08","F16","P01","P02","P03","P04","P05","P06","P07","P10","P13","P16","P17","P19","P20"]},
	38:{"bundle":RoomRevisions.LAYOUT_BUNDLE,"rooms":["F01","F08","P01","P02","P03","P04","P05","P06","P13","P16","P17","P19","P20"]},
	37:{"bundle":"44a6f4ea7ba4bc123b1f1d26493223aa941565052145be9394106ad60cb952aa","rooms":["F08","P01","P02","P03","P04","P05","P13","P16","P17","P19","P20"]},
	34:{"bundle":"adc981aa8ddbbce1c47ab012700fac5541277f2d64d640c3940e0b53c1b1f6ea","rooms":["F08","P01","P02","P03","P04","P05","P13","P16","P17","P19"]},
	29:{"bundle":"ad2ba0d8fbf3d6b6f91b011b331cd54047226cb06bedf79673659e11b68ec3fb","rooms":["F08","P01","P02","P03","P04","P13","P16","P19"]}
}

static func read_compatible(folder: String, web: bool, profile: String) -> Dictionary:
	for release: int in SOURCES:
		var legacy := WorldSaveService.new()
		legacy.save_kind = "playable_world"
		legacy.payload_validator = func(payload: Dictionary) -> bool: return payload=={"new_game":true} or FixedWorldState.new().valid(payload)
		legacy.key_prefix = "gunman_rush.rebuild.world.v%d." % release
		legacy.configure(folder.path_join("playable_world_v%d.json" % release), web, profile)
		var saved := legacy.load_profile()
		if not saved.accepted: return saved
		if saved.payload.is_empty(): continue
		if saved.payload == {"new_game":true}:
			return {"accepted":true,"payload":{},"revision":0}
		var old: Dictionary = saved.payload
		if saved.get("envelope_content") != old.get("content_version"):
			return {"accepted":false,"reason":"invalid_world_payload"}
		var catalog := WorldContentCatalog.new()
		if not catalog.load_locked().ok or catalog.bundle_sha256!=RoomRevisions.TARGET_BUNDLE or not catalog.load_bindings("res://config/imported_world/bindings.json").ok:
			return {"accepted":false,"reason":"incompatible_world_catalog"}
		return migrate(saved, release, catalog)
	return {"accepted":true,"payload":{},"revision":0}

static func migrate(saved: Dictionary, release: int, catalog: WorldContentCatalog) -> Dictionary:
	var source: Dictionary = SOURCES[release]
	var mismatch := {"accepted":false,"reason":"room_content_save_version_mismatch"}
	var old: Dictionary = saved.payload
	var visits: Variant = old.get("visited_states",{})
	if not visits is Dictionary: return mismatch
	var next := saved.duplicate(true)
	var names: Array = [old.room]
	for id: Variant in visits:
		if id not in names: names.append(id)
	if old.rest.room not in names: names.append(old.rest.room)
	var active_doc := {}
	var active_version := ""
	for id: Variant in names:
		if id not in source.rooms: return mismatch
		var binding := catalog.room_document(id)
		if not binding.ok: return mismatch
		var doc := WorldRoomDocument.read(binding.path)
		if doc.get("room_id")!=id: return mismatch
		var previous := WorldRoomDocument.save_identity(doc, source.bundle)
		var current := WorldRoomDocument.save_identity(doc, catalog.bundle_sha256)
		var equivalent: Dictionary = RoomRevisions.SAME_TERRAIN.get(id,{})
		var change: Dictionary = RoomRevisions.REVISIONS.get(id,{}).duplicate()
		var layout_tag := WorldRoomDocument.save_identity(doc,RoomRevisions.LAYOUT_BUNDLE)
		if (not change.is_empty() and layout_tag!=change.to) or (not equivalent.is_empty() and layout_tag!=equivalent.to):
			return mismatch
		var same_layouts: Array = []
		if equivalent.has(release):
			same_layouts.append_array(equivalent[release])
		elif release>=38 or change.is_empty() or previous in change.from or (release==37 and previous==change.get("same_37")):
			same_layouts.append(previous)
		if not change.is_empty():
			if release==29:
				change.from = [change.v29_receiver]
			elif release==37:
				change.from = change.get("native_from",[])
			elif release==38:
				change.from = change.get("prior_local",[])
			elif release==41:
				change.from = []
		var data: Dictionary = next.payload
		var source_visit: Variant = visits.get(id,{})
		if not source_visit is Dictionary: return mismatch
		if release>=37 and visits.has(id) and not source_visit.has("content_version"): return mismatch
		var visit: Dictionary = data.get("visited_states",{}).get(id,{})
		var source_tag: Variant = source_visit.get("content_version")
		# A salt is not a wildcard for an unpublished model of a rebuilt room.
		if source_visit.has("content_version") and source_tag not in same_layouts and source_tag not in change.get("from",[]): return mismatch
		if id==old.room:
			active_doc=doc
			active_version=current
			if old.content_version in same_layouts:
				# The release has an audited mapping for this complete room state.
				data.content_version=current
			elif old.content_version not in change.get("from",[]):
				return mismatch
		var live: bool = id==old.room and old.content_version in same_layouts
		var keep_visit: bool = visits.has(id) and (source_tag in same_layouts or (id=="P03" and source_tag==null and release<=34))
		var standalone_rest: bool = old.rest.room==id and old.room!=id and not visits.has(id) and not same_layouts.is_empty()
		if live or keep_visit or standalone_rest:
			if not RoomRevisions.rebase_coordinates(data,doc,live,keep_visit): return mismatch
		if keep_visit: visit.content_version=current
		if change.is_empty():
			if visits.has(id) and visit.get("content_version",current)!=current: return mismatch
			continue
		if id==old.room and data.content_version==current:
			# The active room snapshot supersedes any older visit.
			if not visits.has(id) or visit.get("content_version")==current: continue
			# Its obsolete historical snapshot is superseded by the live room.
			data.visited_states.erase(id)
			continue
		if id!=old.room and not visits.has(id) and data.rest.room==id and same_layouts.is_empty():
			data.rest = {"room":id,"entry":change.arrival,"point":doc.exits[change.arrival].spawn.duplicate()}
		next=RoomRevisions.restore_room(next,active_doc,active_version,catalog,id,change)
		if not next.accepted: return mismatch
		visit = next.payload.get("visited_states",{}).get(id,{})
		if visits.has(id) and visit.get("content_version")!=current: return mismatch
	if next.payload.content_version!=active_version: return mismatch
	next.envelope_content=active_version
	return next
