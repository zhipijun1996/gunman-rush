extends RefCounted
## Keep the near landscape in front of the moving blades. The texture belongs
## to the viewport, so the static drawing commands execute only on first use.
static func attach(parent: Node2D, plane: Node2D) -> void:
	parent.set_meta("v2_cache", true)
	var capture := SubViewport.new()
	capture.size = Vector2i(4720, 2720)
	capture.transparent_bg = true
	capture.disable_3d = true
	capture.render_target_update_mode = SubViewport.UPDATE_ONCE
	var index := plane.get_index()
	parent.add_child(capture)
	capture.canvas_transform = Transform2D.IDENTITY.scaled(Vector2.ONE * 1.6)
	plane.reparent(capture, false)
	var cached := Sprite2D.new()
	cached.centered = false
	cached.texture = capture.get_texture()
	cached.scale = Vector2.ONE / 1.6
	cached.show_behind_parent = true
	var blend := CanvasItemMaterial.new()
	blend.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	cached.material = blend
	parent.add_child(cached)
	parent.move_child(cached, index)
