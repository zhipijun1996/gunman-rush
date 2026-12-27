extends Node2D
## A washhouse on the brink of the creel well.
const Ink := preload("ink.gd")
static var glow: Texture2D
var motion: Array[Ink] = []
var village: Array[Node2D] = []
var stream := preload("swale.gd").new()
var water := preload("spring.gd").new()
var stone := preload("gallery.gd").new()
var roots := preload("roots.gd").new()
var grass := preload("meadow.gd").new()
var ground := preload("cut.gd").new()
var atlas := false
var flat := false
var tick := 0
var view := Rect2()
var previous := -1
var works := preload("../reeve_dawn/room.gd").new()
var bounds: Rect2

func setup(data: Dictionary, options: Dictionary) -> void:
	z_index = -100
	process_priority = 300
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	atlas = options.has("map")
	flat = atlas or options.get("nocache",false)
	bounds = FixedWorldProvider.rect(data.bounds)
	if not glow:
		var source := preload("res://rooms/plains/p06/visual/light.gd").new()
		glow = source._map(1)
		source.free()
	ground.build(data,glow)
	_attach(ground,-25)
	_attach(preload("impressions.gd").new(),-23)
	var pasture := preload("upland.gd").new()
	pasture.close = true
	_move(preload("upland.gd").new(),-99,-55,980)
	_move(pasture,-74,170,960)
	stream.halo = glow
	_attach(stream,-90)
	for side in 2:
		var houses := preload("village.gd").new()
		houses.east = side==1
		houses.halo = glow
		var area := Rect2(-100,465,672,320) if not side else Rect2(1172,231,650,248)
		village.append(_plate(houses,area,-82,1.85))
	var spring := preload("spring.gd").new()
	spring.halo = glow
	_attach(spring,-70)
	water.water = true
	water.halo = glow
	_attach(water,-68)
	stone.halo = glow
	_attach(stone,-65)
	roots.halo = glow
	_attach(roots,-61)
	_move(preload("draught.gd").new(),-58,-40,2200)
	var fans := preload("comb.gd").new()
	fans.halo = glow
	_attach(fans,-20)
	grass.sills = ground.receivers
	_move(grass,-15,385,2150)
	works.set_meta("nocache",flat)
	works.contact.halo = glow
	add_child(works)

func observe(room,player,controller,data) -> void:
	works.observe(room,player,controller,data)
	grass.hero = player
	for actor: EnemyActor in room.enemies.values():
		grass.insects.append(actor)
	visibility_changed.connect(_refresh)
	_refresh()

func _physics_process(_delta: float) -> void:
	tick += 1

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		_refresh()

func _process(_delta: float) -> void:
	_refresh()

func _refresh() -> void:
	if is_visible_in_tree():
		_update_layers(get_global_transform_with_canvas().affine_inverse()*get_viewport_rect())

func _update_layers(rect: Rect2) -> void:
	if previous == tick and view == rect:
		return
	view = rect
	previous = tick
	var travel := Vector2.ZERO if atlas or rect.encloses(bounds) else rect.get_center()-Vector2(875,690)
	works.sample(rect,tick/60.,travel)
	stream.position = stream.DRIFT*travel
	water.position = water.DRIFT*travel
	stone.position = stone.DRIFT*travel
	roots.position = roots.DRIFT*travel
	for house in village:
		house.position = travel*Ink.VILLAGE

	for layer in motion:
		layer.sample(rect,tick/60.,travel)

func _attach(paint: Node2D, z: int) -> void:
	paint.z_index = z-z_index
	add_child(paint)

func _move(paint: Ink, z: int, top: int, bottom: int) -> void:
	paint.region = Rect2(-60,top,1870,bottom-top)
	paint.halo = glow
	motion.append(paint)
	_attach(paint,z)

# Cache the many tiny individual roof and window strokes only. Rock and
# grass stay in world space with no room-sized texture, even in the atlas.
func _plate(paint: Node2D, crop: Rect2, z: int, factor: float) -> Node2D:
	if flat:
		_attach(paint,z)
		return paint
	var page := SubViewport.new()
	page.transparent_bg = true
	page.disable_3d = true
	page.size = Vector2i((crop.size*factor).ceil())
	page.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(page)
	page.canvas_transform = Transform2D(0,Vector2.ONE*factor,0,-crop.position*factor)
	paint.texture_filter = texture_filter
	page.add_child(paint)
	var picture := Sprite2D.new()
	picture.texture = page.get_texture()
	picture.centered = false
	picture.offset = crop.position*factor
	picture.scale = Vector2.ONE/factor
	picture.texture_filter = TEXTURE_FILTER_LINEAR
	var tint := CanvasItemMaterial.new()
	tint.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	picture.material = tint
	_attach(picture,z)
	return picture
