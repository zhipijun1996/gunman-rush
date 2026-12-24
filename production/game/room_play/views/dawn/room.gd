extends Node2D
## One static layer, one distant moving landscape, one local wind and light
## pass. All three are children of PlayScenery so F6 hides them together.
const Landscapes = {
	"P01": preload("waking.gd"),
	"P02": preload("canal.gd"),
	"P03": preload("terraces.gd"),
	"P05": preload("windworks.gd"),
	"P19": preload("cistern.gd"),
}
const Light = preload("res://rooms/plains/p06/visual/light.gd")
static var halo: Texture2D
static var veil: Texture2D
var vista: Node2D
var shore := preload("shore.gd").new()
var air := preload("air.gd").new()
var center: Vector2
var atlas := false

func setup(data: Dictionary, options: Dictionary) -> void:
	z_index = -100
	process_priority = 300
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	center = FixedWorldProvider.rect(data.bounds).get_center()
	atlas = options.has("map")
	vista = Landscapes[data.id].new()
	if not halo:
		var light := Light.new()
		halo = light._map(1)
		veil = light._map(2)
		light.free()
	shore.build(data,halo)
	vista.g = data
	vista.halo = halo
	vista.shadows = veil
	vista.edges = shore.receivers
	air.build(shore)
	add_child(vista)
	shore.texture_filter = texture_filter
	add_child(shore)
	add_child(air)
	vista.view = shore.bounds
	air.view = shore.bounds
	if not atlas and not options.get("nocache",false): _cache()

func observe(_room, player, _controller, _data) -> void:
	air.hero = player

func _process(_delta: float) -> void:
	if not is_visible_in_tree(): return
	var rect := get_canvas_transform().affine_inverse()*get_viewport_rect()
	var t := maxi(0,get_parent().get_meta("tick",0))/60.
	vista.view = rect
	vista.travel = Vector2.ZERO if atlas else rect.get_center()-center
	vista.clock = t
	air.view = rect
	air.clock = t
	vista.queue_redraw()
	air.queue_redraw()

# Cache only immutable touches. The camera continues to move over the full
# resolution canvas. No part of the replay or player enters this viewport.
func _cache() -> void:
	var render := SubViewport.new()
	render.transparent_bg = true
	render.disable_3d = true
	render.size = Vector2i(shore.bounds.size.ceil())
	render.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(render)
	shore.reparent(render,false)
	shore.position = -shore.bounds.position
	var sprite := Sprite2D.new()
	sprite.texture = render.get_texture()
	sprite.centered = false
	sprite.position = shore.bounds.position
	sprite.texture_filter = TEXTURE_FILTER_LINEAR
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	sprite.material = mat
	add_child(sprite)
	move_child(sprite,air.get_index())
