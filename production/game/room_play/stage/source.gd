extends RefCounted
## The compact source owns geometry and placement. Locked construction supplies
## the registered opening (a well's actual throat can be narrower).
const Terrain = preload("../terrain.gd")
const Parts = preload("../world_parts.gd")
const EDGES := {
	"P01":{"d223":"left","d001":"right"},
	"P02":{"d001":"left","d002":"right","d009":"p16","d330":"p19"},
	"P03":{"d002":"p02","d003":"p04","d017":"p13"},
	"P04":{"d003":"right","d004":"left","d010":"bottom"},
	"P05":{"d004":"right","d222":"left","d005":"top"},
	"P12":{"d016":"bottom","d013":"left","d246":"right"},
	"P19":{"d330":"top","d331":"bottom"}
}

static func entry(doc: Dictionary, key: String) -> String:
	var data: Dictionary = doc.play
	if key.is_empty(): key = data.entrance.keys()[0]
	if EDGES[data.id].has(key): return key
	key = data.get("aliases",{}).get(key,key)
	if data.id == "P01":
		if key == "wake": return ""
		if key == "back": key = "right"
	var edge: Variant = EDGES[data.id].find_key(key)
	return edge if edge != null else "unknown"

static func read(id: String, catalog: WorldContentCatalog) -> Dictionary:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://rooms/play/%s.json"%id))
	if not raw is Dictionary or raw.get("id") != id or not raw.get("entrance") is Dictionary:
		return {"error":"invalid_room_source:"+id}
	var data: Dictionary = raw
	if not WorldRoomValidation.rectangle(data.get("bounds")): return {"error":"invalid_room_bounds"}
	var bounds := FixedWorldProvider.rect(data.bounds)
	for group in ["solids","ledges"]:
		if not data.get(group) is Array: return {"error":"invalid_terrain:"+group}
		for box in data[group]:
			if not WorldRoomValidation.rectangle(box): return {"error":"invalid_terrain:"+group}
	for points in data.get("walls",[data.get("vault",[])]):
		if points.is_empty(): continue
		var error := WorldRoomValidation.polygon_error({"id":"wall","points":points})
		if error: return {"error":error}
	var exits := {}
	var locked := catalog.lookup("rooms",id)
	if not locked.ok: return locked
	var surveyed := {}
	for door: Dictionary in locked.row.authoring.construction.doors:
		if door.kind == "physical": surveyed[door.id] = door.opening_world
	for side in [true,false]:
		for gate: Array in (data.sides if side else data.wells):
			var edge: String = gate[0]
			if not surveyed.has(edge) or exits.has(edge) or not EDGES[id].has(edge):
				return {"error":"invalid_room_edge:"+edge}
			var name: String = EDGES[id][edge]
			var spawn: Array = data.get("landings",{}).get(name,data.entrance[name])
			# The legacy forest-side replay starts outside P01. The actual
			# receiving apron is on the plains side of the locked gate.
			if edge == "d223": spawn = [92,gate[5]-18]
			if not WorldRoomValidation.vector(spawn) or not bounds.has_point(FixedWorldProvider.point(spawn)):
				return {"error":"invalid_landing:"+edge}
			if side:
				exits[edge] = {"point":[gate[1],spawn[1]],"direction":[gate[2],0],"span":[gate[3],gate[4]],"spawn":spawn}
				if data.get("handles",{}).has(edge):
					exits[edge].interaction = {"at":spawn,"label":data.handles[edge]}
			else:
				var span: Array = surveyed[edge]
				exits[edge] = {"point":[gate[1],gate[2]],"direction":[0,gate[4] if gate.size()>4 else 1],
					"span":[span[0][0],span[1][0]],"spawn":spawn}
	var root := {"definition_id":"room.standard","definition_version":1,
		"properties":{"region_id":"windchime_plains","terrain_material":"windchime_plains"}}
	var doc := {"schema":WorldRoomDocument.SCHEMA,"room_id":id,"root":root,"bounds":data.bounds,
		"exits":exits,"sites":{},"entities":{},"actions":[],"play":data}
	if data.has("zone_areas"): doc.zone_areas = data.zone_areas
	var first := entry(doc,"")
	root.properties.start_point = data.entrance.wake if first.is_empty() else exits[first].spawn
	var problem := Parts.prepare(doc,data,catalog)
	if problem: return {"error":problem}
	return doc

static func terrain(doc: Dictionary) -> FixedWorldRoom:
	var room := Terrain.new()
	room.name = doc.room_id
	room.room_id = doc.room_id
	room.region_id = doc.root.properties.region_id
	room.terrain_material = doc.root.properties.terrain_material
	room.start_point = FixedWorldProvider.point(doc.root.properties.start_point)
	room.build_surface(doc.play)
	return room
