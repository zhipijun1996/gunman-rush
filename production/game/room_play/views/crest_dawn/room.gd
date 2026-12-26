extends Node2D
## The mill summit. Only the host drives the encounter, camera and gates.
const Light = preload("res://rooms/plains/p06/visual/light.gd")
const Weather = preload("weather.gd")
static var halo: Texture2D
static var shade: Texture2D
var arena: WorldRoomEncounter
var keeper: WindkeeperPressureEncounter
var visitor: PlayerMotor
var weather := Weather.new()
var sky := preload("sky.gd").new()
var crown := preload("rim.gd").new()
var wheel: Sprite2D
var meadows := preload("ridge.gd").new()
var rack := preload("rack.gd").new()
var bench := preload("bench.gd").new()
var deck := preload("deck.gd").new()
var pennant := preload("silk.gd").new()
var draft := preload("draft.gd").new()
var blades := preload("sheaves.gd").new()
var locks := preload("brake.gd").new()
var light := preload("gleam.gd").new()
var moving: Array[Node2D]

func setup(doc: Dictionary, _options: Dictionary) -> void:
	weather.build(doc)
	position = weather.origin
	z_index = -20
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	process_priority = 300
	if not halo:
		var lamp := Light.new()
		halo = lamp._map(1)
		shade = lamp._map(2)
		lamp.free()
	_layer(sky,-20)
	crown.z_index = 1
	add_child(crown)
	wheel = _sails()
	_layer(meadows,-17)
	rack.air = weather
	rack.halo = halo
	rack.shadow = shade
	_layer(pennant,-14)
	_still(rack,-13)
	_layer(draft,-12)
	bench.position = weather.bench
	_still(bench,-9)
	deck.air = weather
	_layer(blades,-8)
	_still(deck,-6)
	_layer(locks,-6)
	_layer(light,-4)
	visibility_changed.connect(_refresh)
	_refresh()

func _still(view: Node2D,z: int) -> void:
	view.z_index = z-z_index
	add_child(view)

func _layer(view: Node2D,z: int) -> void:
	view.z_index = z-z_index
	view.air = weather
	view.halo = halo
	add_child(view)
	moving.append(view)

func observe(_room, player, _controller, _doc: Dictionary) -> void:
	visitor = player

func bind_court(_s: OrdinaryRoomSession, fight: WorldRoomEncounter, boss: WindkeeperPressureEncounter) -> void:
	arena = fight
	keeper = boss
	weather.tick(0.,arena,keeper)
	_refresh()

func _physics_process(delta: float) -> void:
	weather.tick(delta,arena,keeper)

func _process(_delta: float) -> void:
	_refresh()

func _refresh() -> void:
	if is_visible_in_tree():
		_update_layers(get_canvas_transform().affine_inverse()*get_viewport_rect())

func _update_layers(_bounds: Rect2) -> void:
	if is_instance_valid(visitor):
		weather.hero = visitor.position-position
		weather.grounded = visitor.grounded_contact()
	var opacity := .59-.11*weather.wind-.063*weather.last
	wheel.rotation = weather.angle
	wheel.modulate = Color(opacity,opacity,opacity,opacity)
	crown.modulate.a = opacity*.92
	# The seat is a landmark again as soon as the shutter opens. In the
	# fight, let the brass crown recede where it meets the player's hood.
	var distance := weather.hero.distance_to(weather.bench)
	bench.modulate.a = lerpf(.083,.44,smoothstep(21.,67.,distance)) if weather.sealed else 1.
	for layer in moving: layer.queue_redraw()

func _sails() -> Sprite2D:
	# The same five pieces of linen seen through the throat of P10.
	# Cache the fine seams only once, at higher than camera resolution.
	var pivot := Vector2i(576,576)
	var render := SubViewport.new()
	render.size = pivot*2
	render.disable_3d = true
	render.transparent_bg = true
	render.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(render)
	var linen := preload("../weigh_dawn/vane.gd").new()
	linen.position = pivot
	linen.scale = Vector2(pivot)/420.
	render.add_child(linen)
	var image := Sprite2D.new()
	image.texture = render.get_texture()
	image.scale = Vector2.ONE*Weather.RADIUS/384./linen.scale.x
	image.texture_filter = TEXTURE_FILTER_LINEAR
	image.position = Weather.AXLE
	image.z_index = 2
	var paint := CanvasItemMaterial.new()
	paint.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	image.material = paint
	add_child(image)
	return image
