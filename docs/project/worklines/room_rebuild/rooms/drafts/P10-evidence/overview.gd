extends SceneTree
## Author-only geometry review. Opens one real production room without a save.
func _initialize() -> void:
	capture.call_deferred()

func capture() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or DisplayServer.get_name() == "headless":
		printerr("Use a display and arguments ROOM /absolute/output.png")
		quit(1)
		return
	var session := OrdinaryRoomSession.new()
	root.add_child(session)
	var catalog:=WorldContentCatalog.new()
	var loaded:=catalog.load_locked("res://config/imported_world/current.lock.json")
	if loaded.ok: loaded=catalog.load_bindings("res://config/imported_world/bindings.json")
	if not loaded.ok: printerr(loaded);quit(1);return
	var error := session.open(WorldRoomDocument.read(args[0]),null,null,catalog,"d012")
	if not error.is_empty():
		printerr(error)
		quit(1)
		return
	var area := FixedWorldProvider.rect(session.active_document.bounds)
	root.size = Vector2i(area.size)
	root.content_scale_size = root.size
	session.camera.enabled = false
	session.player.hide()
	for child: Node in session.get_children():
		if child is CanvasLayer:
			child.hide()
	# Inspect ground and background behind concealed lines only after first encounter.
	for mask: Node2D in session.room.camera_concealers.values():
		mask.hide()
	var overview := Camera2D.new()
	overview.position = area.get_center()
	root.add_child(overview)
	overview.make_current()
	WorldBackdrop.mount(session, session.active_document, {})
	paused = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png(args[1])
	await session.audio_service.shutdown()
	session.free()
	quit(int(result != OK))
