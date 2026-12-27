extends Node2D
## All moving parts observe the same visit, even through F6. The study owns
## the board timings, the real deflection, the impact and the swept reed tips.
const Study := preload("../p18.gd")
var session: OrdinaryRoomSession
var study: Study
var organ := preload("harmonium.gd").new()
var wake := preload("wake.gd").new()
var guard := preload("guard.gd").new()
var chime := preload("chime.gd").new()

func bind_workshop(s: OrdinaryRoomSession, source: Node2D) -> void:
	session = s
	study = source as Study
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	# Only the acquisition presentation advances while that pause is active.
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = study.process_physics_priority+1
	wake.bind(study)
	wake.z_index = -9
	add_child(wake)
	organ.study = study
	organ.z_index = -8
	add_child(organ)
	chime.bind(study)
	chime.z_index = -6
	add_child(chime)
	guard.study = study
	guard.z_index = 4
	add_child(guard)
	visibility_changed.connect(_refresh)

# After the award, the grille is static. Preserve its canvas instead of
# resubmitting every facet during the practice and return climb.
func _physics_process(_delta: float) -> void:
	if not session.lifetime.active: return
	if not is_visible_in_tree(): return
	if get_tree().paused:
		if session.acquisition.active: organ.queue_redraw()
		return
	if not study.claimed or study.elapsed<.1: organ.queue_redraw()
	chime.queue_redraw()
	wake.queue_redraw()
	if not study.hopper.health.terminal or study.crack_time<.6: guard.queue_redraw()

func _refresh() -> void:
	if not is_visible_in_tree(): return
	organ.queue_redraw()
	chime.queue_redraw()
	wake.queue_redraw()
	guard.queue_redraw()
