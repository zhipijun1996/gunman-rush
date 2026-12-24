extends SceneTree
## Separate paused camera for the still only.
var launch := preload("res://m7/entry.gd").new()

func _initialize() -> void:
	RenderingServer.render_loop_enabled = false
	run.call_deferred()

func run() -> void:
	root.add_child(launch)
	var ok := await launch.enter("P11", "d013")
	if ok:
		ok = await atlas()
	await preload("res://tests/world_audio_cleanup.gd").drain(launch.shell)
	launch.queue_free()
	for i in 3: await physics_frame
	if ok: print("ATLAS COMPLETE")
	quit(0 if ok else 1)

func hide_overlays(node: Node) -> void:
	if node is CanvasLayer and node.layer > 0:
		node.hide()
	for child in node.get_children():
		hide_overlays(child)

func atlas() -> bool:
	var b: Array = launch.host.active.active_document.bounds
	if launch.host.active.room.room_id != "P11" or b.size() != 4 or b[0] != 0 or b[1] != 0 or b[2] != 3400 or b[3] != 1175:
		return false
	var dim := Vector2i(3400,1175)
	var normal := root.content_scale_size
	var win := root.size
	root.content_scale_size = dim
	root.size = dim
	for i in 6: await physics_frame
	paused = true
	var cam := Camera2D.new()
	cam.position = Vector2(dim)*0.5
	root.add_child(cam)
	cam.make_current()
	cam.force_update_scroll()
	hide_overlays(root)
	RenderingServer.render_loop_enabled = true
	for i in 4: await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var transform := root.canvas_transform
	print("ATLAS P11 d013 size=",image.get_size()," canvas=",transform," frame=",Engine.get_process_frames())
	var ok := image.get_size() == dim and transform.is_equal_approx(Transform2D.IDENTITY)
	if ok: ok = image.save_png(OS.get_environment("M7_OUT")+"/P11.png") == OK
	RenderingServer.render_loop_enabled = false
	cam.free()
	root.content_scale_size = normal
	root.size = win
	paused = false
	return ok
