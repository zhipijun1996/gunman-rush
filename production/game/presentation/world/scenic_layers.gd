extends Node2D
## Visual-only stage. The caller supplies textures and the camera displacement
## relative to the authored frame. Collision and the camera remain caller-owned.
var _planes: Array[Dictionary] = []

func place(item: Dictionary, texture: Texture2D, order: int) -> Sprite2D:
	var frame: Array = item.rect
	var sprite := Sprite2D.new()
	sprite.name = item.id
	sprite.texture = texture
	sprite.centered = false
	sprite.z_index = order
	var size := texture.get_size()
	if item.has("region"):
		var r: Array = item.region
		size = Vector2(r[2], r[3])
		sprite.region_enabled = true
		sprite.region_rect = Rect2(Vector2(r[0], r[1]), size)
		sprite.region_filter_clip_enabled = true
	sprite.scale = Vector2(frame[2], frame[3]) / size
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	track(sprite, Vector2(frame[0], frame[1]), item.depth)
	return sprite

func track(node: Node2D, origin: Vector2, depth: float) -> void:
	add_child(node)
	node.position = origin
	_planes.append({"node":node, "origin":origin, "depth":depth})

func set_displacement(offset: Vector2) -> void:
	for plane in _planes:
		plane.node.position = plane.origin - offset * plane.depth
