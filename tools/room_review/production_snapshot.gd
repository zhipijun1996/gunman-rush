extends SceneTree
## Machine-readable view of the registered catalog and the ordinary room decoder.
const BINDINGS := "res://config/imported_world/bindings.json"

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var catalog := WorldElementCatalog.catalog()
	var args := Array(OS.get_cmdline_user_args())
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
