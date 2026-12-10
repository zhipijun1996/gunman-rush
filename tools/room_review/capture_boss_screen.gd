extends SceneTree
## Mount the formal room, stage a supported approach, then read the native
## canvas and four physical faces. Optional output retains the untouched frame.
func _initialize() -> void: run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		printerr("Expected room JSON path and output prefix")
		quit(1)
		return
	var document := WorldRoomDocument.read(args[0])
	var row := "enc_" + str(document.room_id)
	var site: Dictionary = document.sites[row]
	var catalog := WorldContentCatalog.new()
	catalog.load_locked()
	var store := PlayableWorldSave.new()
	store.configure_world("user://boss_screen_%d.json" % OS.get_process_id(),false)
	var session := OrdinaryRoomSession.new()
	root.add_child(session)
	var error := session.open(document,store,null,catalog)
	if not error.is_empty():
		printerr(error)
		quit(1)
		return
	RenderingServer.render_loop_enabled = false
	WorldBackdrop.mount(session,document,{})
	var fight: WorldRoomEncounter = session.encounters[0]
	var progress := session.state.candidate()
	for flag: String in ["town_arrival","gun","H"]:
		if not flag in progress.flags: progress.flags.append(flag)
	session.state.commit(progress,session.state.revision)
	var area := FixedWorldProvider.rect(site.boss.bounds)
	var trigger := FixedWorldProvider.rect(site.arena.trigger)
	var entry: Vector2 = FixedWorldProvider.point(site.start_at) if site.has("start_at") else Vector2(trigger.position.x+60,area.end.y-18)
	session.player.reset_at(entry)
	for tick in 24: await physics_frame
	if fight.awaiting_challenge: fight.confirm()
	for tick in 420:
		await physics_frame
		if fight.boss.engaged and fight.boss.encounter.mode not in [&"intro",&"inactive"]: break
	if not fight.boss.engaged:
		printerr("Failed to enter the live encounter")
		quit(1)
		return
	session.controller.router.request_action(&"jump")
	for tick in 11: await physics_frame
	var visible: Rect2 = root.get_canvas_transform().affine_inverse()*root.get_visible_rect()
	var errors := [visible.position.x-area.position.x,visible.end.x-area.end.x,visible.position.y-area.position.y,visible.end.y-area.end.y]
	var hits := []
	var valid := true
	for normal in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var edge: Vector2 = area.get_center() + normal*area.size*.5
		var query := PhysicsRayQueryParameters2D.create(edge-normal*2.0,edge+normal*4.0,1)
		var answer := root.world_2d.direct_space_state.intersect_ray(query)
		var difference := Vector2(answer.position).distance_to(edge) if not answer.is_empty() else -1.0
		hits.append(difference)
		valid = valid and difference >= 0 and difference < .1
	for distance: float in errors: valid = valid and absf(distance)<.01
	var output := {"room":document.room_id,"action":str(fight.boss.encounter.mode),"sealed":fight.arena.sealed,"normal_zoom":session.camera.zoom.x,"viewport_window_px":[root.size.x,root.size.y],"canvas_world":WorldCameraZones.pack(visible),"collision_world":WorldCameraZones.pack(area),"window_content_px":WorldCameraZones.pack(root.get_final_transform()*root.get_visible_rect()),"view_edge_error_world_LRTB":errors,"physics_ray_error_world_LRTB":hits,"ok":valid}
	var report := FileAccess.open(args[1]+".json",FileAccess.WRITE)
	report.store_string(JSON.stringify(output,"  ")+"\n")
	report.close()
	print("BOSS_SCREEN ",JSON.stringify(output))
	if DisplayServer.get_name() != "headless":
		RenderingServer.render_loop_enabled=true
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_webp(args[1]+".webp",true,.94)
		if args.size() > 2:
			DirAccess.make_dir_recursive_absolute(args[2])
			for tick in 240:
				if not fight.battle_active(): break
				var direction := 1.0 if tick%116 < 58 else -1.0
				session.controller.router.set_move_axis(direction)
				if tick%65 == 0 and session.player.is_on_floor(): session.controller.router.request_action(&"jump")
				if tick%24 == 0:
					var target := fight.boss.encounter.motor.position
					session.controller.router.request_action(&"shoot_release",session.player.position.direction_to(target))
				await physics_frame
				if tick%2 != 0: continue
				await RenderingServer.frame_post_draw
				var still := root.get_texture().get_image()
				still.resize(800,450,Image.INTERPOLATE_LANCZOS)
				still.save_jpg(args[2]+"/%04d.jpg"%(tick/2),.87)
	await session.audio_service.shutdown()
	session.free()
	quit(int(not valid))
