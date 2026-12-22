extends FixedWorldRoom
## Local pixels. The play document already includes its jambs, base and roof.
## No generated world boundary or default room decoration on top of those.

func _ready() -> void:
	pass

func _draw() -> void:
	# The source's ledges are painted by the selected view.
	pass

func build_surface(data: Dictionary) -> void:
	for group in ["solids", "ledges"]:
		for raw: Array in data[group]:
			var rect := FixedWorldProvider.rect(raw)
			var body := StaticBody2D.new()
			body.position = rect.get_center()
			body.collision_layer = 1
			body.collision_mask = 0
			body.set_meta(&"world_ground", rect)
			var shape := RectangleShape2D.new()
			shape.size = rect.size
			var collider := CollisionShape2D.new()
			collider.name = "CollisionShape2D"
			collider.shape = shape
			if group == "ledges":
				one_way_indices.append(platforms.size())
				collider.one_way_collision = true
				body.add_to_group("one_way_platform")
			platforms.append(rect)
			body.add_child(collider)
			add_child(body)
	for points in contours(data):
		var wall := StaticBody2D.new()
		wall.collision_layer = 1
		wall.collision_mask = 0
		var polygon := CollisionPolygon2D.new()
		polygon.polygon = points
		wall.add_child(polygon)
		add_child(wall)

# A top passage can separate the shell into disconnected pieces.
static func contours(data: Dictionary) -> Array[PackedVector2Array]:
	var shapes: Array[PackedVector2Array] = []
	for outline: Array in data.get("walls", [data.get("vault",[])]):
		if outline.is_empty(): continue
		var points := PackedVector2Array()
		for point: Array in outline:
			points.append(FixedWorldProvider.point(point))
		shapes.append(points)
	return shapes

# Sides: id, seam x, outward sign, registered top & bottom, physical sill.
# Wells: id, center x, seam y, half-width, optional outward sign (default down).
static func crossing(data: Dictionary, before: Vector2, after: Vector2, radius: Vector2) -> String:
	for p: Array in data.sides:
		if (before.x-p[1])*p[2] >= 0 or (after.x-p[1])*p[2] < 0:
			continue
		var y := remap(p[1], before.x, after.x, before.y, after.y)
		if y >= p[3]+radius.y-0.001 and y <= minf(p[4],p[5])-radius.y+0.001:
			return p[0]
	for p: Array in data.wells:
		var outward := int(p[4]) if p.size() > 4 else 1
		if (before.y-p[2])*outward < 0 and (after.y-p[2])*outward >= 0:
			var x := remap(p[2], before.y, after.y, before.x, after.x)
			if absf(x-p[1]) <= p[3]-radius.x:
				return p[0]
	return ""
