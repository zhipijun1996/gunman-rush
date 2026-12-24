extends Node2D
## Captures presentation times only. The engine writes the audiovisual master directly.
var w
var draws: FileAccess
var sound
var frame := 0
var still := ""

func setup(world) -> void:
	w = world
	if DisplayServer.get_name() == "headless":
		return
	sound = preload("res://sound.gd").new()
	add_child(sound)
	still = w.args.get("still", "")
	if w.args.has("draws"):
		draws = FileAccess.open(w.args.draws, FileAccess.WRITE)
		draws.store_line("index,tick,physics")
	if draws or not still.is_empty():
		RenderingServer.frame_post_draw.connect(_drawn)

func cue(kind: String, at: Vector2, data: Dictionary) -> void:
	if sound:
		sound.cue(kind, at, data)

func _drawn() -> void:
	if draws:
		draws.store_csv_line([str(frame), str(w.tick), str(Engine.get_physics_frames())])
	if frame == int(w.args.get("stillframe", "4")) and not still.is_empty():
		var image := get_viewport().get_texture().get_image()
		var result := image.save_png(still)
		print("STILL ", frame, " ", image.get_size(), " ", get_viewport().canvas_transform, " status=", result)
	frame += 1

func _exit_tree() -> void:
	if draws:
		draws.close()
