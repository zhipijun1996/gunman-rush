extends SceneTree
## Load the documents the shipping host can reach and probe their real collision.
## Map-only rooms are counted separately; they cannot pass by having a map outline.
var failures := 0
var loaded := 0
var endpoints := 0
var catalog := WorldContentCatalog.new()

func _initialize() -> void: run.call_deferred()

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL authored world ",detail)

# Accepted pre-rule contours. Rebuilding one of these rooms retires its slopes.
const PRIOR_WALKABLE_SLOPES := {
	"P01": "45942631cbf87f8af4fbec860c1a28b0600c3050efae831460613b102eb7797d",
	"P02": "944b15a34eb7d9f0acf988deeb19cb731aca02d3f84a7fd198e5260e1e492ad9",
	"P03": "028a8d521cd2af9dc8aa1e5a64080f395b5cd1da4361286460fa263927f5b73f",
	"P04": "05fd56d828cbf24dbcf9df3ea4df5a8c73be6bbb202691697205189f548c13a5",
	"P16": "ffeb2df641b5a77ffb4d77a8045123f3ce47f048017c0147273c235366ffce34",
	"P20": "0c84bc9e1a86e90548a003da7318019c64a3066584ee25912a77b8ba5879a6ed",
}

func verify_standing_edges(session: OrdinaryRoomSession, doc: Dictionary) -> void:
	var room := session.room
	if room.terrain_polygons.is_empty(): return
	var solids := WorldRoomSpace.exterior_fill(room.contract.world_geometry,room.doors)
	for i in room.platforms.size():
		if i not in room.one_way_indices: solids.append(room.platforms[i])
	var edges: PackedVector4Array = TerrainGeometry.plan(solids,room.terrain_polygons).edges
	var bounds := FixedWorldProvider.rect(doc.bounds)
	var outline := UnderworldPolygonTerrain.rectangle_points(bounds)
	var slopes := PackedStringArray()
	for edge in edges:
		var start := Vector2(edge.x,edge.y)
		var end := Vector2(edge.z,edge.w)
		var tangent := end-start
		if is_zero_approx(tangent.y): continue
		if not bounds.has_point(start) and not bounds.has_point(end):
			if Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([start,end]),outline).is_empty(): continue
		# Union contours are clockwise in screen coordinates. Use the real motor's floor angle.
		if tangent.normalized().orthogonal().dot(Vector2.UP) >= cos(session.player.floor_max_angle)-0.00001:
			slopes.append("%.3f,%.3f -> %.3f,%.3f" % [edge.x,edge.y,edge.z,edge.w])
	if slopes.is_empty(): return
	slopes.sort()
	var fingerprint := "\n".join(slopes).sha256_text()
	check(PRIOR_WALKABLE_SLOPES.get(doc.room_id,"")==fingerprint,
		"%s has a tilted standing surface: %s" % [doc.room_id,", ".join(slopes)])

func verify(doc: Dictionary) -> void:
	var session := OrdinaryRoomSession.new()
	root.add_child(session)
	var err := session.open(doc,null,null,catalog)
	check(err.is_empty(),str(doc.room_id)+" "+err)
	if err.is_empty():
		loaded += 1
		if not doc.get("reception",false): verify_standing_edges(session,doc)
		await physics_frame
		await physics_frame
		check(root.get_camera_2d() == session.camera and session.camera.target == session.player and session.camera.room == session.room,doc.room_id+" active world camera")
		var collision := session.player.get_node("CollisionShape2D") as CollisionShape2D
		var space := session.room.get_world_2d().direct_space_state
		for row: Dictionary in catalog.connections(doc.room_id).rows:
			if doc.get("reception",false) and not doc.exits.has(row.id): continue
			var location: Vector2
			if row.connection_type == "physical":
				location = FixedWorldProvider.point(doc.exits[row.id].spawn)
			elif row.connection_type == "interior":
				if not doc.get("sites",{}).has(row.id):
					check(false,doc.room_id+"/"+row.id+" missing interior door")
					continue
				location = FixedWorldProvider.point(doc.sites[row.id].at)
			else: continue
			endpoints += 1
			check(WorldPassage.supported(space,location,collision,session.player.collision_mask),
				doc.room_id+"/"+row.id+" unsupported or obstructed arrival at "+str(location))
	if session.audio_service != null: await session.audio_service.shutdown()
	session.free()
	await physics_frame

func run() -> void:
	check(catalog.load_locked().ok and catalog.load_bindings("res://config/imported_world/bindings.json").ok,"load current world")
	if not failures:
		for room: Dictionary in catalog.table("rooms").rows:
			var id: String = room.id
			if not catalog.binding("rooms",id).ok: continue
			var binding := catalog.room_document(id)
			check(binding.ok, id+" needs a registered arrival")
			if not binding.ok: continue
			var doc := WorldRoomDocument.read(binding.path)
			check(doc.get("room_id","") == id,id+" identity mismatch")
			if doc.get("room_id","") == id: await verify(doc)
		check(loaded==13 and endpoints==24, "nine rooms, four receiving aprons and both ends of twelve doors")
	print("AUTHORED WORLD failures=",failures," rooms=",loaded," arrival_points=",endpoints)
	quit(1 if failures else 0)
