extends SceneTree
## Machine-readable view of the registered catalog and the ordinary room decoder.
const BINDINGS := "res://config/imported_world/bindings.json"

func _initialize() -> void:
	run.call_deferred()

func inspect_surfaces(path: String, include_shapes: bool) -> void:
	var catalog := WorldContentCatalog.new()
	if not catalog.load_locked().ok or not catalog.load_bindings(BINDINGS).ok:
		printerr("Cannot load locked world")
		quit(1)
		return
	var doc := WorldRoomDocument.read(path)
	var session := OrdinaryRoomSession.new()
	root.add_child(session)
	var error := session.open(doc, null, null, catalog)
	if not error.is_empty():
		printerr(path, ": ", error)
		session.free()
		quit(1)
		return
	var bounds := FixedWorldProvider.rect(doc.bounds)
	var inspection := preload("res://game/world/levels/room_surface_geometry.gd")
	var slopes := []
	for edge in inspection.tilted_standing_edges(session.room, bounds, session.player.floor_max_angle):
		slopes.append([edge.x, edge.y, edge.z, edge.w])
	var report := inspection.solid_areas(session.room, bounds)
	report.merge({"room": doc.room_id, "slopes": slopes})
	if include_shapes:
		report["bounds"] = doc.bounds
		report["polygons"] = session.room.terrain_polygons.map(func(row: Dictionary): return row.points)
		report["solids"] = []
		report["one_way"] = []
		var exterior := WorldRoomSpace.exterior_fill(session.room.contract.world_geometry, session.room.doors)
		for rect in exterior:
			var part := rect.intersection(bounds)
			if part.has_area():
				report.solids.append([part.position.x, part.position.y, part.size.x, part.size.y])
		for index in session.room.platforms.size():
			var rect := session.room.platforms[index]
			var key := "one_way" if index in session.room.one_way_indices else "solids"
			report[key].append([rect.position.x, rect.position.y, rect.size.x, rect.size.y])
	print("ROOM_PRODUCTION_SNAPSHOT ", JSON.stringify(report))
	if session.audio_service != null:
		await session.audio_service.shutdown()
	session.free()
	quit()

func run() -> void:
	var catalog := WorldElementCatalog.catalog()
	var args := Array(OS.get_cmdline_user_args())
	if args.size() == 2 and args[0] in ["--surfaces", "--section"]:
		await inspect_surfaces(args[1], args[0] == "--section")
		return
	var bindings: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BINDINGS))
	var rooms := {}
	if not args.is_empty() and args != ["--catalog"]:
		var wanted: Array = bindings.rooms.keys() if args == ["--bound"] else args
		for id: String in wanted:
			if not bindings.rooms.has(id):
				printerr("Unknown bound room: ", id)
				quit(1)
				return
			var view := WorldRoomDocument.view(JSON.parse_string(FileAccess.get_file_as_string(bindings.rooms[id].document_path)))
			if view.has("error"):
				printerr(id, ": ", view.error)
				quit(1)
				return
			rooms[id] = view
	var roster := {}
	for id: StringName in EnemyBehaviorRegistry.behavior_ids():
		roster[str(id)] = {
			"resource": EnemyBehaviorRegistry.definition_path(id),
			"scene": EnemyBehaviorRegistry.scene_path(id),
			"behavior_script": EnemyBehaviorRegistry.behavior_script_path(id),
			"family": str(EnemyBehaviorRegistry.validation_family(id))
		}
	var regions := {}
	for id: String in catalog.definitions:
		regions[id] = []
		for region: String in catalog.mechanism_regions:
			if WorldElementCatalog.permitted(catalog.definitions[id], region):
				regions[id].append(region)
		regions[id].sort()
	var boss_scenes := WorldNativeBoss.SCENES
	print("ROOM_PRODUCTION_SNAPSHOT ", JSON.stringify({"rooms": rooms, "enemy_registry": roster,
		"native_boss_scenes": boss_scenes, "regions": regions}))
	quit()
