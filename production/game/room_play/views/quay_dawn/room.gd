extends Node2D
## P09 — the orchard and the foundry share the wind at the open quay.
# Atlas draws may widen this frame without moving the follow camera.
signal view_changed(rect: Rect2)
const Light = preload("res://rooms/plains/p06/visual/light.gd")
const Crown = preload("crown.gd")
const Valley = preload("valley.gd")
static var glow: Texture2D
static var shade: Texture2D
var vista := preload("estuary.gd").new()
var hill := preload("terrace.gd").new()
var factory := Crown.new()
var tavern := preload("teahouse.gd").new()
var skyline: Node2D
var stops: Node2D
var air := preload("draft.gd").new()
var smoke := preload("crossing.gd").new()
var atlas := false
var flat := false
var tick := 0
var previous := -1

func setup(data: Dictionary, options: Dictionary) -> void:
	z_index = -100
	process_priority = 300
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	atlas = options.has("map")
	flat = atlas or options.get("nocache",false)
	if not glow:
		var paint := Light.new()
		glow = paint._map(1)
		shade = paint._map(2)
		paint.free()
	hill.build(data,glow)
	vista.halo = glow
	vista.shadows = shade
	vista.edges = hill.receivers
	vista.view = hill.bounds
	air.build(hill)
	air.view = hill.bounds
	add_child(vista)
	var organ := Valley.new()
	organ.halo = glow
	stops = _still(organ,Rect2(48,1026,617,579),-93,1.35)
	factory.halo = glow
	skyline = _still(factory,Rect2(824,20,1250,971),-79,1.2)
	smoke.z_index = -71-z_index
	smoke.halo = glow
	smoke.view = hill.bounds
	add_child(smoke)
	var hall := preload("rail.gd").new()
	hall.halo = glow
	_still(hall,Rect2(1380,251,536,523),-57,1.32)
	tavern.halo = glow
	_still(tavern,Rect2(0,69,338,500),-54,1.6)
	_still(hill,hill.bounds,-25,1.6)
	air.z_index = -12-z_index
	add_child(air)

func observe(_room,player,_controller,_data) -> void:
	air.hero = player

func _physics_process(_delta: float) -> void:
	tick += 1

# Pause may land between a physics step and the presentation callback.
func _notification(what: int) -> void:
	if what==NOTIFICATION_PAUSED and skyline and is_visible_in_tree():
		_update_layers(get_global_transform_with_canvas().affine_inverse()*get_viewport_rect())

func _process(_delta: float) -> void:
	if is_visible_in_tree():
		_update_layers(get_global_transform_with_canvas().affine_inverse()*get_viewport_rect())

func _update_layers(rect: Rect2) -> void:
	if previous==tick and vista.view==rect: return
	previous = tick
	var travel := Vector2.ZERO if atlas or rect.encloses(hill.bounds) else rect.get_center()-hill.bounds.get_center()
	vista.travel = travel
	stops.position = travel*Valley.DRIFT
	skyline.position = travel*Crown.SHIFT
	smoke.travel = travel
	for layer in [vista,air,smoke]:
		layer.clock = tick/60.
		layer.view = rect
		layer.queue_redraw()
	view_changed.emit(rect)

# Static backdrops stay at their natural depth. A parent in world coordinates
# keeps the cached and direct drawing transforms identical during travel.
func _still(paint: Node2D,crop: Rect2,z: int,factor: float) -> Node2D:
	var body := Node2D.new()
	body.z_index = z-z_index
	add_child(body)
	if flat:
		body.add_child(paint)
		return body
	var page := SubViewport.new()
	page.disable_3d = true
	page.transparent_bg = true
	page.size = Vector2i((crop.size*factor).ceil())
	page.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(page)
	page.canvas_transform = Transform2D(0,Vector2.ONE*factor,0,-crop.position*factor)
	paint.texture_filter = texture_filter
	page.add_child(paint)
	var sprite := Sprite2D.new()
	sprite.texture = page.get_texture()
	sprite.texture_filter = TEXTURE_FILTER_LINEAR
	sprite.centered = false
	sprite.position = crop.position
	sprite.scale = Vector2.ONE/factor
	var tint := CanvasItemMaterial.new()
	tint.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	sprite.material = tint
	body.add_child(sprite)
	return body
