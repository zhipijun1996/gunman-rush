extends SceneTree
## Inspect the production sprite at native resolution, from the closed latch to
## the settled lid. Values and collectible units are tested in real rooms.
const Chest := preload("res://game/presentation/effects/art/coin_chest_sprite.gd")
const TIERS := [&"small",&"medium",&"large"]
const AGES := [-1.0,.025,.065,.115,.166,.215,1.0]

func _initialize() -> void:
	capture.call_deferred()

func capture() -> void:
	var paths := OS.get_cmdline_user_args()
	if paths.size()!=1:
		printerr("Supply the output PNG path after --")
		quit(1)
		return
	var view:=SubViewport.new()
	view.size=Vector2i(616,264)
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	view.transparent_bg=true
	var screen:=SubViewportContainer.new()
	root.add_child(screen)
	screen.add_child(view)
	var failed := false
	for row in TIERS.size():
		for column in AGES.size():
			var chest:=Chest.new()
			view.add_child(chest)
			var foot:=Vector2(44+88*column,79+88*row)
			chest.configure(TIERS[row],foot)
			if column:
				chest.set_open(true)
				chest.play_open()
				chest._process(AGES[column])
				chest.set_process(false)
			var frame:=int(chest.region_rect.position.x/Chest.CELL.x)
			if frame!=column or chest.position!=foot:
				failed=true
	await process_frame
	await RenderingServer.frame_post_draw
	if view.get_texture().get_image().save_png(paths[0])!=OK: failed=true
	print("COIN CHEST VISUAL failures=",1 if failed else 0," poses=",TIERS.size()*AGES.size())
	screen.free()
	quit(1 if failed else 0)
