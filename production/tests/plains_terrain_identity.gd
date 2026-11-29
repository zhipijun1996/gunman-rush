extends SceneTree
## Verify the registered plains tiles on the playable road and on the climbable
## ravine wall. --render-soil also compares real framebuffer pixels before and
## after hiding only TerrainComposer; foreground/HUD/props stay in place.
const MATERIAL := "windchime_plains"
var catalog := WorldContentCatalog.new()
var failures := 0
var render_soil := false

func _initialize() -> void:
	render_soil = "--render-soil" in OS.get_cmdline_user_args()
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL terrain identity ", message)

func visible_ink(dressing: WorldRoomDressing, sample: Vector2) -> String:
	# Dressing is sorted after the terrain at equal Z. Only inspect scenery
	# sprites, not other entities with their own valid appearance (e.g. G34).
	for child: Node in dressing.get_children():
		var sprite := child as Sprite2D
		if sprite != null and sprite.z_index >= 0 and sprite.is_visible_in_tree():
			if sprite.is_pixel_opaque(sprite.to_local(sample)):
				return sprite.texture.resource_path
	return ""

func pixels(session: OrdinaryRoomSession, composer: TerrainComposer, sample: Vector2) -> void:
	var camera := Camera2D.new()
	camera.position = sample
	session.add_child(camera)
	camera.make_current()
	camera.force_update_scroll()
	await RenderingServer.frame_post_draw
	var before := root.get_texture().get_image()
	composer.hide()
	await RenderingServer.frame_post_draw
	var without := root.get_texture().get_image()
	composer.show()
	var normalized := (root.canvas_transform * sample - root.get_visible_rect().position) / root.get_visible_rect().size
	var at := Vector2i(normalized * Vector2(before.get_size()))
	if not Rect2i(Vector2i.ZERO,before.get_size()).grow(-5).has_point(at):
		check(false, session.room.room_id+" sample is outside the real framebuffer")
		return
	var patch := Rect2i(at-Vector2i(5,5),Vector2i(11,11))
	var printed := before.get_region(patch)
	var covered := without.get_region(patch)
	check(printed.get_data() != covered.get_data(), session.room.room_id+" rendered soil stays visible underneath the walkable surface")
	if OS.has_environment("GUNMAN_TERRAIN_EVIDENCE"):
		before.save_png(OS.get_environment("GUNMAN_TERRAIN_EVIDENCE")+"/"+session.room.room_id+"-soil.png")
	camera.free()

func inspect(id: String, edge: String) -> void:
	var doc := WorldRoomDocument.read(catalog.room_document(id).path)
	var session := OrdinaryRoomSession.new()
	root.add_child(session)
	var err := session.open(doc,null,null,catalog)
	check(err.is_empty(),id+" opens: "+err)
	if err.is_empty():
		await physics_frame
		await physics_frame
		var composer: TerrainComposer = session.room.get_node("TerrainComposer")
		var registered := load(str(TerrainMaterialRegistry.definition(MATERIAL).authoring_tileset)) as TileSet
		var texture := (registered.get_source(0) as TileSetAtlasSource).texture
		var found_edges := false
		for child: Node in composer.get_children():
			var terrain := child as UnderworldTerrain
			if terrain == null or terrain.get_meta("material_id","") != MATERIAL: continue
			check(terrain.core_layer.tile_set == registered,id+" TileMapLayer must use "+registered.resource_path)
			for face: Node in terrain.get_children():
				if not (face is Polygon2D or face is ColorRect): continue
				var shader := (face as CanvasItem).material as ShaderMaterial
				if shader == null: continue
				found_edges = true
				if shader.get_shader_parameter("source_pixels") != texture:
					check(false,id+" exact solid faces must sample the atlas used by their TileSet")
					break
		check(found_edges,id+" must render its non-grid cliff silhouette")
		# Both supports have a room-scale silhouette beneath this registered entrance.
		var door: Dictionary = doc.exits[edge]
		var sample := FixedWorldProvider.point(door.spawn) - FixedWorldProvider.point(door.direction)*32 + Vector2.DOWN*78
		var query := PhysicsPointQueryParameters2D.new()
		query.position = sample
		query.collision_mask = 1
		check(not session.room.get_world_2d().direct_space_state.intersect_point(query,1).is_empty(),id+" sample belongs to a solid collision body")
		var foreground := visible_ink(session.room_dressing,sample)
		check(foreground.is_empty(),id+" scenery obscures the registered soil at "+str(sample)+" "+foreground)
		if render_soil: await pixels(session,composer,sample)
	if session.audio_service != null: await session.audio_service.shutdown()
	session.free()

func run() -> void:
	check(catalog.load_locked().ok and catalog.load_bindings("res://config/imported_world/bindings.json").ok,"load shipping catalog")
	if not failures:
		await inspect("P02","d002")
		await inspect("P03","d017")
	print("PLAINS TERRAIN IDENTITY failures=",failures)
	quit(1 if failures else 0)
