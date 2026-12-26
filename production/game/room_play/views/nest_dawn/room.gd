extends Node2D
## The nest uses the same ordinary world, edges and actor timing as the study.
## The plate contains only immutable features. Wind and cast light stay live.
const Light = preload("res://rooms/plains/p06/visual/light.gd")
const Rim = preload("rim.gd")
const Blades = preload("../causeway_dawn/blades.gd")
static var glow: Texture2D
static var shade: Texture2D
var meadow := preload("meadow.gd").new()
var stand := preload("stand.gd").new()
var bed := preload("burrows.gd").new()
var wind := preload("gust.gd").new()
var rows: Array[Blades] = []
var rims: Array[Rim] = []
var atlas := false
var tick := 0
var last_tick := -1

func setup(data: Dictionary, options: Dictionary) -> void:
	z_index = -100
	process_priority = 300
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if not glow:
		var light := Light.new()
		glow = light._map(1)
		shade = light._map(2)
		light.free()
	bed.texture_filter = texture_filter
	bed.build(data,glow)
	meadow.halo = glow
	meadow.shadows = shade
	meadow.edges = bed.receivers
	meadow.view = bed.bounds
	wind.build(bed)
	wind.view = bed.bounds
	add_child(meadow)
	stand.halo = glow
	stand.plant()
	stand.view = bed.bounds
	add_child(stand)
	atlas = options.has("map")
	if atlas or options.get("nocache",false):
		add_child(bed)
	else:
		_cache()
	add_child(wind)
	for strip in bed.thorns:
		var face := Blades.new()
		face.bed = strip
		face.z_index = 2-z_index
		rows.append(face)
		add_child(face)

func observe(room,player,_controller,_data) -> void:
	wind.hero = player
	for marker in room.recovery_markers.values():
		var carving := Rim.new()
		carving.source = marker
		carving.halo = glow
		carving.sample()
		rims.append(carving)
		add_child(carving)
	for row in rows: row.hero = player

# This is an ordinary world visit. Time advances behind the geometry study
# and freezes on pause. Neither the atlas nor a redraw advances wind.
func _physics_process(_delta: float) -> void:
	tick += 1

func _process(_delta: float) -> void:
	if is_visible_in_tree():
		_update_layers(get_canvas_transform().affine_inverse()*get_viewport_rect())

func _update_layers(rect: Rect2) -> void:
	if last_tick == tick and meadow.view == rect: return
	last_tick = tick
	for rim in rims: rim.sample()
	var full := atlas or rect.encloses(bed.bounds)
	meadow.travel = Vector2.ZERO if full else rect.get_center()-bed.bounds.get_center()
	stand.clock = tick/60.
	stand.view = rect
	stand.travel = meadow.travel
	stand.sample()
	for layer in [meadow,wind]:
		layer.clock = tick/60.
		layer.view = rect
		layer.queue_redraw()

func _cache() -> void:
	var plate := SubViewport.new()
	plate.disable_3d = true
	plate.transparent_bg = true
	plate.size = Vector2i((bed.bounds.size*1.2).round())
	plate.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(plate)
	bed.scale = Vector2(plate.size)/bed.bounds.size
	plate.add_child(bed)
	var face := Sprite2D.new()
	face.texture = plate.get_texture()
	face.texture_filter = TEXTURE_FILTER_LINEAR
	face.scale = Vector2.ONE/bed.scale
	face.centered = false
	var colour := CanvasItemMaterial.new()
	colour.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	face.material = colour
	add_child(face)
