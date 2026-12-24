extends RefCounted
## Earlier slots retain their published signatures.
const TARGET_BUNDLE := "e84e9d7f71b31c109122051100a830d03cff20636584060d26b7b919ec4205ac"
const REVIEWED_BUNDLE := "93e31e06adca48802b15334885c2586220951c75eddb0a58964fb8848bf052b7"
const RELEASES := [43,42,41,38,37,34,29]
static var _issued := {}

static func issued() -> Dictionary:
	if _issued.is_empty():
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://config/issued_world_layouts.json"))
		if data is Dictionary: _issued=data
	return _issued

static func accepts_visit(_id: String, visit: Dictionary, current: String) -> bool:
	return visit.is_empty() or visit.get("content_version")==current

static func restore(saved: Dictionary, doc: Dictionary, current: String, catalog: WorldContentCatalog) -> Dictionary:
	if not saved.get("accepted",false) or saved.get("payload",{}).is_empty(): return saved
	var before: Dictionary=saved.payload
	if before.room!=doc.room_id: return saved
	if catalog.bundle_sha256==REVIEWED_BUNDLE:
		return restore_reviewed_rooms(saved, doc, current, catalog, "v43_room_revisions")
	if catalog.bundle_sha256 != TARGET_BUNDLE: return saved
	var reviewed := restore_reviewed_rooms(saved, doc, current, catalog, "v45_room_revisions")
	if not is_same(reviewed, saved) or before.content_version == current: return reviewed
	for version: int in RELEASES:
		if before.content_version in issued().get(str(version),{}).get(before.room,[]):
			return migrate(saved,version,catalog)
	return saved

# An in-slot revision can affect a visited room even when Continue loads an
# unchanged neighbor. Authenticate each end of the change before moving facts.
static func restore_reviewed_rooms(saved: Dictionary, active_doc: Dictionary, current: String, catalog: WorldContentCatalog, certificate_set: String) -> Dictionary:
	var history: Dictionary = issued().get(certificate_set, {})
	var before: Dictionary = saved.payload
	var visits: Variant = before.get("visited_states", {})
	if not visits is Dictionary: return saved
	var next := saved
	for id: String in history:
		var pair: Dictionary = history[id]
		var visit: Variant = visits.get(id, {})
		if not visit is Dictionary: continue
		var predecessors: Array = pair.get("earlier", []).duplicate()
		predecessors.append(pair.previous)
		# Moving a room-local actor to the roster keeps terrain and loot intact.
		var same_geometry: Array = pair.get("same_geometry", [])
		predecessors.append_array(same_geometry)
		var active: bool = id == before.room and before.content_version in predecessors
		var cached: bool = visit.get("content_version", "") in predecessors
		# The active certificate cannot vouch for a different room-cache
		# certificate. A first rest can legitimately precede the first visit.
		if (id in ["P21", "P22"] or certificate_set == "v45_room_revisions") and active and not visit.is_empty():
			if not cached and visit.get("content_version") != pair.current and visit != {"refresh_on_leave": true}:
				# Leave the old signature intact; the normal active-room version
				# check will reject this slot without writing a new certificate.
				return saved
		if not active and not cached: continue
		var binding := catalog.room_document(id)
		if not binding.ok: return {"accepted": false, "reason": "room_content_save_version_mismatch"}
		var doc := WorldRoomDocument.read(binding.path)
		var target := WorldRoomDocument.save_identity(doc, catalog.bundle_sha256)
		if target != pair.current or (id == active_doc.room_id and target != current):
			return {"accepted": false, "reason": "room_content_save_version_mismatch"}
		if is_same(next, saved): next = saved.duplicate(true)
		if active:
			if certificate_set == "v45_room_revisions":
				next.payload.entry = arrival(doc, next.payload.entry)
			update_reviewed_room_state(next.payload, doc, certificate_set)
			next.payload.content_version = target
			next.envelope_content = target
		if cached:
			var destination: Dictionary = next.payload.visited_states[id]
			if not FixedWorldState.valid_enemy_snapshots(destination.get("enemies", {})) or not destination.get("mechanisms", {}) is Dictionary:
				return {"accepted": false, "reason": "room_content_save_version_mismatch"}
			update_reviewed_room_state(destination, doc, certificate_set)
			destination.content_version = target
		var prior_version: String = before.content_version if active else visit.content_version
		if prior_version in same_geometry: continue
		for drop: Dictionary in next.payload.get("services", {}).get("drops", {}).values():
			if drop.room != id: continue
			var from_grub: bool = id == "P01" and str(drop.source).begins_with("enemy:P01/well_grub:cycle:")
			var from_cache: bool = id == "P03" and drop.source == "chest:P03/scatter22_P03"
			var from_bank: bool = id == "P16" and drop.source == "chest:P16/coin20_P16"
			var from_mill: bool = id == "P06" and drop.source in ["chest:P06/coin20_P06", "chest:P06/scatter22_P06"]
			if from_grub or from_cache or from_bank or from_mill:
				var origin := coin_origin(drop.source, doc, doc.root.properties.start_point)
				drop.position = origin.duplicate()
				drop.safe = origin.duplicate()
				drop.velocity = [0, 0]
				drop.returning = false
				drop.settled = false
	return next

