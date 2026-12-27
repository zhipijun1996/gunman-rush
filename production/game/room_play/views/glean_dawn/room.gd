extends Node2D
## Follow the same draft from the western mill right through the freight gate.
const Light := preload("res://rooms/plains/p06/visual/light.gd")
const Brush := preload("brush.gd")
static var glow: Texture2D
var atlas := false
var freight_open := false
var flat := false
var tick := 0
var view := Rect2()
var previous := -1
var bank := preload("bank.gd").new()
var road := preload("leeward.gd").new()
var wheels := preload("../rotor_dawn/room.gd").new()
var layers: Array[Brush] = []
var town: Node2D
var works: Node2D
var valley: Node2D

func setup(data: Dictionary, options: Dictionary) -> void:
	z_index = -100
	process_priority = 300
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	atlas = options.has("map")
	flat = atlas or options.get("nocache",false)
	freight_open = options.get("freight_open",false)
	if not glow:
		var source := Light.new()
		glow = source._map(1)
		source.free()
	bank.build(data,glow)
	_motion(preload("horizon.gd").new(),-100)
	var hills := preload("hills.gd").new()
	hills.halo = glow
	valley = _plate(hills,Rect2(-201,201,1910,431),-93,1.52)
	_motion(preload("fields.gd").new(),-90)
	var plant := preload("furnaces.gd").new()
	plant.halo = glow
	works = _plate(plant,Rect2(875,44,861,610),-88,1.46)
	_motion(preload("stream.gd").new(),-87)
	var homes := preload("village.gd").new()
	homes.halo = glow
	town = _plate(homes,Rect2(-160,294,1155,266),-82,1.76)
	wheels.set_meta("nocache",flat)
	add_child(wheels)
	_motion(preload("dazzle.gd").new(),-62)
	var slope := preload("fields.gd").new()
	slope.near = true
	_motion(slope,-55)
	var gate := preload("gate.gd").new()
	gate.halo = glow
	gate.raised = freight_open
	_plate(gate,Rect2(700,0,840,531),-40,2.)
	_plate(preload("bough.gd").new(),Rect2(-40,-8,385,443),-37,2.)
	_plate(bank,Rect2(-40,510,1580,480),-25,2.)
	road.build(bank)
	_motion(road,-12)

func observe(room,player,controller,data) -> void:
	road.hero = player
	wheels.observe(room,player,controller,data)
	road.axle = wheels.works.face
	for actor: EnemyActor in room.enemies.values():
		road.patrols.append(actor)
	visibility_changed.connect(_refresh)
	_refresh()

func _physics_process(_delta: float) -> void:
	tick += 1

func _notification(what: int) -> void:
	if what==NOTIFICATION_PAUSED:
		_refresh()

func _process(_delta: float) -> void:
	_refresh()

func _refresh() -> void:
	if is_visible_in_tree():
		_update_layers(get_global_transform_with_canvas().affine_inverse()*get_viewport_rect())

func _update_layers(rect: Rect2) -> void:
	if previous==tick and view==rect:
		return
	view = rect
	previous = tick
	var travel := Vector2.ZERO if atlas or rect.encloses(bank.bounds) else rect.get_center()-bank.bounds.get_center()
	var time := tick/60.
	valley.position = travel*preload("hills.gd").SHIFT
	works.position = travel*Brush.CITY_DRIFT
	town.position = travel*Brush.VILLAGE_DRIFT
	wheels.sample(rect,time,travel)
	for layer in layers:
		layer.sample(rect,time,travel)

func _motion(paint: Brush, z: int) -> void:
	paint.halo = glow
	paint.z_index = z-z_index
	layers.append(paint)
	add_child(paint)

func _plate(paint: Node2D, crop: Rect2, z: int, factor: float) -> Node2D:
	var layer := Node2D.new()
	layer.z_index = z-z_index
	add_child(layer)
	if flat:
		layer.add_child(paint)
		return layer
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
	sprite.centered = false
	sprite.position = crop.position
	sprite.scale = Vector2.ONE/factor
	sprite.texture = page.get_texture()
	sprite.texture_filter = TEXTURE_FILTER_LINEAR
	var tint := CanvasItemMaterial.new()
	tint.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	sprite.material = tint
	layer.add_child(sprite)
	return layer
