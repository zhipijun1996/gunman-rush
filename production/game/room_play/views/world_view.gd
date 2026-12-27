extends RefCounted
## The stage has already installed the native study and its live actors.
## Keep both visuals on that visit. Only opt-in observers change their paint.
const FINISHED := {
	"P09":preload("quay_dawn/room.gd"),
	"P10":preload("weigh_dawn/room.gd"),
	"P11":preload("nest_dawn/room.gd"),
	"P13":preload("loam_dawn/room.gd"),
	"P14":preload("glean_dawn/room.gd"),
	"P15":preload("spore_dawn/room.gd"),
	"P18":preload("hollow_dawn/room.gd"),
	"P21":preload("belfry_dawn/room.gd"),
	"P22":preload("crest_dawn/room.gd"),
}
signal art_selected(enabled: bool)
var study: Node2D
var finished: Node2D

func attach(s: OrdinaryRoomSession, original: Node2D, options: Dictionary) -> void:
	study = original
	finished = FINISHED[s.room.room_id].new()
	finished.name = "PlayScenery"
	s.room.add_child(finished)
	finished.setup(s.active_document.duplicate(true),options.duplicate(true))
	finished.observe(s.room,s.player,s.controller,s.active_document.duplicate(true))

func select(geometry: bool) -> void:
	study.visible = geometry
	finished.visible = not geometry
	art_selected.emit(not geometry)
