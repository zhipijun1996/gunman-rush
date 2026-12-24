extends Node2D
## The study owns the common native-art masks. Mount it only once per visit,
## even on a finished start. Switching views never rebinds live room objects.
const STUDIES := {
	"P16":preload("p16.gd"),
	"P17":preload("p17.gd"),
	"P20":preload("p20.gd"),
}
const FINISHED := {
	"P16":preload("treasures/p16.gd"),
	"P17":preload("treasures/p17.gd"),
	"P20":preload("treasures/p20.gd"),
}
var study: Node2D
var finished: Node2D

func attach(s: OrdinaryRoomSession) -> void:
	var id := s.room.room_id
	study = STUDIES[id].new()
	add_child(study)
	study.attach(s)
	if not FINISHED.has(id): return
	finished = FINISHED[id].new()
	finished.name = "Finished"
	finished.z_index = study.z_index
	add_child(finished)
	finished.attach(s)

func select(geometry: bool) -> void:
	study.visible = geometry or finished == null
	if finished: finished.visible = not geometry
