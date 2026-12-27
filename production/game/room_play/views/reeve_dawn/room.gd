extends Node2D
## Animated scenery in the fork. The environment owns the clock and camera.
const VILLAGE := Vector2(.085,.064)
const Basket := preload("basket.gd")
const Sheave := preload("sheave.gd")
const Strand := preload("shaft.gd")
var mill := preload("sail.gd").new()
var linen := preload("linen.gd").new()
var sheave: Node2D
var basket: Node2D
var shaft := Node2D.new()
var ties := preload("binding.gd").new()
var contact := preload("contact.gd").new()

func observe(room,player,controller,data) -> void:
	_layer(mill,-87)
	var wall := _plate(mill.Tower.new(),Rect2(-119,-164,238,582),1.5)
	wall.show_behind_parent = true
	mill.add_child(wall)
	_layer(linen,-77)
	sheave = _plate(Sheave.new(),Rect2(-214,-99,428,410),1.75)
	sheave.position = Sheave.ORIGIN
	_layer(sheave,-55)
	var wicker := Basket.new()
	wicker.shell.clear()
	for point: Array in data.entities.basket.properties.points:
		wicker.shell.append(FixedWorldProvider.point(point)-Basket.ORIGIN)
	basket = _plate(wicker,Rect2(-2,-2,446,251),2.)
	basket.position = Basket.ORIGIN
	_layer(basket,-42)
	_layer(shaft,-53)
	# Let the canvas cull each pair of spans independently. With a 450
	# unit view we usually see less than half the length of the cords.
	for i in range(0,Strand.WEST.size()-1,2):
		var length := Strand.new()
		length.first = i
		shaft.add_child(length)
	_layer(ties,-41)
	_layer(contact,-5)
	contact.watch(room,player,controller,data)

func sample(rect: Rect2,time: float,travel: Vector2) -> void:
	var offset := travel*VILLAGE
	mill.position = mill.HUB+offset
	mill.visible = rect.intersects(Rect2(mill.position-Vector2(301,301),Vector2(602,718)))
	if mill.visible:
		mill.time = time
		mill.view = Rect2(rect.position-mill.position,rect.size).grow(3.)
		mill.queue_redraw()
	linen.position = offset
	linen.visible = rect.intersects(Rect2(offset+Vector2(60,528),Vector2(577,298)))
	if linen.visible:
		linen.time = time
		linen.view = Rect2(rect.position-offset,rect.size).grow(5.)
		linen.queue_redraw()
	sheave.visible = rect.intersects(Rect2(494,505,428,410))
	basket.visible = rect.intersects(Rect2(483,891,446,251))
	shaft.visible = rect.intersects(Rect2(574,1110,470,1080))
	ties.visible = rect.intersects(Rect2(474,869,498,108))
	if ties.visible:
		ties.view = rect
		ties.time = time
		ties.at = contact.last_impact
		ties.age = contact.impact_age
		ties.weight = contact.impact_weight
		ties.queue_redraw()
	contact.view = rect
	contact.queue_redraw()

func _layer(body: Node2D,depth: int) -> void:
	body.z_as_relative = false
	body.z_index = depth
	add_child(body)

# Print only the fixed strokes on each solid. Crops include the edge of
# the rope binding and antialias fringe, leaving open sky transparent.
func _plate(paint: Node2D,crop: Rect2,factor: float) -> Node2D:
	if get_meta("nocache",false): return paint
	var page := SubViewport.new()
	page.transparent_bg = true
	page.disable_3d = true
	page.size = Vector2i((crop.size*factor).ceil())
	page.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(page)
	page.canvas_transform = Transform2D(0,Vector2.ONE*factor,0,-crop.position*factor)
	page.add_child(paint)
	var sprite := Sprite2D.new()
	sprite.texture = page.get_texture()
	sprite.texture_filter = TEXTURE_FILTER_LINEAR
	sprite.centered = false
	sprite.offset = crop.position*factor
	sprite.scale = Vector2.ONE/factor
	var ink := CanvasItemMaterial.new()
	ink.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	sprite.material = ink
	return sprite
