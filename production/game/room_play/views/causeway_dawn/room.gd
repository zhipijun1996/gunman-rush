extends Node2D
## The stone plate and river sit behind the playing surface. The two
## foreground finishes stay registered to the original spikes and veil.
const Light = preload("res://rooms/plains/p06/visual/light.gd")
const Cloth = preload("../causeway_veil.gd")
const Weave = preload("weave.gd")
const Blades = preload("blades.gd")
static var halo: Texture2D
static var shadow: Texture2D
var vista := preload("channel.gd").new()
var shore := preload("quay.gd").new()
var air := preload("fronds.gd").new()
var thorns: Array[Blades] = []
var cloth_detail: Weave
var center: Vector2
var atlas := false
var last_tick := -1

func setup(data: Dictionary, options: Dictionary) -> void:
	z_index = -100
	process_priority = 300
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if not halo:
		var light := Light.new()
		halo = light._map(1)
		shadow = light._map(2)
		light.free()
	shore.texture_filter = texture_filter
	shore.build(data,halo)
	center = shore.bounds.get_center()
	atlas = options.has("map")
	vista.g = data
	vista.halo = halo
	vista.shadows = shadow
	vista.view = shore.bounds
	vista.edges = shore.receivers
	air.build(shore)
	air.view = shore.bounds
	add_child(vista)
	if atlas or options.get("nocache",false):
		add_child(shore)
	else:
		_cache_stone()
	add_child(air)
	for bed in shore.scorched:
		var row := Blades.new()
		row.z_index = 2-z_index
		row.bed = bed
		thorns.append(row)
		add_child(row)

func observe(room, player, _controller, _data) -> void:
	air.hero = player
	for row in thorns: row.hero = player
	for actor in room.get_children():
		if actor is Cloth:
			cloth_detail = Weave.new()
			cloth_detail.cloth = actor
			cloth_detail.z_index = actor.z_index+1-z_index
			add_child(cloth_detail)
			break

func _process(_delta: float) -> void:
	if not is_visible_in_tree(): return
	var rect := get_canvas_transform().affine_inverse()*get_viewport_rect()
	_update_layers(rect)

# Atlas captures share this path, including the still-folded veil when
# the follow camera is above it. Return to live framing on the next tick.
func _update_layers(rect: Rect2) -> void:
	var tick := maxi(0,get_parent().get_meta("tick",0))
	var time := tick/60.
	if cloth_detail: cloth_detail.sample(rect,time)
	if last_tick==tick and vista.view==rect: return
	last_tick = tick
	vista.travel = Vector2.ZERO if atlas else rect.get_center()-center
	vista.clock = time
	vista.view = rect
	air.view = rect
	air.clock = time
	vista.queue_redraw()
	air.queue_redraw()

func _cache_stone() -> void:
	var cache := SubViewport.new()
	cache.size = Vector2i(shore.bounds.size.ceil())
	cache.disable_3d = true
	cache.transparent_bg = true
	cache.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(cache)
	shore.position = -shore.bounds.position
	cache.add_child(shore)
	var plate := Sprite2D.new()
	plate.texture = cache.get_texture()
	plate.centered = false
	plate.position = shore.bounds.position
	plate.texture_filter = TEXTURE_FILTER_LINEAR
	var paint := CanvasItemMaterial.new()
	paint.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	plate.material = paint
	add_child(plate)
