extends Node2D
## The well ropes end in grass. Under the grass the same roots hold a second forest.
const Light := preload("res://rooms/plains/p06/visual/light.gd")
static var halo: Texture2D
var sky := preload("air.gd").new()
var distant := preload("copse.gd").new()
var grove := preload("copse.gd").new()
var rope := preload("sheaf.gd").new()
var roots := preload("lattice.gd").new()
var breath := preload("breath.gd").new()
var flora := preload("lichen.gd").new()
var stone := preload("basalt.gd").new()
var caps := preload("../gill_dawn/canopy.gd").new()
var bounds: Rect2
var atlas := false
var tick := 0
var previous := -1
var view := Rect2()

func setup(data: Dictionary, options: Dictionary) -> void:
	z_index = -100
	process_priority = 300
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	atlas = options.has("map")
	bounds = FixedWorldProvider.rect(data.bounds)
	if not halo:
		var source := Light.new()
		halo = source._map(1)
		source.free()
	sky.halo = halo
	add_child(sky)
	grove.deep = false
	for backdrop in [distant,grove,rope]:
		backdrop.halo = halo
		add_child(backdrop)
	roots.halo = halo
	roots.z_index = 1
	add_child(roots)
	breath.z_index = 2
	breath.halo = halo
	breath.shoots = roots.shoots
	add_child(breath)
	stone.build(data,halo)
	stone.z_index = 5
	add_child(stone)
	flora.halo = halo
	flora.z_index = 6
	add_child(flora)
	options["halo"] = halo
	caps.setup(data,options)
	add_child(caps)

func observe(room,player,controller,data) -> void:
	breath.hero = player
	for actor: EnemyActor in room.enemies.values(): breath.insects.append(actor.motor)
	caps.observe(room,player,controller,data)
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
	if previous == tick and view == rect: return
	previous = tick
	view = rect

	var travel := Vector2.ZERO if atlas or rect.encloses(bounds) else rect.get_center()-bounds.get_center()
	sky.position = travel*Vector2(.13,.09)
	distant.position = travel*Vector2(.177,.127)
	grove.position = travel*Vector2(.081,.062)
	breath.anchor = grove.position+grove.MOTHER
	breath.sample(rect,tick/60.)
	caps.sample(rect,tick/60.)
