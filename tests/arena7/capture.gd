extends "res://arena7/entry.gd"
## The loop resumes before physics. Only the sample immediately after a step
## sees the same camera as that step's draw. Live waits never advance the tree.
var driver := preload("res://arena7/driver.gd").new()
var keys := OS.get_environment("A7_KEYS").split(",",false)
var trace: FileAccess
var steps: FileAccess
var sequence: Array = []
var route
var tick := 0
var failed := false
# During a scripted lead-in only the final frame of each batch is needed.
var live_from := int(OS.get_environment("A7_LIVE_FROM"))

func _initialize() -> void:
	Engine.physics_ticks_per_second = 60
	run.call_deferred()

func run() -> void:
	seed(71045)
	RenderingServer.render_loop_enabled = false
	if not await enter():
		printerr("Could not enter P07 from P06: ",host.last_error if host else "shell")
		quit(1)
		return
	print("entry d006 ",host.active.player.position," gun=",host.active.state.has("gun"))
	if mode == "play":
		RenderingServer.render_loop_enabled = true
		return
	trace = FileAccess.open(folder.path_join("trace.ndjson"),FileAccess.WRITE)
	steps = FileAccess.open(folder.path_join("steps.ndjson"),FileAccess.WRITE)
	var path := OS.get_environment("A7_ROUTE")
	if keys.is_empty(): keys.append("0")
	if mode == "live":
		sequence = [{"n":1}]
	elif path.ends_with(".gd"):
		route = load(path).new()
	elif not path.is_empty():
		sequence = JSON.parse_string(FileAccess.get_file_as_string(path))
	else:
		sequence = [{"n":60}]
	while not failed:
		var step: Dictionary
		if route:
			step = route.next(tick,host.active)
		else:
			if sequence.is_empty() and mode == "live": wait_request()
			if sequence.is_empty(): break
			step = sequence.pop_front()
		if step.is_empty(): break
		steps.store_line(JSON.stringify(step))
		var n := int(step.get("n",1))
		if n <= 0:
			failed = true
			break
		for age in n:
			damage.clear()
			shots.clear()
			var action := driver.apply(host.active,device,step,age)
			var draw := (mode == "film" and tick%2 == 0) or (mode == "keys" and str(tick) in keys)
			if mode == "live": draw = (tick >= live_from and tick%6 == 0) or age == n-1
			RenderingServer.render_loop_enabled = draw
			await process_frame
			if draw:
				await RenderingServer.frame_post_draw
				frame()
			await physics_frame
			sample(action)
			tick += 1
			if failed: break
	if mode == "atlas" and not failed: await survey()
	trace.close()
	steps.close()
	paused = false
	RenderingServer.render_loop_enabled = false
	await preload("res://tests/world_audio_cleanup.gd").drain(shell)
	shell.queue_free()
	await ticks(3)
	if not failed: FileAccess.open(folder.path_join("finished"),FileAccess.WRITE).store_line(str(tick))
	print("arena7 mode=",mode," ticks=",tick," failed=",failed)
	quit(int(failed))

func frame() -> void:
	var image := root.get_texture().get_image()
	if image.get_size() != Vector2i(1280,720):
		printerr("Invalid phone raster ",image.get_size())
		failed = true
		return
	match mode:
		"film": failed = image.save_jpg(folder.path_join("clip/%04d.jpg" % tick),.96) != OK
		"live": failed = image.save_jpg(folder.path_join("%04d.jpg" % tick),.94) != OK
		"keys": failed = image.save_png(folder.path_join("%04d.png" % tick)) != OK

func wait_request() -> void:
	trace.flush()
	steps.flush()
	var next := folder.path_join("next")
	var ready := folder.path_join("ready")
	FileAccess.open(ready+".tmp",FileAccess.WRITE).store_line("%04d.jpg" % (tick-1))
	DirAccess.rename_absolute(ready+".tmp",ready)
	while not FileAccess.file_exists(next): OS.delay_msec(30)
	sequence = JSON.parse_string(FileAccess.get_file_as_string(next))
	DirAccess.remove_absolute(next)

func on_screen(body: Node2D) -> bool:
	if not body.is_visible_in_tree() or (host.curtain.visible and host.curtain.color.a >= 1): return false
	var shape := body.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape and shape.shape:
		var box := shape.get_global_transform_with_canvas() * shape.shape.get_rect()
		return root.get_visible_rect().intersects(box)
	return root.get_visible_rect().has_point(body.get_global_transform_with_canvas().origin)

