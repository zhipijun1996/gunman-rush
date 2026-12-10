extends RefCounted
## Inspect the same exposed collision contour for candidate and bound rooms.
static func tilted_standing_edges(session: OrdinaryRoomSession, bounds: Rect2) -> PackedVector4Array:
	var room := session.room
	var slopes := PackedVector4Array()
	if room.terrain_polygons.is_empty():
		return slopes
	var solids := WorldRoomSpace.exterior_fill(room.contract.world_geometry, room.doors)
	for index in room.platforms.size():
		if index not in room.one_way_indices:
			solids.append(room.platforms[index])
	var edges: PackedVector4Array = TerrainGeometry.plan(solids, room.terrain_polygons).edges
	var outline := UnderworldPolygonTerrain.rectangle_points(bounds)
	for edge in edges:
		var start := Vector2(edge.x, edge.y)
		var end := Vector2(edge.z, edge.w)
		var tangent := end - start
		if is_zero_approx(tangent.y):
			continue
		if not bounds.has_point(start) and not bounds.has_point(end):
			if Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([start, end]), outline).is_empty():
				continue
		# Union contours are clockwise in screen coordinates.
		if tangent.normalized().orthogonal().dot(Vector2.UP) >= cos(session.player.floor_max_angle) - 0.00001:
			slopes.append(edge)
	return slopes

## Authored polygon rock only; leave rectangular platforms, hazards and routes
## separate. Clip before taking the union to account for rock outside the room.
static func solid_areas(room: FixedWorldRoom, bounds: Rect2) -> Dictionary:
	var shapes: Array[PackedVector2Array] = []
	var outline := UnderworldPolygonTerrain.rectangle_points(bounds)
	for row: Dictionary in room.terrain_polygons:
		var points := PackedVector2Array()
		for pair: Array in row.points:
			points.append(Vector2(pair[0], pair[1]))
		for piece in Geometry2D.intersect_polygons(points, outline):
			shapes.append(UnderworldPolygonTerrain.clockwise(piece))
	var rock := union_area(shapes)
	var solids := WorldRoomSpace.exterior_fill(room.contract.world_geometry, room.doors)
	for index in room.platforms.size():
		if index not in room.one_way_indices:
			solids.append(room.platforms[index])
	for rect in solids:
		var clipped := rect.intersection(bounds)
		if clipped.has_area():
			shapes.append(UnderworldPolygonTerrain.rectangle_points(clipped))
	return {"polygon_rock_fraction": rock / bounds.get_area(),
		"fixed_solid_fraction": union_area(shapes) / bounds.get_area()}

static func union_area(shapes: Array[PackedVector2Array]) -> float:
	var twice_area := 0.0
	for edge in UnderworldPolygonTerrain.boundary(shapes):
		twice_area += edge.x * edge.w - edge.z * edge.y
	return absf(twice_area) * 0.5
