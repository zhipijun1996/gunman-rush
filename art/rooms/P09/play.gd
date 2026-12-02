extends "res://tests/plains_p09.gd"
## Capture excerpts at 20 fps from one continuous touch playthrough. Physics
## continues at 60 Hz between excerpts; the normal room camera always follows.
var frame_path := OS.get_environment("COURTYARD_REVIEW_FRAMES")
var phase_ticks := 0
var images := 0
var preview_taken := false

func _initialize() -> void:
	if frame_path.is_empty():
		printerr("Set COURTYARD_REVIEW_FRAMES to an empty output directory.")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(frame_path)
	physics_frame.connect(record_frame)
	super._initialize()

func milestone(ok: bool, label: String) -> bool:
	var result := super.milestone(ok, label)
	if not result: return false
	if label.begins_with("enter the forecourt"):
		phase_ticks = 145
	elif label.begins_with("read stopped industrial"):
		phase_ticks = 105
	elif label.begins_with("reach the town latch"):
		phase_ticks = 94
	elif label.begins_with("old town wicket"):
		phase_ticks = 160
	elif label.begins_with("walk to branch landing") and host.active.player.position.y > 618 and host.active.player.position.y < 624:
		phase_ticks = 80
	elif label.begins_with("ordinary jump past"):
		phase_ticks = 100
	elif label.begins_with("descend onto"):
		phase_ticks = -1
	return result

func record_frame() -> void:
	if not is_instance_valid(host) or not is_instance_valid(host.active): return
	# Keep the final approach to the inspection gate and its arrival apron.
	if phase_ticks == -1 and host.active.room.room_id == "P09" and host.active.player.position.x > 1650:
		phase_ticks = 115
	if phase_ticks <= 0: return
	phase_ticks -= 1
	if Engine.get_physics_frames() % 3 != 0: return
	RenderingServer.force_draw(false)
	var picture := root.get_texture().get_image()
	if picture == null or picture.is_empty(): return
	picture.resize(960,540,Image.INTERPOLATE_LANCZOS)
	picture.save_jpg(frame_path.path_join("frame-%05d.jpg" % images),.84)
	images += 1
	if not preview_taken and host.active.room.room_id == "P09" and host.active.player.position.y < 900:
		picture.save_jpg(frame_path.get_base_dir().path_join("player.jpg"),.9)
		preview_taken = true
