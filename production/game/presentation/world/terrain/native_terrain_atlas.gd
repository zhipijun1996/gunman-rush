class_name NativeTerrainAtlas
extends RefCounted
## Atlas coordinates come from each TileData's authored blob_mask, including
## the full 47-cell lookup used by grid-aligned interiors and junctions.
const EDGE_SHADER := preload("res://shaders/native_atlas_boundary.gdshader")
# Interior, top/right/bottom/left, four outside corners, four inside corners.
const EDGE_MASKS := [255,124,241,199,31,28,112,7,193,127,253,223,247]
static var _appearances := {}

static func appearance(id: String) -> Dictionary:
	if not _appearances.has(id):
		var definition := TerrainMaterialRegistry.definition(id)
		var tiles := load(str(definition.authoring_tileset)) as TileSet
		var source := tiles.get_source(0) as TileSetAtlasSource
		var cells := {}
		var roofs := Image.create_empty(source.texture.get_width()/32,source.texture.get_height()/32,false,Image.FORMAT_R8)
		for i: int in source.get_tiles_count():
			var coord := source.get_tile_id(i)
			var mask := int(source.get_tile_data(coord,0).get_custom_data("blob_mask"))
			cells[mask] = coord
			if not (mask & 1): roofs.set_pixelv(coord,Color.WHITE)
		var samples := PackedVector2Array()
		for mask: int in EDGE_MASKS: samples.append(Vector2(cells[mask]))
		var first := source.get_runtime_tile_texture_region(Vector2i.ZERO,0).position
		var next := source.get_runtime_tile_texture_region(Vector2i(1,1),0).position
		var material := ShaderMaterial.new()
		material.shader = preload("res://shaders/native_atlas_tile.gdshader")
		material.set_shader_parameter("roof_mask",ImageTexture.create_from_image(roofs))
		material.set_shader_parameter("atlas",source.texture)
		material.set_shader_parameter("padding_origin",Vector2(first))
		material.set_shader_parameter("atlas_pitch",Vector2(next-first))
		var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://terrain47/manifest.json"))
		var atlas_region: String = definition.get("native_atlas_from", id)
		var surface_y := float(manifest.regions[atlas_region].surfaceY)
		material.set_shader_parameter("surface_trim",surface_y)
		_appearances[id] = {"core_material":material, "id":id, "texture":source.texture, "tileset":tiles,
			"atlas_cells":cells, "atlas_edges":samples, "surface_y":surface_y}
	return (_appearances[id] as Dictionary).duplicate()

static func corners(geometry: Dictionary) -> PackedVector4Array:
	var axes := {}
	for face: Vector4 in geometry.edges:
		var vertical := is_equal_approx(face.x,face.z)
		if not vertical and not is_equal_approx(face.y,face.w): continue
		for end: Vector2 in [Vector2(face.x,face.y),Vector2(face.z,face.w)]:
			axes[end] = int(axes.get(end,0)) | (1 if vertical else 2)
	var result := PackedVector4Array()
	for end: Vector2 in axes:
		if axes[end] != 3: continue
		var filled: Array[bool] = []
		for quadrant: Vector2 in [Vector2(1,1),Vector2(-1,1),Vector2(1,-1),Vector2(-1,-1)]:
			filled.append(UnderworldPolygonTerrain.inside(geometry.shapes,end+quadrant*.125))
		match filled.count(true):
			1: result.append(Vector4(end.x,end.y,filled.find(true),0))
			3: result.append(Vector4(end.x,end.y,7-filled.find(false),0))
	return result

static func add_crowns(terrain: UnderworldTerrain, local: PackedVector4Array, outer: PackedVector4Array, single_group: bool, appearance: Dictionary) -> void:
	var turf := appearance.duplicate()
	turf["crown_only"] = true
	var spec := UnderworldTerrain.specification()
	for face: Vector4 in local:
		var a := Vector2(face.x,face.y)
		var b := Vector2(face.z,face.w)
		var direction := (b-a).normalized()
		if direction.x < absf(direction.y) or direction.x <= 0: continue
		var lift := Vector2(direction.y,-direction.x)*float(appearance.surface_y)
		if single_group:
			_crown(terrain,a,b,lift,outer,spec,turf)
			continue
		# Mixed paint owns only the portion of the exterior that coincides with
		# this partition. A join between two painted surfaces stays underground.
		for edge: Vector4 in outer:
			var from := Vector2(edge.x,edge.y)
			var to := Vector2(edge.z,edge.w)
			if absf(direction.cross(from-a)) > .01 or absf(direction.cross(to-a)) > .01: continue
			var start := maxf(0.0,(from-a).dot(direction))
			var finish := minf((b-a).length(),(to-a).dot(direction))
			if finish > start:
				_crown(terrain,a+direction*start,a+direction*finish,lift,outer,spec,turf)

static func _crown(terrain: UnderworldTerrain, a: Vector2, b: Vector2, lift: Vector2, outer: PackedVector4Array, spec: Dictionary, appearance: Dictionary) -> void:
	var points := PackedVector2Array([a+lift,b+lift,b,a])
	UnderworldPolygonTerrain._piece(terrain,points,outer,spec,appearance.texture,EDGE_SHADER,0,appearance)