static func update_reviewed_room_state(room_state: Dictionary, doc: Dictionary, certificate_set: String) -> void:
	if certificate_set == "v45_room_revisions":
		room_state.enemies = actors_on_terrain(room_state.get("enemies",{}), doc)
		room_state.mechanisms = retained_mechanisms(room_state.get("mechanisms",{}), doc)
		return
	if doc.room_id != "P01": return
	var mechanisms: Dictionary = room_state.get("mechanisms", {})
	for retired: String in ["culvert_seal", "culvert_face", "well_grating"]:
		mechanisms.erase(retired)
	var actors: Dictionary = room_state.get("enemies", {})
	if actors.has("well_grub"):
		actors.merge(actors_on_terrain({"well_grub": actors.well_grub}, doc), true)

static func migrate(saved: Dictionary, release: int, catalog: WorldContentCatalog) -> Dictionary:
	var mismatch:={"accepted":false,"reason":"room_content_save_version_mismatch"}
	var allowed: Dictionary=issued().get(str(release),{})
	var old: Dictionary=saved.payload
	if not old.get("content_version") is String or not FixedWorldState.new().valid(old): return mismatch
	if old.content_version not in allowed.get(old.room,[]): return mismatch
	var old_visits: Variant=old.get("visited_states",{})
	if not old_visits is Dictionary: return mismatch
	var ids: Array=old_visits.keys()
	for id: Variant in ids:
		if not id is String: return mismatch
	for name: String in [old.room,old.rest.room]:
		if name not in ids: ids.append(name)
	var next: Dictionary=old.duplicate(true)
	if next.has("services"): next.services=WorldServices.normalize(next.services)
	var coins: Dictionary=next.get("services",{}).get("drops",{})
	for coin: Dictionary in coins.values():
		if coin.room not in ids: ids.append(coin.room)
	for id: String in ids:
		if not allowed.has(id): return mismatch
		var past: Variant=old_visits.get(id,{})
		if not past is Dictionary: return mismatch
		if old_visits.has(id):
			if past.has("refresh_on_leave") and not past.refresh_on_leave is bool: return mismatch
			if past.has("content_version"):
				if past.content_version not in allowed[id]: return mismatch
			elif release>34:
				# Resting on the first visit creates a marker before departure
				# has written a cache. The signed active room owns that marker.
				if id!=old.room or past!={"refresh_on_leave":true}: return mismatch
			if not FixedWorldState.valid_enemy_snapshots(past.get("enemies",{})): return mismatch
			var mechanisms: Variant=past.get("mechanisms",{})
			if not mechanisms is Dictionary: return mismatch
			for key: Variant in mechanisms:
				var state: Variant=mechanisms[key]
				if not key is String or not state is Dictionary or not WorldElementCatalog.state_error(state).is_empty(): return mismatch
		var binding:=catalog.room_document(id)
		if not binding.ok: return mismatch
		var doc:=WorldRoomDocument.read(binding.path)
		if doc.get("room_id")!=id or not WorldContentRoomBridge.check_passages(doc,catalog,binding.status=="authored").ok: return mismatch
		var tag:=WorldRoomDocument.save_identity(doc,catalog.bundle_sha256)
		var previous_identity: String = old.content_version if id == old.room else past.get("content_version", allowed[id][0])
		var same_layout := release == 43 and previous_identity == WorldRoomDocument.save_identity(doc,REVIEWED_BUNDLE)
		if old_visits.has(id):
			if past == {"refresh_on_leave":true}:
				next.visited_states[id] = past.duplicate()
			elif same_layout:
				next.visited_states[id].content_version = tag
			else:
				next.visited_states[id]={"content_version":tag,"enemies":actors_on_terrain(past.get("enemies",{}),doc),"mechanisms":retained_mechanisms(past.get("mechanisms",{}),doc)}
				if past.has("refresh_on_leave"): next.visited_states[id].refresh_on_leave=past.refresh_on_leave
		var start: Array=doc.root.properties.start_point
		if id==old.room:
			next.content_version=tag
			next.entry=arrival(doc,next.entry)
			if not same_layout:
				next.enemies=actors_on_terrain(old.enemies,doc)
				next.mechanisms=retained_mechanisms(old.get("mechanisms",{}),doc)
			if next.has("services"): EquipmentRuntime.clear_room_effects(next.services.effects)
		if id==old.rest.room:
			next.rest=restore_rest(old.rest,doc,release)
		if same_layout: continue
		for coin: Dictionary in coins.values():
			if coin.room!=id: continue
			var origin:=coin_origin(coin.source,doc,start)
			coin.position=origin.duplicate()
			coin.safe=origin.duplicate()
			coin.velocity=[0,0]
			coin.settled=false
			coin.returning=false
	return {"accepted":true,"revision":saved.revision,"payload":next,"envelope_content":next.content_version}

