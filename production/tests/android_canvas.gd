extends SceneTree
## Exercise the Android window binding on a desktop display. Supply -- pixels
## to read real render-target sizes. Input coordinates include the black bars.
const Stage = preload("res://game/room_play/stage/host.gd")
const DESIGN := Vector2i(1280,720)
const CASES := [
	[Vector2i(2400,1080),Vector2(240,0),1.5],
	[Vector2i(1920,1440),Vector2(0,180),1.5],
	[Vector2i(1600,720),Vector2(160,0),1.0],
	[Vector2i(960,540),Vector2.ZERO,.75],
	[Vector2i(1920,1080),Vector2.ZERO,1.5],
]
var shell: WorldShell
var projection := Transform2D.IDENTITY
var errors := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ",root.size," ",label)
	return ok

func frames(n: int) -> void:
	for i in n: await process_frame

func finger(id: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = id
	event.position = projection*at
	event.pressed = down
	root.push_input(event,false)

func drag(id: int, at: Vector2, delta: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = id
	event.position = projection*(at+delta)
	event.relative = projection.basis_xform(delta)
	root.push_input(event,false)

func tap(at: Vector2) -> void:
	finger(8,at,true)
	await frames(1)
	finger(8,at,false)
	await frames(3)

func press(name: String) -> bool:
	var button := shell.page_host.find_child(name,true,false) as Button
	if not check(button != null and button.is_visible_in_tree() and not button.disabled,name): return false
	check(root.get_visible_rect().encloses(button.get_global_rect()),name+" inside canvas")
	await tap(button.get_global_rect().get_center())
	return true

func measure(label: String) -> void:
	if not "pixels" in OS.get_cmdline_user_args(): return
	RenderingServer.render_loop_enabled = true
	for i in 2: await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	var expected := Vector2i(Vector2(DESIGN)*minf(1.,projection.x.x))
	check(frame.get_size()==expected,"backing store "+str(frame.get_size()))
	print("BUFFER ",label," ",root.size," target=",frame.get_size()," origin=",projection.origin)
	var folder := OS.get_environment("CANVAS_TEST_FRAMES")
	if folder:
		check(frame.save_png(folder.path_join("%s-%dx%d.png"%[label,root.size.x,root.size.y]))==OK,"capture")
	RenderingServer.render_loop_enabled = false

func layout(row: Array) -> void:
	root.size = row[0]
	await frames(4)
	projection = Transform2D(0.,Vector2.ONE*row[2],0.,row[1])
	var desired := Window.CONTENT_SCALE_MODE_VIEWPORT if row[2]>1.0 else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	check(root.size==row[0] and root.content_scale_mode==desired,"mode after resize")
	check(root.content_scale_size==DESIGN and root.get_visible_rect()==Rect2(Vector2.ZERO,DESIGN),"design field")
	check(root.get_screen_transform().is_equal_approx(projection),"physical fit")
	var insets := Rect2i(projection.origin+Vector2(36,24),Vector2(DESIGN)*row[2]-Vector2(60,42))
	var safe := DemoUiModalMetrics.project_safe_area(root.get_visible_rect(),insets,Vector2i.ZERO,root.get_screen_transform())
	check((projection*safe).is_equal_approx(Rect2(insets)),"notch projection")
	print("SIZE ",row[0]," mode=",root.content_scale_mode," fit=",root.get_screen_transform())

func exercise() -> bool:
	var session := shell.world.active
	var pad := session.touch_controls
	pad.set_enabled(true)
	var router := session.controller.router
	if projection.origin!=Vector2.ZERO:
		var bar := projection.affine_inverse()*(projection.origin*.5+Vector2(4,4))
		finger(6,bar,true)
		check(pad._captures.is_empty() and not paused,"bar ignores contact")
		finger(6,bar,false)
	var left := pad.left_center
	var right := pad.right_center
	finger(1,left,true)
	drag(1,left,Vector2.RIGHT*pad.radius)
	finger(2,right,true)
	drag(2,right,Vector2.UP*pad.radius)
	check(pad.movement_finger()==1 and router.sample_axes()>.9 and router.aim_engaged and
		pad._captures.size()==2 and pad._direction.dot(Vector2.UP)>.99,"independent movement and aim")
	finger(2,right+Vector2.UP*pad.radius,false)
	finger(1,left+Vector2.RIGHT*pad.radius,false)
	check(pad._captures.is_empty() and router.sample_axes()==0 and not router.aim_engaged,"release")
	await measure("play")
	await tap(pad.pause_button.get_center())
	if not check(paused and shell.page==&"pause","pause"): return false
	if root.size==CASES[0][0]: await measure("pause")
	if not await press("Map"): return false
	var map := shell.world.route_map
	if not check(paused and map.visible and map.focus_room=="P01","map from pause"): return false
	if root.size==CASES[1][0]: await measure("map")
	await tap(map.close_button.get_global_rect().get_center())
	if not check(paused and shell.page==&"pause" and not map.visible,"map returns to pause"): return false
	if not await press("Resume"): return false
	await tap(pad.map_button.get_center())
	if not check(paused and map.visible,"direct map"): return false
	await tap(map.close_button.get_global_rect().get_center())
	return check(not paused and shell.page==&"play" and not map.visible,"direct close resumes")

func run() -> void:
	RenderingServer.render_loop_enabled = false
	root.borderless = true
	root.position = Vector2i.ZERO
	root.size = CASES[0][0]
	var profile := Stage.Profile.new()
	profile.configure_plains("canvas_%d_%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	shell = (load(ProjectSettings.get_setting("application/run/main_scene")) as PackedScene).instantiate() as WorldShell
	shell.storage = profile
	root.add_child(shell)
	await frames(4)
	if not OS.has_feature("android"):
		check(root.content_scale_mode==Window.CONTENT_SCALE_MODE_CANVAS_ITEMS,"desktop left alone")
		shell._bind_android_canvas()
	await layout(CASES[0])
	await measure("title")
	if await press("BeginAdventure") and check(shell.world!=null,"P01"):
		for i in 160: await physics_frame
		for row in CASES:
			await layout(row)
			if not await exercise(): break
		if not errors:
			await tap(shell.world.active.touch_controls.pause_button.get_center())
			await press("SaveAndTitle")
			var saved := profile.load_profile()
			check(shell.page==&"title" and saved.accepted and saved.payload.room=="P01","native checkpoint")
			var bytes := FileAccess.get_file_as_bytes(profile.path)
			if await press("ContinueAdventure"):
				check(shell.world!=null and shell.world.active.room.room_id=="P01" and
					FileAccess.get_file_as_bytes(profile.path)==bytes,"read-only continuation")
	paused = false
	check(await preload("world_audio_cleanup.gd").drain(shell),"audio drain")
	shell.free()
	for suffix in ["",".backup",".tmp",".corrupt"]: DirAccess.remove_absolute(profile.path+suffix)
	print("ANDROID CANVAS checks=",checks," failures=",errors)
	quit(1 if errors else 0)
