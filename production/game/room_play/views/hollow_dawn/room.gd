extends Node2D
## Paint only. Geometry and selection stay on the live world visit.
const Light = preload("res://rooms/plains/p06/visual/light.gd")
static var halo: Texture2D
static var shade: Texture2D
var inlet := preload("inlet.gd").new()
var court := preload("court.gd").new()
var tubes := preload("pipes.gd").new()
var air := preload("draft.gd").new()
var car := preload("carrier.gd").new()
var clock := 0.
var bounds: Rect2
var plates: Array[Sprite2D] = []
var direct: Array[Node2D] = []
var case := Node2D.new()
var ready_to_show := false

func setup(data: Dictionary,options: Dictionary) -> void:
	z_index = -100
	process_priority = 300
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if not halo:
		var painter := Light.new()
		halo = painter._map(1)
		shade = painter._map(2)
		painter.free()
	bounds = FixedWorldProvider.rect(data.bounds)
	court.build(data,halo)
	inlet.halo = halo
	inlet.shadows = shade
	inlet.edges.assign(court.stairs)
	tubes.halo = halo
	air.build(court)
	car.halo = halo
	add_child(inlet)
	add_child(case)
	if options.get("nocache",false) or options.has("map"):
		case.add_child(tubes)
		add_child(court)
	else:
		var pipes := preload("pipes.gd").new()
		pipes.halo = halo
		var blocks := preload("court.gd").new()
		blocks.build(data,halo)
		_plate(case,tubes,pipes,bounds.grow(32))
		_plate(self,court,blocks,bounds)
		RenderingServer.frame_post_draw.connect(_baked,CONNECT_ONE_SHOT)
	add_child(air)
	add_child(car)

func observe(room, player, _controller, _data) -> void:
	car.lift = room.element_runtime.nodes.tuning_hoist
	car.hero = player
	air.hero = player

func _physics_process(delta: float) -> void:
	clock += delta

func _process(_delta: float) -> void:
	if is_visible_in_tree():
		_update_layers(get_canvas_transform().affine_inverse()*get_viewport_rect())

func _update_layers(rect: Rect2) -> void:
	inlet.clock = clock
	inlet.travel = rect.get_center()-bounds.get_center()
	inlet.view = rect
	inlet.queue_redraw()
	case.position = inlet.travel*Vector2(.085,.102)
	var sharp := not ready_to_show or rect.is_equal_approx(bounds)
	for layer in direct: layer.visible = sharp
	for plate in plates: plate.visible = not sharp
	air.clock = clock
	air.view = rect
	air.travel = inlet.travel
	air.queue_redraw()
	car.clock = clock
	car.view = rect
	car.queue_redraw()

# Keep original vector geometry for the full-room print. During play the
# two immobile sets are baked at higher density than the follow camera.
func _plate(parent: Node2D, original: Node2D, copy: Node2D, crop: Rect2) -> void:
	direct.append(original)
	parent.add_child(original)
	var target := SubViewport.new()
	target.size = Vector2i(crop.size*2.)
	target.disable_3d = true
	target.transparent_bg = true
	target.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(target)
	target.canvas_transform = Transform2D(0,Vector2(2,2),0,-crop.position*2.)
	copy.texture_filter = texture_filter
	target.add_child(copy)
	var plate := Sprite2D.new()
	plate.texture = target.get_texture()
	plate.scale = Vector2.ONE*.5
	plate.position = crop.position
	plate.centered = false
	plate.texture_filter = TEXTURE_FILTER_LINEAR
	plate.material = CanvasItemMaterial.new()
	plate.material.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	plate.visible = false
	parent.add_child(plate)
	plates.append(plate)

func _baked() -> void:
	ready_to_show = true
