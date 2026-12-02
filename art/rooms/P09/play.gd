extends "res://tests/plains_p09.gd"
## Record the city approach and return at 20 fps from the live route.
var frame_path := OS.get_environment("COURTYARD_REVIEW_FRAMES")
var recording := false
var images := 0

func _initialize() -> void:
	if frame_path.is_empty():
		printerr("Set COURTYARD_REVIEW_FRAMES to an empty output directory.")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(frame_path)
	physics_frame.connect(record_frame)
	super._initialize()

func record_frame() -> void:
	if not is_instance_valid(host) or not is_instance_valid(host.active): return
	var id := host.active.room.room_id
	var at := host.active.player.position
	if images == 0 and id == "P09" and at.x > 1480 and at.y < 770:
		recording = true
	if not recording or images >= 266 or id not in ["P09","G01"] or Engine.get_physics_frames() % 3 != 0: return
	RenderingServer.force_draw(false)
	var frame := root.get_texture().get_image()
	if frame == null or frame.is_empty(): return
	frame.resize(960,540,Image.INTERPOLATE_LANCZOS)
	frame.save_jpg(frame_path.path_join("frame-%05d.jpg" % images),.87)
	images += 1
