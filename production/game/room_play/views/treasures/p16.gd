extends Node2D
## The throat, two shelves and moving deck share the ordinary room's world
## coordinates. Only the distant field moves relative to the camera.
const Light := preload("res://rooms/plains/p06/visual/light.gd")
var basin := preload("p16_basin.gd").new()
var arch := preload("p16_arch.gd").new()
var sails := preload("p16_sails.gd").new()
var air := preload("../dawn/air.gd").new()
var center: Vector2

func attach(s: OrdinaryRoomSession) -> void:
	process_priority = 300
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	center = FixedWorldProvider.rect(s.active_document.bounds).get_center()
	var brush := Light.new()
	basin.halo = brush._map(1)
	basin.shadows = brush._map(2)
	brush.free()
	arch.survey(s.active_document,basin.halo)
	basin.edges = arch.receivers
	basin.drive = s.room.element_runtime.nodes["wheel/drive"]
	sails.drive = basin.drive
	sails.session = s
	sails.halo = basin.halo
	sails.shadows = basin.shadows
	air.build(arch)
	air.hero = s.player
	for layer in [basin,arch,sails,air]: add_child(layer)
	_process(0)

func _process(_delta: float) -> void:
	if not is_visible_in_tree(): return
	var rect := get_canvas_transform().affine_inverse()*get_viewport_rect()
	basin.travel = rect.get_center()-center
	basin.view = rect
	air.view = rect
	air.clock = sails.drive.motion_clock
	basin.clock = air.clock
	basin.queue_redraw()
	sails.queue_redraw()
	air.queue_redraw()