# Inspect the existing arrays directly. ShootAbility.get_projectiles() prunes its cache.
func projectiles(rows: Array, owner_id: String, objects: Array) -> void:
	for shot in objects:
		if not is_instance_valid(shot) or shot.spent: continue
		var id := str(shot.shot_id) if shot is PlayerProjectile else str(shot.event_id)
		var at: Vector2 = shot.global_position
		rows.append({"owner":owner_id,"id":id,"x":at.x,"y":at.y,"visible":on_screen(shot)})

func sample(action: Dictionary) -> void:
	var s := host.active
	var p := s.player
	var c := s.camera.get_screen_center_position()
	var router := s.controller.router
	var rec := {"t":tick,"room":s.room.room_id,"crossing":host.crossing,"x":p.position.x,"y":p.position.y,
		"vx":p.velocity.x,"vy":p.velocity.y,"ground":p.is_on_floor(),"wall":p.is_on_wall(),
		"hp":s.controller.actor_resources.health.current,"cx":c.x,"cy":c.y,"zoom":s.camera.zoom.x,
		"shots":shots,"damage":damage,"device":router.current_device,"axis":router.axis,"input":action,
		"gold":s.services.ledger().gold,"clear":s.state.has("encounter_P07_clear"),"revision":s.state.revision,
		"wave":0,"active":false,"gates":{},"enemies":{},"time_scale":Engine.time_scale}
	rec.player_visible = on_screen(p)
	rec.carriers = {}
	rec.projectiles = []
	rec.warning_points = []
	for module: String in ["carrier","flock"]:
		var extension := s.get_node_or_null(module.capitalize() + "7")
		if extension and extension.has_method("telemetry"):
			rec[module] = extension.telemetry()
	projectiles(rec.projectiles,"player",s.controller.shoot_ability._projectiles)
	for id: String in s.room.element_runtime.nodes:
		var deck := s.room.element_runtime.nodes[id] as WorldCarrierSurface
		if not deck or not deck.collision_layer: continue
		rec.carriers[id] = {"x":deck.global_position.x,"y":deck.global_position.y,
			"visible":on_screen(deck),"rider":deck.carries_player()}
	for id: String in s.room.enemies:
		var enemy: EnemyActor = s.room.enemies[id]
		var at := enemy.motor.position
		var phase := enemy.presentation_state()
		var seen := not enemy.health.terminal and on_screen(enemy.motor)
		rec.enemies[id] = {"x":at.x,"y":at.y,"hp":enemy.health.current,"dead":enemy.health.terminal,
			"behavior":phase.behavior_id,"state":phase.state,"state_time":phase.state_time,
			"visible":seen,"same_screen":seen and rec.player_visible}
		if enemy.attack_behavior:
			projectiles(rec.projectiles,id,enemy.attack_behavior._projectiles)
	for encounter in s.encounters:
		if encounter.encounter.id != "enc_P07": continue
		rec.wave = encounter.next_wave
		rec.active = encounter.battle_active()
		rec.prompt = encounter.hint.visible
		var arena := encounter.arena
		if arena:
			rec.released = arena.cleared
			rec.warning = arena.remaining
			rec.drop_warning = arena.drop_warning
			for point: Vector2 in arena.warning_points:
				rec.warning_points.append({"x":point.x,"y":point.y,
					"visible":arena.is_visible_in_tree() and root.get_visible_rect().has_point(arena.get_global_transform_with_canvas()*point)})
			for side: String in ["entry_gate","exit_gate"]:
				var gate: WorldElementGate = arena.get(side)
				rec.gates[side] = {"open":gate.active,"layer":gate.body.collision_layer}
	trace.store_line(JSON.stringify(rec))

func survey() -> void:
	paused = true
	RenderingServer.render_loop_enabled = true
	var bounds := FixedWorldProvider.rect(host.active_doc.bounds)
	var raster := Vector2i(3680,1640)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = raster
	for layer: CanvasLayer in shell.find_children("*","CanvasLayer",true,false): layer.hide()
	var camera := Camera2D.new()
	camera.process_mode = Node.PROCESS_MODE_ALWAYS
	host.active.add_child(camera)
	camera.position = bounds.get_center()
	camera.zoom = Vector2.ONE * minf(raster.x/bounds.size.x,raster.y/bounds.size.y)
	camera.make_current()
	camera.force_update_scroll()
	var sky := host.active.get_node_or_null("PassageScenery") as WorldBackdrop
	for i in 4:
		await process_frame
		if sky and sky.panorama: sky.refresh()
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	print("atlas ",image.get_size()," bounds=",bounds," transform=",root.get_canvas_transform())
	failed = image.get_size() != raster or image.save_png(folder.path_join("atlas.png")) != OK
