extends Node2D
## Scenery follows the encounter and the three carrier surfaces.
const Paint = preload("deck/paint.gd")

var drive: Node
var iron = Paint.new()
var wind = Paint.new()
var platforms := {}
var shutters := {}
var pad: Node2D

func attach(s: OrdinaryRoomSession) -> void:
	z_index = -6
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	drive = s.get_node("Carrier7")
	iron.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var rng := RandomNumberGenerator.new()
	rng.seed = 71021
	for body in s.room.get_children():
		if not body.has_meta(&"world_ground_polygon"): continue
		var outline := UnderworldPolygonTerrain.clockwise(body.get_child(0).polygon)
		var low := -INF
		for p in outline: low = maxf(low, p.y)
		# Keep the vault out of the sky. The two heads of the portcullises
		# terminate at the actual openings instead.
		if low < 500: continue
		iron.rocks.append(outline)
		for i in outline.size():
			var a := outline[i]
			var b := outline[(i+1) % outline.size()]
			if b.x <= a.x or a.y != b.y: continue
			if a.y == 646 or a.y == 700: continue
			for x in range(int(a.x + 5),int(b.x - 4),7):
				if x > 368 and x < 420: continue
				var h := rng.randf_range(5,13) * (1.0 + .29*sin(x*.083))
				if a.y == 514: h *= .52
				wind.tufts.append(Vector3(x+rng.randf_range(-2,2),a.y,h))
	for item in s.room.element_runtime.nodes.values():
		if item is WorldCarrierSurface:
			var deck = _part(self, "skirt", item.platform_size.x)
			deck.z_index = 2
			var gear = _part(deck, "bearing", item.platform_size.x)
			gear.position = Vector2(item.platform_size.x*.5, 34 if item.platform_size.x > 100 else 27)
			var load_mark = _part(deck, "load_mark", item.platform_size.x)
			if item == drive.right:
				load_mark.position.y = item.platform_size.y
				load_mark.scale.y = -1
			platforms[item] = [deck,gear,load_mark]
		elif item is WorldElementGate:
			var box: Rect2 = item.bounds
			iron.heads.append(box)
			wind.heads.append(box)
			var leaf = _part(self,"shutter",box.size.y)
			leaf.position = box.position
			shutters[item] = leaf
	_cache_bank()
	pad = _part(self,"load_mark",52)
	pad.z_index = 4
	pad.position = Vector2(368,622)
	wind.z_index = 4
	wind.job = "blades"
	add_child(wind)
	present(0)

func _part(parent: Node2D, job: String, span: float) -> Node2D:
	var part = Paint.new()
	part.job = job
	part.span = span
	parent.add_child(part)
	return part

# Bake the stationary brushwork once at the actual 1.6x presentation scale.
func _cache_bank() -> void:
	var cache := SubViewport.new()
	cache.size = Vector2i(3712,1344)
	cache.transparent_bg = true
	cache.disable_3d = true
	cache.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(cache)
	cache.canvas_transform = Transform2D.IDENTITY.scaled(Vector2.ONE*1.6)
	iron.texture_filter = texture_filter
	cache.add_child(iron)
	var bank := Sprite2D.new()
	bank.z_index = 3
	bank.centered = false
	bank.texture = cache.get_texture()
	bank.scale = Vector2.ONE/1.6
	var blend := CanvasItemMaterial.new()
	blend.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	bank.material = blend
	add_child(bank)
	# Below the decorated edge, repeat the same basalt UVs without adding
	# further depth to the offscreen render target.
	var bed := Polygon2D.new()
	bed.texture = Paint.ART.basalt
	bed.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	bed.polygon = PackedVector2Array([Vector2(0,838),Vector2(2300,838),Vector2(2300,1025),Vector2(0,1025)])
	var uv := PackedVector2Array()
	for point in bed.polygon:
		uv.append((point-Vector2(800,465))/676.0*bed.texture.get_size())
	bed.uv = uv
	add_child(bed)

func present(t: float) -> void:
	wind.t = t
	for item: WorldCarrierSurface in platforms:
		var parts: Array = platforms[item]
		parts[0].visible = item.collision_layer != 0
		parts[0].position = to_local(item.global_position) - item.platform_size*.5
		parts[1].rotation = item.sink * .042
		parts[2].visible = drive.loaded[item.element_id] if item != drive.right else not drive.loaded[item.element_id]
	pad.visible = drive.loaded[drive.left.element_id]
	for item: WorldElementGate in shutters:
		var leaf: Node2D = shutters[item]
		leaf.visible = item.body.collision_layer != 0
		if item.portcullis:
			var drop: Rect2 = item.portcullis.leaf_rect()
			leaf.visible = drop.has_area()
			leaf.scale.y = maxf(.001,drop.size.y/item.bounds.size.y)
	wind.queue_redraw()
