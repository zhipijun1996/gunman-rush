extends Node2D
## Street and interiors share the stage camera, physics and session clock.
const House = preload("house.gd")
const Walk = preload("walk.gd")
const Hoist = preload("hoist.gd")
const Cast = preload("cast.gd")
const TownSky = preload("sky.gd")
const Land = preload("land.gd")
const Air = preload("air.gd")
const TownLight = preload("light.gd")
const Interior = preload("interior.gd")
var terrace: Sprite2D

func attach(s: OrdinaryRoomSession) -> void:
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if s.interior_id.is_empty():
		_layer(TownSky.new(), -25)
		terrace = _cache(preload("scenic_roofs.gd").new(),-20,Rect2(-240,300,3400,610),.72)
		_cache(Land.new(), -15, Rect2(-96,-64,1632,958),1.07)
		var building := House.new()
		var paths := Walk.new()
		var car := Hoist.new()
		for layer in [building, paths, car]:
			layer.session = s
		for layer in [building, paths]:
			s.state.committed.connect(func(_revision: int): layer.queue_redraw())
		_layer(building, -10)
		_layer(Air.new(), -7)
		_layer(paths, -4)
		_layer(car, -3)
		_layer(TownLight.new(), -1)
	else:
		var inside := Interior.new()
		inside.shop = s.interior_id == "mira_shop"
		_layer(inside, -9)
	var cast := Cast.new()
	_layer(cast, -2)
	cast.attach(s)

func _process(_delta: float) -> void:
	if not terrace or not is_visible_in_tree(): return
	var view := get_canvas_transform().affine_inverse()*get_viewport_rect()
	var offset := (view.get_center()-Vector2(1320, 770))*Vector2(.128, .048)
	terrace.position = Vector2(-240,300) + (offset if view.size.x<2400 else Vector2.ZERO)

# Resolve only immutable scenery once. The facade, travel lamp, actors
# and moving machinery keep their native resolution and event updates.
func _cache(art: Node2D, z: int, bounds: Rect2, density: float) -> Sprite2D:
	var surface := SubViewport.new()
	surface.transparent_bg = true
	surface.disable_3d = true
	surface.size = Vector2i((bounds.size*density).ceil())
	surface.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(surface)
	art.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.position = -bounds.position*density
	art.scale = Vector2.ONE*density
	surface.add_child(art)
	var image := Sprite2D.new()
	image.texture = surface.get_texture()
	image.centered = false
	image.position = bounds.position
	image.scale = Vector2.ONE/density
	image.texture_filter = TEXTURE_FILTER_LINEAR
	var alpha := CanvasItemMaterial.new()
	alpha.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	image.material = alpha
	_layer(image, z)
	return image

func _layer(node: Node2D, z: int) -> void:
	node.z_index = z
	add_child(node)
