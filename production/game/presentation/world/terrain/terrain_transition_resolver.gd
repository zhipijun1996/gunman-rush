class_name TerrainTransitionResolver
extends RefCounted
## Only shared opposite edges are seams. Unsupported pairs/directions use a
## deterministic hard material boundary, with no new air-facing border.
static func resolve(groups: Array[Dictionary]) -> Array[Dictionary]:
	var edges: Array = []
	var shapes: Array = []
	for group: Dictionary in groups:
		var plan := TerrainGeometry.plan(group.solids, group.polygons)
		edges.append(plan.edges)
		shapes.append(plan.shapes)
	var result: Array[Dictionary] = []
	for i: int in groups.size():
		for j: int in range(i+1, groups.size()):
			if groups[i].bare or groups[j].bare: continue
			var first := str(groups[i].material_id)
			var second := str(groups[j].material_id)
			if first == second: continue
			var pair: Array[String] = [first, second]; pair.sort()
			var registered: Dictionary = TerrainMaterialRegistry.catalog().transitions.get("|".join(pair), {})
			if registered.is_empty(): continue
			var first_is_atlas_left := first == str(registered.left_material)
			for a: Vector4 in edges[i]:
				if is_equal_approx(a.y,a.w) and registered.has("horizontal_texture"):
					for b: Vector4 in edges[j]:
						if not is_equal_approx(b.y,b.w) or not is_equal_approx(a.y,b.y) or (a.z-a.x)*(b.z-b.x)>=0: continue
						var start := maxf(minf(a.x,a.z),minf(b.x,b.z))
						var end := minf(maxf(a.x,a.z),maxf(b.x,b.z))
						if end<=start: continue
						var reference_shapes: Array = shapes[i] if first_is_atlas_left else shapes[j]
						var reference_above := UnderworldPolygonTerrain.inside(reference_shapes,Vector2((start+end)/2,a.y-.1))
						result.append({"axis":"horizontal","x":a.y,"start":start,"end":end,"swap_materials":reference_above,"texture":registered.horizontal_texture,"shapes":shapes[i]+shapes[j]})
				if a.x != a.z: continue
				for b: Vector4 in edges[j]:
					if b.x != b.z or not is_equal_approx(a.x, b.x) or (a.w-a.y)*(b.w-b.y) >= 0: continue
					var start := maxf(minf(a.y,a.w), minf(b.y,b.w))
					var end := minf(maxf(a.y,a.w), maxf(b.y,b.w))
					if end <= start: continue
					result.append({"axis":"vertical","x":a.x, "start":start, "end":end, "swap_materials":first_is_atlas_left == (a.w < a.y), "texture":registered.texture, "shapes":shapes[i]+shapes[j]})
	# Coalesce split inputs and keep a stable order for junction ownership.
	result.sort_custom(func(a: Dictionary,b: Dictionary)->bool:
		if a.axis != b.axis: return a.axis < b.axis
		if a.x != b.x: return a.x < b.x
		return a.start < b.start)
	var merged: Array[Dictionary] = []
	for seam: Dictionary in result:
		if not merged.is_empty():
			var previous: Dictionary = merged[-1]
			if previous.axis==seam.axis and previous.texture==seam.texture and previous.x == seam.x and previous.swap_materials == seam.swap_materials and seam.start <= previous.end+.01:
				previous.end = maxf(previous.end,seam.end); continue
		merged.append(seam)
	return merged
