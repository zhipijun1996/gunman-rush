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

func verify_standing_edges(session: OrdinaryRoomSession, doc: Dictionary) -> void:
	var bounds := FixedWorldProvider.rect(doc.bounds)
	var edges := preload("res://game/world/levels/room_surface_geometry.gd").tilted_standing_edges(session.room, bounds, session.player.floor_max_angle)
	check(edges.is_empty(), "%s has a tilted standing surface: %s" % [doc.room_id, str(edges)])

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
		var registered := 0
		var expected_arrivals := 0
		for room: Dictionary in catalog.table("rooms").rows:
			var id: String = room.id
			if not catalog.binding("rooms",id).ok: continue
			registered += 1
			var binding := catalog.room_document(id)
			check(binding.ok, id+" needs a registered arrival")
			if not binding.ok: continue
			var doc := WorldRoomDocument.read(binding.path)
			check(doc.get("room_id","") == id,id+" identity mismatch")
			if doc.get("room_id","") == id:
				expected_arrivals += doc.exits.size() if doc.get("reception",false) else catalog.connections(id).rows.size()
				await verify(doc)
		check(loaded == registered and loaded > 0 and endpoints == expected_arrivals and endpoints > 0,
			"every bound room and arrival must be probed")
	print("AUTHORED WORLD failures=",failures," rooms=",loaded," arrival_points=",endpoints)
	quit(1 if failures else 0)
