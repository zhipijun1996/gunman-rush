class_name WorldBuildingRooms
extends RefCounted
## A building is a local scene of its parent town. World topology, rights and
## receipts retain the parent ID; the entry key records which doorway to resume.

static func validate(doc: Dictionary) -> String:
	var buildings: Variant = doc.get("buildings", {})
	if not buildings is Dictionary: return "building_table_invalid"
	if buildings.is_empty(): return ""
	if not WorldRoomValidation.rectangle(doc.get("bounds")): return "building_street_bounds_invalid"
	var street := FixedWorldProvider.rect(doc.bounds)
	for id: Variant in buildings:
		var b: Variant = buildings[id]
		if not id is String or not id.is_valid_identifier() or not b is Dictionary or not b.get("name") is String or b.name.strip_edges().is_empty(): return "building_identity_invalid"
		if not WorldRoomValidation.vector(b.get("at")) or not street.has_point(FixedWorldProvider.point(b.at)): return "building_street_door_invalid"
		if b.has("street_reach") and (not WorldRoomValidation.number(b.street_reach) or b.street_reach <= 0 or b.street_reach > 44): return "building_reach_invalid"
		var room: Variant = b.get("room")
		if not room is Dictionary or room.get("room_id") != doc.room_id or room.get("schema") != 3 or room.has("buildings"): return "building_room_invalid"
		if not WorldRoomValidation.rectangle(room.get("bounds")) or room.get("exits") != {}: return "building_geometry_invalid"
		if not room.get("root") is Dictionary or not room.root.get("properties") is Dictionary: return "building_entry_invalid"
		var bounds := FixedWorldProvider.rect(room.bounds)
		var spawn: Variant = room.root.properties.get("start_point")
		if not WorldRoomValidation.vector(spawn) or not bounds.has_point(FixedWorldProvider.point(spawn)): return "building_entry_invalid"
		if b.has("rest") and (not WorldRoomValidation.vector(b.rest) or not bounds.has_point(FixedWorldProvider.point(b.rest))): return "building_rest_invalid"
	return ""

static func entry(id: String, side: String) -> String:
	return "building/" + id + "/" + side

static func id_for(doc: Dictionary, key: String) -> String:
	for id: String in doc.get("buildings", {}):
		if key == entry(id, "inside") or key == entry(id, "rest"): return id
	return ""

static func entries(doc: Dictionary) -> Dictionary:
	var result := {}
	for id: String in doc.get("buildings", {}):
		var b: Dictionary = doc.buildings[id]
		result[entry(id, "street")] = {"spawn": b.at}
		result[entry(id, "inside")] = {"spawn": b.room.root.properties.start_point}
		if b.has("rest"): result[entry(id, "rest")] = {"spawn": b.rest}
	return result

static func view(doc: Dictionary, id: String) -> Dictionary:
	if id.is_empty(): return doc
	var local: Dictionary = doc.buildings[id].room.duplicate(true)
	local.room_id = doc.room_id
	return local
