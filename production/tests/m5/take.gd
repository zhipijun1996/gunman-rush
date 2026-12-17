extends SceneTree
## Record the shipping room through the ordinary world shell and touch input.
var launcher := preload("res://tests/m5/entry.gd").new()
var pad := preload("res://tests/plains_touch_driver.gd").new()
var token := OS.get_environment("M5_ROOM")
var target := OS.get_environment("M5_OUT")
var mode := OS.get_environment("M5_MODE")
var host: WorldGameHost
var last_jump := false
var trace: FileAccess
var start := 0
var index := 0
var start_us := 0
var last_us := 0

func _initialize() -> void:
	Engine.physics_ticks_per_second = 60
	run.call_deferred()

func attach(_id: String) -> void:
	pad.attach(host.active)

func run() -> void:
	root.add_child(launcher)
	var side := token == "P07" and OS.get_environment("M5_ROAD") == "1"
	if not await launcher.enter("P06" if side else token,side):
		push_error("Cannot enter " + token)
		quit(1)
		return
	host = launcher.host
	host.room_changed.connect(attach)
	attach("")
	if side:
		pad.move(1)
		for i in 240:
			await physics_frame
			if host.active.room.room_id == "P07" and not host.crossing and host.active.player.is_on_floor(): break
		if host.active.room.room_id != token:
			push_error("P06 east road blocked %s %s %s" % [host.last_error,host.active.player.position,host.active.controller.router.axis])
			quit(1)
			return
	trace = FileAccess.open(target+"/trace.csv",FileAccess.WRITE)
	trace.store_line("tick,room,x,y,hp,gold,cx,cy,zoom,axis,ms,frame")
	start = Engine.get_process_frames()
	start_us = Time.get_ticks_usec()
	last_us = start_us
	print("M5 START ",token," frame=",start," x=",host.active.player.position)
	if mode == "atlas":
		await atlas()
	else:
		var data: Array = JSON.parse_string(FileAccess.get_file_as_string(target+"/route.json"))
		for step: Dictionary in data:
			for age in int(step.n):
				apply(step,age)
				if mode == "keys": RenderingServer.render_loop_enabled = index%90 == 0
				await physics_frame
				record()
				if mode == "keys" and RenderingServer.render_loop_enabled:
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_jpg(target+"/%04d.jpg"%index,.95)
				index += 1
	trace.close()
	print("M5 END ",index," ticks, ",host.active.room.room_id," ",host.active.player.position," elapsed_us=",Time.get_ticks_usec()-start_us)
	await preload("res://tests/world_audio_cleanup.gd").drain(launcher.shell)
	launcher.queue_free()
	for i in 3: await physics_frame
	quit()

func record() -> void:
	var s := host.active
	var at := s.player.position
	var center := s.camera.get_screen_center_position()
	var now := Time.get_ticks_usec()
	trace.store_csv_line(PackedStringArray([index,s.room.room_id,at.x,at.y,s.controller.actor_resources.health.current,s.services.ledger().gold,center.x,center.y,s.camera.zoom.x,s.controller.router.axis,(now-last_us)*.001,Engine.get_process_frames()]))
	last_us = now

func apply(step: Dictionary, age: int) -> void:
	if step.get("use",false) and age==0: pad.interact()
	pad.move(float(step.get("x",0)))
	var jump := bool(step.get("jump",false))
	if step.get("drop",false) and age==0:
		pad.lift(1)
		pad.finger(1,pad.controls.left_center,true)
		pad.drag(1,pad.controls.left_center+Vector2.DOWN*pad.controls.radius)
	if last_jump != jump: pad.jump(jump)
	last_jump = jump
	if step.has("fire") and (age==0 or (step.get("every",0)>0 and age%int(step.every)==0)):
		var v := Vector2.ZERO
		if step.fire is Array: v = Vector2(step.fire[0],step.fire[1])
		else:
			var pos := host.active.player.position
			var dist := INF
			for enemy: EnemyActor in host.active.room.enemies.values():
				if not enemy.health.terminal and pos.distance_to(enemy.motor.position) < dist:
					dist = pos.distance_to(enemy.motor.position)
					v = enemy.motor.position-pos
		if v != Vector2.ZERO: pad.fire(v)

func atlas() -> void:
	var dim := Vector2i(2950,1700) if token=="P06" else Vector2i(2300,1025)
	var win := root
	win.content_scale_size = dim
	win.size = dim
	for i in 6: await physics_frame
	paused = true
	var cam := Camera2D.new()
	cam.position = Vector2(dim)*.5
	root.add_child(cam)
	cam.make_current()
	cam.force_update_scroll()
	if token == "P06":
		var room := host.active.get_node("Plains06")
		room.atlas = true
		room.camera.zoom = Vector2.ONE
		room.camera.global_position = Vector2(dim)*.5
		room.camera.offset = Vector2.ZERO
		room.get_node("MorningTide")._present()
	_hide_layers(root)
	for i in 4: await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(target+"/atlas.png")
	paused = false

func _hide_layers(node: Node) -> void:
	if node is CanvasLayer and node.layer > 0: node.hide()
	for child in node.get_children(): _hide_layers(child)
