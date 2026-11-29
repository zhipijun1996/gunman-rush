extends SceneTree
## The tile chosen at the center must carry the authored neighborhood mask in
## the real TileSet. Offset polygon/platform joins have no internal crown.
var failures := 0

func check(valid: bool, label: String) -> void:
	if not valid:
		failures += 1
		printerr("FAIL native terrain atlas ",label)

func _initialize() -> void:
	var appearance := NativeTerrainAtlas.appearance("windchime_plains")
	var registered := load("res://terrain47/windchime_plains.tres") as TileSet
	var source := registered.get_source(0) as TileSetAtlasSource
	check(appearance.tileset == registered and appearance.texture == source.texture,"registered resources")
	check(appearance.atlas_cells.size() == 47 and appearance.surface_y == 8.0,"complete native library and turf baseline")
	for mask: int in appearance.atlas_cells:
		var solids: Array[Rect2] = [Rect2(0,0,32,32)]
		for index: int in Blob47Rules.OFFSETS.size():
			if mask & (1 << index): solids.append(Rect2(Vector2(Blob47Rules.OFFSETS[index])*32.0,Vector2(32,32)))
		var terrain := UnderworldTerrain.build(solids,{},appearance)
		var at := terrain.core_layer.get_cell_atlas_coords(Vector2i.ZERO)
		check(at == appearance.atlas_cells[mask], "TileMap neighborhood "+str(mask))
		check(not terrain.core_layer.collision_enabled,"physics owned by the room")
		terrain.free()
	var boxes: Array[Rect2] = [Rect2(.25,24.5,32,50)]
	var polygons: Array[Dictionary] = [{"points":[[32.25,43.5],[64.25,43.5],[64.25,74.5],[32.25,74.5]]}]
	var geometry := TerrainGeometry.plan(boxes,polygons)
	var corners := NativeTerrainAtlas.corners(geometry)
	check(Vector4(32.25,43.5,5,0) in corners,"concave corner across rect/polygon input")
	check(Vector4(64.25,74.5,3,0) in corners,"outside polygon corner")
	for line: Vector4 in geometry.edges:
		if is_equal_approx(line.x,32.25) and is_equal_approx(line.z,32.25):
			check(minf(line.y,line.w) < 43.5 and maxf(line.y,line.w) <= 43.5,"buried join excluded")
	check(not TerrainMaterialRegistry.definition("thorn_forest").get("runtime_native_atlas",false),"other regions retain their consumers")
	print("NATIVE TERRAIN ATLAS failures=",failures)
	quit(int(failures > 0))