static func restore_rest(previous: Dictionary, doc: Dictionary, release: int) -> Dictionary:
	# The v45 release preserves v43 checkpoints except in the two rooms
	# where the accessible floor and physical arrivals moved.
	if release == 43 and doc.room_id not in ["P09","Z01"]: return previous.duplicate(true)
	var gate := arrival(doc, previous.get("entry",""))
	var entry: Dictionary = WorldBuildingRooms.entries(doc).get(gate,doc.exits.get(gate,{}))
	var fallback: Array = doc.root.properties.start_point
	if release == 43 and doc.room_id == "P09" and previous.point[1] >= 500:
		fallback = [previous.point[0], float(previous.point[1])-500]
	var point: Array = entry.get("spawn",doc.get("sites",{}).get(gate,{}).get("at",fallback))
	return {"room":doc.room_id,"entry":gate,"point":point.duplicate()}

static func arrival(doc: Dictionary, previous: String) -> String:
	if doc.exits.has(previous) or WorldBuildingRooms.entries(doc).has(previous): return previous
	var site: Dictionary=doc.get("sites",{}).get(previous,{})
	if (previous.begins_with("tp_") or (previous.begins_with("d") and previous.substr(1).is_valid_int())) and WorldRoomValidation.vector(site.get("at")): return previous
	# Older receiver-only rooms could save their default landing with no entry.
	var prior: String={"P04":"d003","P05":"d004","P06":"d005","P16":"d009","P17":"d010","P19":"d330"}.get(doc.room_id,"")
	if previous.is_empty() and doc.exits.has(prior): return prior
	return ""

static func actors_on_terrain(previous: Dictionary, doc: Dictionary) -> Dictionary:
	var result:={}
	for id: String in previous:
		var placed: Dictionary=doc.entities.get(id,{})
		if not str(placed.get("definition_id","")).begins_with("enemy."): continue
		if placed.definition_id in WorldRoomEncounter.NONCOMBATANTS: continue
		var snapshot: Dictionary=previous[id].duplicate(true)
		snapshot.erase("corpse")
		for key: String in ["position","home","attack_origin","attack_goal"]:
			snapshot[key]=placed.properties.point.duplicate()
		result[id]=snapshot
	return result

static func retained_mechanisms(previous: Dictionary, doc: Dictionary) -> Dictionary:
	var result:={}
	for id: String in previous:
		var entity: Dictionary=doc.entities.get(id,{})
		var definition: Dictionary=WorldElementCatalog.catalog().definitions.get(entity.get("definition_id",""),{})
		if definition.get("component","")!=previous[id].get("type"): continue
		if entity.properties.get("state_scope",definition.get("defaults",{}).get("state_scope",""))!="permanent": continue
		if WorldElementCatalog.state_error(previous[id]).is_empty(): result[id]=previous[id].duplicate(true)
	return result

static func coin_origin(source: String, doc: Dictionary, fallback: Array) -> Array:
	for id: String in doc.entities:
		var entity: Dictionary=doc.entities[id]
		if str(entity.definition_id).begins_with("enemy.") and source.begins_with("enemy:%s/%s:cycle:"%[doc.room_id,id]):
			return entity.properties.point
		if entity.definition_id=="interaction.coin_chest":
			var chest:=WorldCoinChest.host_identity(entity.properties,id)
			if source=="chest:%s/%s"%[doc.room_id,chest]: return entity.properties.position
	return fallback
