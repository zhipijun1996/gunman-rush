extends "res://tests/plains_ravine.gd"
## Record the production follow camera, and a matched observation for the cover.
var output: String
var center: Vector2
var captured_zoom: Vector2

func _initialize() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=1:
		quit(1)
		return
	output=args[0]
	RenderingServer.render_loop_enabled=false
	run_mode.call_deferred("hidden")

func record(view:Camera2D, filename:String) -> void:
	view.force_update_scroll()
	(host.panorama.get_parent() as WorldBackdrop).refresh()
	RenderingServer.force_draw(false)
	verify(root.get_texture().get_image().save_png(output.path_join(filename))==OK,"save "+filename)

func grass_frame(phase:String) -> void:
	var follow:=root.get_camera_2d()
	record(follow,"P04.player-"+phase+".png")
	print("CULVERT_PLAYER ",phase," camera=",follow.get_screen_center_position()," player=",actor.position)
	if phase in ["inside","return-sill"]:return
	if phase=="closed":
		center=Vector2(follow.get_screen_center_position().x,float(host.active_doc.sites.discover_p04_old_road_niche.at[1])-85)
		captured_zoom=follow.zoom
	var fixed:=Camera2D.new()
	fixed.zoom=captured_zoom
	fixed.position=center
	room.add_child(fixed)
	fixed.make_current()
	record(fixed,"P04.grass-"+phase+".png")
	follow.make_current()
	follow.force_update_scroll()
	fixed.free()
