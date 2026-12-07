extends SceneTree
## Verify the registered plains tiles on the playable road and on the climbable
## ravine wall. --render-soil also compares real framebuffer pixels before and
## after hiding only TerrainComposer; foreground/HUD/props stay in place.
const MATERIAL := "windchime_plains"
const REGIONAL_SEAMS := {"P09":"d220","P12":"d246","P14":"d221"}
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
		var paint_present := false
		for group: Dictionary in composer.groups:
			if group.material_id == "ravine_alluvium": paint_present = true
		check(paint_present == (id == "P03"),id+" only the authored ravine receives the alluvial material")
		if id == "P03":
			check(composer.material_at(Vector2(160,2500),MATERIAL) == "ravine_alluvium"
				and composer.material_at(Vector2(80,400),MATERIAL) == MATERIAL,
				"the valley bed exposes alluvium while the upper road keeps its original turf")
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

func check_sediment_variant() -> void:
	var original := NativeTerrainAtlas.appearance(MATERIAL)
	var variant := NativeTerrainAtlas.appearance("ravine_alluvium")
	var original_source := (original.tileset as TileSet).get_source(0) as TileSetAtlasSource
	var variant_source := (variant.tileset as TileSet).get_source(0) as TileSetAtlasSource
	var normal_texture := load("res://terrain47/textures/windchime_plains.png") as Texture2D
	check(original_source.texture == normal_texture and original_source.texture != variant_source.texture,
		"choosing the alluvial material leaves the other plains rooms' atlas untouched")
	check(original.atlas_cells == variant.atlas_cells and original.surface_y == variant.surface_y,
		"alluvial faces and corners retain the regional mask positions and grass height")
	var normal := normal_texture.get_image()
	var sediment := variant_source.texture.get_image()
	var crown_matches := true
	for mask: int in original.atlas_cells:
		if mask & 1: continue
		var crown := Rect2i(Vector2i(original.atlas_cells[mask])*32,Vector2i(32,int(original.surface_y)))
		if normal.get_region(crown).get_data() != sediment.get_region(crown).get_data(): crown_matches = false
	var core := Rect2i(Vector2i(original.atlas_cells[255])*32,Vector2i(32,32))
	check(crown_matches and normal.get_region(core).get_data() != sediment.get_region(core).get_data(),
		"the exposed face changes the solid grain and retains every native grass crown's pixels")

func check_new_plains_ground() -> void:
	for id: String in ["P09","P10","P11","P12","P13","P14","P15","P18","P21","P22"]:
		var binding := catalog.room_document(id)
		if not binding.ok:
			check(false, id + " must have a room document")
			continue
		var doc := WorldRoomDocument.read(binding.path)
		var props: Dictionary = doc.root.properties
		check(props.get("region_id") == MATERIAL and props.get("terrain_material") == MATERIAL, id + " uses the regional ground")
		for area: Dictionary in props.get("terrain_paint", {}).get("regions", []):
			if area.get("material_id") == MATERIAL: continue
			if id == "P12" and area.id == "west_exposed_rock" and area.material_id == "plains_exposed_subsoil":
				var cliff := FixedWorldProvider.rect(area.bounds)
				check(cliff.has_point(Vector2(410, 1700)) and cliff.has_point(Vector2(560, 1896)) and not cliff.has_point(Vector2(1340, 1741)),
					"P12 applies the exposed soil variant to the west cliff and both docks")
				continue
			var edge: String = REGIONAL_SEAMS.get(id,"")
			var passage := catalog.physical_passage(id,edge)
			var gate: Dictionary = doc.exits.get(edge,{})
			var valid := false
			if passage.ok and not gate.is_empty():
				var destination := catalog.room_document(passage.destination)
				if destination.ok:
					var neighbor := WorldRoomDocument.read(destination.path)
					var apron := FixedWorldProvider.rect(area.bounds)
					var plane := FixedWorldProvider.point(gate.point)
					var foot := FixedWorldProvider.point(gate.spawn).y+18.0
					var reaches_plane := apron.position.x <= plane.x and apron.end.x >= plane.x
					var reaches_foot := apron.position.y <= foot and apron.end.y > foot
					valid = reaches_plane and reaches_foot and area.material_id == neighbor.root.properties.terrain_material
			check(valid, id + " uses neighbor ground only at the regional threshold " + str(area.id))
		for entity: Dictionary in doc.entities.values():
			if entity.definition_id == "terrain.polygon":
				check(entity.properties.get("material", "ground") == "ground", id + " overrides a terrain face on " + str(entity.id))

func run() -> void:
	check(catalog.load_locked().ok and catalog.load_bindings("res://config/imported_world/bindings.json").ok,"load shipping catalog")
	if not failures:
		check_new_plains_ground()
		check_sediment_variant()
		await inspect("P02","d002")
		await inspect("P03","d017")
	print("PLAINS TERRAIN IDENTITY failures=",failures)
	quit(1 if failures else 0)
