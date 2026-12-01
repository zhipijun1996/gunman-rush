extends "res://tests/plains_ravine.gd"
## Capture a real first approach and return in the same camera framing.
var output := ""
var observation: Camera2D
var center: Vector2
var captured_zoom: Vector2

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=1:
		quit(1)
		return
	output=args[0]
	RenderingServer.render_loop_enabled=false
	run_mode.call_deferred("hidden")

func grass_frame(phase: String) -> void:
	if phase=="closed":
		var view := root.get_camera_2d()
		# Frame the outer shoulder and the lower entrance together. Keep production
		# zoom and horizontal framing identical across all four comparisons.
		center=Vector2(view.get_screen_center_position().x, float(host.active_doc.sites.discover_p04_old_road_niche.at[1])-85)
		captured_zoom=view.zoom
	if not is_instance_valid(observation):
		observation=Camera2D.new()
		observation.zoom=captured_zoom
		observation.position=center
		room.add_child(observation)
		observation.make_current()
		observation.force_update_scroll()
	(host.panorama.get_parent() as WorldBackdrop).refresh()
	RenderingServer.force_draw(false)
	var img := root.get_texture().get_image()
	verify(img.save_png(output.path_join("P04.grass-"+phase+".png"))==OK,"save the "+phase+" native observation")
	print("CULVERT_FRAME ",phase," camera=",observation.get_screen_center_position()," zoom=",observation.zoom," player=",actor.position)
