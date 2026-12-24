extends Node2D
## A drying loft over a broken thoroughfare. The cloth, grain and airborne
## seeds share a gust. Both caches keep their own game-side state and art.
const Light := preload("res://rooms/plains/p06/visual/light.gd")
var hollow := preload("p17_hollow.gd").new()
var road := preload("p17_road.gd").new()
var air := preload("../dawn/air.gd").new()
var center: Vector2

func attach(s: OrdinaryRoomSession) -> void:
	process_priority = 300
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	center = FixedWorldProvider.rect(s.active_document.bounds).get_center()
	var brush := Light.new()
	hollow.halo = brush._map(1)
	hollow.shadows = brush._map(2)
	brush.free()
	road.survey(s.active_document,hollow.halo)
	hollow.edges = road.receivers
	hollow.item = s.content_sites.markers["wr_P17_primary"]
	hollow.chest = s.room.physical_action("scatter22_P17") as WorldCoinChest
	air.build(road)
	air.hero = s.player
	for layer in [hollow,road,air]: add_child(layer)
	_process(0)

func _process(delta: float) -> void:
	hollow.clock += delta
	if not is_visible_in_tree(): return
	var rect := get_canvas_transform().affine_inverse()*get_viewport_rect()
	hollow.travel = rect.get_center()-center
	hollow.view = rect
	air.view = rect
	air.clock = hollow.clock
	hollow.queue_redraw()
	air.queue_redraw()
