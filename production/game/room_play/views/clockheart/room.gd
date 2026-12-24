extends Node2D
## P12. The only live inputs to the view are camera travel, tick and boots.
## F6 leaves the world and its mechanisms in place.
const Light = preload("res://rooms/plains/p06/visual/light.gd")
const Valley = preload("sky.gd")
const Belfry = preload("tower.gd")
const Meadow = preload("ground.gd")
const Wind = preload("wind.gd")

var hero: Node2D
var bounds: Rect2
var atlas: bool
var moving: Array[Node2D] = []
static var halo: Texture2D
static var veil: Texture2D

func setup(data: Dictionary, options: Dictionary) -> void:
	z_index = -100
	process_priority = 300
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	atlas = options.has("map")
	if not atlas and not options.get("visible",true):
		set_process(false)
		return
	bounds = FixedWorldProvider.rect(data.bounds)
	if not halo:
		var light := Light.new()
		halo = light._map(1)
		veil = light._map(2)
		light.free()
	var room: FixedWorldRoom = get_parent()
	var still := Node2D.new()
	var sky := Valley.new()
	add_child(sky)
	add_child(still)
	var tower := Belfry.new()
	var grass := Meadow.new()
	still.add_child(tower)
	still.add_child(grass.shore)
	add_child(grass)
	var wind := Wind.new()
	add_child(wind)
	for layer in [sky,tower,grass,wind]:
		layer.build(data,room,halo,veil)
		if layer.has_method("animate"): moving.append(layer)
	if not atlas and not options.get("nocache",false): _cache(still)
	_update_layers(bounds)

func observe(_room, player, _controller, _data) -> void:
	hero = player

func _process(_delta: float) -> void:
	if is_visible_in_tree():
		_update_layers(bounds if atlas else get_global_transform_with_canvas().affine_inverse()*get_viewport_rect())

func _update_layers(view: Rect2) -> void:
	var t := maxi(0,get_parent().get_meta("tick",0))/60.
	var travel := Vector2.ZERO if atlas else view.get_center()-bounds.get_center()
	for layer in moving:
		layer.animate(t,view,travel,hero)

# Bake just the masonry and rock. Include the passages beyond both gates and
# the well. The map render instead draws these layers directly at output scale.
func _cache(still: Node2D) -> void:
	var area := bounds.grow_individual(640,32,640,640)
	var render := SubViewport.new()
	render.transparent_bg = true
	render.disable_3d = true
	render.size = Vector2i(area.size.ceil())
	render.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(render)
	still.reparent(render,false)
	still.position = -area.position
	still.texture_filter = texture_filter
	var sprite := Sprite2D.new()
	sprite.texture = render.get_texture()
	sprite.centered = false
	sprite.position = area.position
	sprite.texture_filter = TEXTURE_FILTER_LINEAR
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	sprite.material = mat
	add_child(sprite)
	move_child(sprite,1)
