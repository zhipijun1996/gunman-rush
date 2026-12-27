extends Node2D
## A cutaway of the mill. The visitor, the frame and all working parts
## remain under the live room's control, even with the study selected.
const Light = preload("res://rooms/plains/p06/visual/light.gd")
static var glow: Texture2D
static var shade: Texture2D
var lightwell := preload("lantern.gd").new()
var cast := preload("tracery.gd").new()
var relief: Sprite2D
var sail: Sprite2D
var stone := preload("mason.gd").new()
var air := preload("wheat.gd").new()
var frame := Rect2()
var follow := Rect2()
var clock := 0
var last := -1
var atlas := false

func setup(data: Dictionary, options: Dictionary) -> void:
	z_index = -25
	process_priority = 300
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if not glow:
		var lamp := Light.new()
		glow = lamp._map(1)
		shade = lamp._map(2)
		lamp.free()
	atlas = options.has("map")
	stone.texture_filter = texture_filter
	stone.build(data,glow)
	lightwell.shadows = shade
	lightwell.halo = glow
	cast.edges = stone.receivers
	cast.halo = glow
	cast.shadow = shade
	air.build(stone)
	add_child(lightwell)
	sail = _store(preload("vane.gd").new(),Rect2(-420,-420,840,840),.48)
	sail.centered = true
	relief = _store(preload("arcade.gd").new(),Rect2(-150,-10,1720,3140),.46)
	add_child(cast)
	if atlas or options.get("nocache",false):
		add_child(stone)
	else:
		_store(stone,stone.bounds)
	add_child(air)
	_update_layers(stone.bounds)
	visibility_changed.connect(_refresh)

func _refresh() -> void:
	if is_visible_in_tree() and follow.has_area():
		_update_layers(follow)

func observe(_room, player, _controller, _data) -> void:
	air.hero = player

func _physics_process(_delta: float) -> void:
	clock += 1

func _process(_delta: float) -> void:
	# Keep the same unpaused framing in both views. The acquisition zoom
	# moves the canvas while scenery is frozen, including during F6.
	follow = get_canvas_transform().affine_inverse()*get_viewport_rect()
	_refresh()

func _update_layers(rect: Rect2) -> void:
	if last==clock and rect==frame: return
	last = clock
	frame = rect
	lightwell.travel = Vector2.ZERO if atlas or rect.size.y>=2999 else rect.get_center()-Vector2(650,1500)
	var slip := lightwell.travel*Vector2(.079,.041)
	relief.position = Vector2(-150,-10)+slip
	sail.position = Vector2(688,513)+slip
	sail.visible = rect.grow(410).has_point(sail.position)
	sail.rotation = -.66-clock*.00194-.024*sin(clock*.012)
	lightwell.view = rect
	cast.sun = lightwell.sun_position()
	cast.axle = sail.position
	cast.angle = sail.rotation
	for layer in [lightwell,cast,air]:
		layer.view = rect
		layer.clock = clock/60.
		layer.queue_redraw()

func _store(layer: Node2D,bounds: Rect2,opacity:=1.) -> Sprite2D:
	var render := SubViewport.new()
	render.transparent_bg = true
	render.disable_3d = true
	render.size = Vector2i(bounds.size.ceil())
	render.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(render)
	layer.position = -bounds.position
	layer.texture_filter = texture_filter
	render.add_child(layer)
	var sheet := Sprite2D.new()
	sheet.texture = render.get_texture()
	sheet.centered = false
	sheet.position = bounds.position
	sheet.modulate = Color(opacity,opacity,opacity,opacity)
	sheet.texture_filter = TEXTURE_FILTER_LINEAR
	var paint := CanvasItemMaterial.new()
	paint.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	sheet.material = paint
	add_child(sheet)
	return sheet
