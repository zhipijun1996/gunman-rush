extends RefCounted
## Each record identifies the released layouts that can share a safe relocation,
## the verified destination layout, and the identities retained on that terrain.
const REVISIONS := {
	"P04":{
		"from":[
			"1336b8355bbac100958d565a7650c1160dd0afb2a02fe48be146fbd443784606",
			"56464bb741306693c394b3829d71edc0d075c52cc6e32048f083af7e74cdfca6"
		],
		"to":"5e5925f1e1511d517ba2334995c45270a42a387645dcba248e36a7d2c8e71106",
		"arrival":"d003",
		"untagged_visits":true,
		"enemies":{"road_grub":"enemy.patrol", "bridge_scout":"enemy.charger"}
	}
}

static func accepts_visit(room_id: String, visit: Dictionary, current: String) -> bool:
	if not REVISIONS.has(room_id): return true
	if visit.has("content_version"): return visit.content_version == current
	var change: Dictionary = REVISIONS[room_id]
	return visit.is_empty() or not change.get("untagged_visits", false) or current in change.from

static func restore(saved: Dictionary, document: Dictionary, current: String, catalog: WorldContentCatalog) -> Dictionary:
	if not saved.get("accepted", false) or saved.get("payload", {}).is_empty(): return saved
	if saved.payload.room != document.room_id: return saved
	for room_id: String in REVISIONS:
		saved = restore_room(saved, document, current, catalog, room_id, REVISIONS[room_id])
		if not saved.accepted: break
	return saved

static func restore_room(saved: Dictionary, document: Dictionary, current: String, catalog: WorldContentCatalog, room_id: String, change: Dictionary) -> Dictionary:
	var old: Dictionary = saved.payload
	if not old.get("visited_states", {}) is Dictionary: return {"accepted":false}
	var visits: Dictionary = old.get("visited_states", {})
	if not visits.get(room_id, {}) is Dictionary: return {"accepted":false}
	var past: Dictionary = visits.get(room_id, {})
	var in_room: bool = old.room == room_id
	var rebuilt := document
	if in_room:
		if old.content_version not in change.from or current != change.to: return saved
		if not old.entry.is_empty() and not rebuilt.exits.has(old.entry): return saved
	else:
		if old.content_version != current or not visits.has(room_id): return saved
		# Original v34 visits did not record a per-room fingerprint.
		if past.get("content_version", "") not in change.from and (past.has("content_version") or not change.untagged_visits): return saved
		var binding := catalog.room_document(room_id)
		if not binding.ok: return saved
		rebuilt = WorldRoomDocument.read(binding.path)
		if WorldRoomDocument.save_identity(rebuilt, catalog.bundle_sha256) != change.to: return saved
	var next := old.duplicate(true)
	var gate_id := str(next.entry) if in_room and not next.entry.is_empty() else str(change.arrival)
	var apron: Array = rebuilt.exits[gate_id].spawn
	if in_room:
		next.entry = gate_id
		next.enemies = defeated_at_new_placements(next.enemies, rebuilt, change.enemies)
		next.mechanisms = {}
		next.content_version = current
		if next.has("services"): EquipmentRuntime.clear_room_effects(next.services.effects)
	if visits.has(room_id):
		if past.has("content_version") and past.content_version not in change.from and past.content_version != change.to: return {"accepted":false}
		if not past.get("enemies", {}) is Dictionary: return {"accepted":false}
		next.visited_states[room_id] = {"content_version":change.to, "enemies":defeated_at_new_placements(past.get("enemies", {}), rebuilt, change.enemies), "mechanisms":{}}
	if next.rest.room == room_id:
		next.rest = {"room":room_id, "entry":gate_id, "point":apron.duplicate()}
	# Loose coins keep their source, quantity and pickup identity. Their recorded
	# ground and return target belonged to the replaced geometry.
	for drop: Dictionary in next.get("services", {}).get("drops", {}).values():
		if drop.room != room_id: continue
		# Enemy loot returns to its authored source if that actor still exists.
		# This also keeps a loose coin out of the player's hands on load.
		var point := apron
		for id: String in change.enemies:
			var placed: Dictionary = rebuilt.entities.get(id, {})
			if placed.get("definition_id")==change.enemies[id] and str(drop.source).begins_with("enemy:%s/%s:cycle:" % [room_id,id]):
				point = placed.properties.point
				break
		drop.position = point.duplicate()
		drop.safe = point.duplicate()
		drop.velocity = [0, 0]
		drop.settled = false
		drop.returning = false
	return {"accepted":true, "revision":saved.revision, "payload":next, "envelope_content":current}

static func defeated_at_new_placements(enemies: Dictionary, document: Dictionary, identities: Dictionary) -> Dictionary:
	var kept := {}
	for id: String in identities:
		var placed: Dictionary = document.entities.get(id, {})
		if not enemies.get(id, {}) is Dictionary: continue
		var previous: Dictionary = enemies.get(id, {})
		if placed.get("definition_id") != identities[id] or previous.get("health", 1) != 0: continue
		var snapshot := previous.duplicate(true)
		snapshot.erase("corpse")
		for field: String in ["position", "home", "attack_goal", "attack_origin"]:
			snapshot[field] = placed.properties.point.duplicate()
		kept[id] = snapshot
	return kept
