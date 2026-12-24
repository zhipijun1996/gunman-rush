extends Node2D
## A parallel pair of hawsers keeps the cradle level beneath the outcrop.
## Only the distant landscape follows the camera. The shelf faces pass
## in front of the rigging, and all playable objects retain their own art.
const Light := preload("res://rooms/plains/p06/visual/light.gd")
var valley := preload("p20_valley.gd").new()
var ridge := preload("p20_ridge.gd").new()
var cradle := preload("p20_cradle.gd").new()
var air := preload("../dawn/air.gd").new()
var center: Vector2

func attach(s: OrdinaryRoomSession) -> void:
	process_priority = 300
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	center = FixedWorldProvider.rect(s.active_document.bounds).get_center()
	var brush := Light.new()
	valley.halo = brush._map(1)
	valley.shadows = brush._map(2)
	brush.free()
	ridge.survey(s.active_document,valley.halo)
	valley.edges = ridge.receivers
	cradle.basket = s.room.element_runtime.nodes.basket
	cradle.gear = s.room_dressing.objects.wr_TG03
	cradle.shelves = ridge.shelves
	cradle.halo = valley.halo
	cradle.shadows = valley.shadows
	air.build(ridge)
	air.hero = s.player
	for layer in [valley,ridge,cradle,air]: add_child(layer)
	_process(0)

func _process(_delta: float) -> void:
	if not is_visible_in_tree(): return
	var rect := get_canvas_transform().affine_inverse()*get_viewport_rect()
	valley.travel = rect.get_center()-center
	valley.view = rect
	air.view = rect
	air.clock = cradle.basket.motion_clock
	valley.clock = air.clock
	for layer in [valley,cradle,air]: layer.queue_redraw()
