extends SceneTree
## Independent diagnostic camera, one atlas per exterior. No changes to campaign takes.
const DOORS := {"P08":"d007", "P12":"d016", "P11":"d013", "P10":"d012", "P06":"d014", "P07":"d006"}
var launch := preload("res://m7/entry.gd").new()

func _initialize() -> void:
	RenderingServer.render_loop_enabled = false
	run.call_deferred()

func run() -> void:
	root.add_child(launch)
	var ok := true
	for id: String in DOORS:
		if id == "P08":
			ok = await launch.enter(id, DOORS[id])
		else:
			launch.host.enter_room(id, DOORS[id])
			for i in 12: await physics_frame
			ok = launch.host.last_error.is_empty() and launch.host.active.room.room_id == id
		if not ok or not await atlas(id):
			ok = false
			push_error("Atlas failed: " + id)
			break
	await preload("res://tests/world_audio_cleanup.gd").drain(launch.shell)
	launch.queue_free()
	for i in 3: await physics_frame
	if ok: print("ATLAS COMPLETE")
	quit(0 if ok else 1)

func hide_layers(node: Node) -> void:
	if node is CanvasLayer and node.layer > 0:
		node.hide()
	for child in node.get_children():
		hide_layers(child)

func atlas(id: String) -> bool:
	var s := launch.host.active
	var b: Array = s.active_document.bounds
	print("ATLAS ", id, " via ", DOORS[id], " ", b)
	var dim := Vector2i(b[2],b[3])
	var center := Vector2(b[0],b[1]) + Vector2(dim)*0.5
	var normal := root.content_scale_size
	var win := root.size
	root.content_scale_size = dim
	root.size = dim
	for i in 6: await physics_frame
	paused = true
	var cam := Camera2D.new()
	cam.position = center
	root.add_child(cam)
	cam.make_current()
	cam.force_update_scroll()
	if id == "P06":
		var room := s.get_node("Plains06")
		room.atlas = true
		room.camera.zoom = Vector2.ONE
		room.camera.global_position = center
		room.camera.offset = Vector2.ZERO
		room.get_node("MorningTide")._present()
	hide_layers(root)
	RenderingServer.render_loop_enabled = true
	for i in 4: await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var ok := image.get_size() == dim and image.save_png(OS.get_environment("M7_OUT")+"/"+id+".png") == OK
	RenderingServer.render_loop_enabled = false
	cam.free()
	root.content_scale_size = normal
	root.size = win
	paused = false
	return ok
