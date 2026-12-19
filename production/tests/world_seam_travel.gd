extends SceneTree
## Follow every registered edge in both directions; reload a real slot at both kinds of doorway.
var checks := 0
var failures := 0
var host: WorldGameHost
var slot := PlayableWorldSave.new()
var seen := {}

func _initialize() -> void: run.call_deferred()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL seam ", message)

func ticks(count: int) -> void:
	for i in count: await physics_frame

func boot() -> bool:
	host = WorldGameHost.new()
	host.storage = slot
	root.add_child(host)
	await ticks(8)
	check(host.active != null, "open real world " + host.last_error)
	return host.active != null

func stop_host() -> void:
	# A failed crossing can leave a respawn in flight. Its original audio
	# service is freed on arrival, which would strand a coroutine awaiting it.
	for frame in 360:
		if not host.crossing: break
		await physics_frame
	check(not host.crossing, "host finished its transition before teardown")
	if not host.crossing and host.active != null:
		await host.active.audio_service.shutdown()
	host.free()
	await ticks(3)

func reopen(id: String, edge: String) -> void:
	var before := FileAccess.get_file_as_bytes(slot.path)
	await stop_host()
	if not await boot(): return
	var gate: Dictionary = host.active_doc.exits[edge]
	check(host.active.room.room_id == id and host.active.state.value.entry == edge
		and host.active.player.position.distance_to(FixedWorldProvider.point(gate.spawn)) < 2
		and host.active.player.is_on_floor(), "load precise standing entrance "+id+"/"+edge)
	check(before == FileAccess.get_file_as_bytes(slot.path), "loading a doorway is read-only")

func cross_with_held_aim() -> void:
	var source := host.active
	var fingers := preload("res://tests/plains_touch_driver.gd").new()
	fingers.attach(source)
	var right: Vector2 = fingers.controls.right_center
	fingers.finger(fingers.AIM,right,true)
	fingers.drag(fingers.AIM,right+Vector2.UP*fingers.controls.radius)
	fingers.move(1)
	for frame in 120:
		await physics_frame
		if host.crossing: break
	check(host.crossing and not source.controller.active, "touch movement starts the crossing and locks the old controller")
	for frame in 150:
		await physics_frame
		if not host.crossing: break
	if host.active.room.room_id != "P03": return
	var destination := host.active
	destination.touch_controls.set_enabled(true)
	var shots: Array[int] = []
	destination.controller.shoot_ability.shot_fired.connect(func(_aim: Vector2, packet: int): shots.append(packet))
	var feet := destination.player.position
	fingers.lift(fingers.AIM)
	fingers.lift(fingers.MOVE)
	await ticks(5)
	check(shots.is_empty() and destination.player.position.distance_to(feet)<1, "releasing the old fingers after arrival cannot fire or walk in the ravine")
	fingers.attach(destination)
	fingers.move(1)
	fingers.jump(true)
	await ticks(6)
	check(destination.player.position.y<feet.y-8 and destination.player.position.x>feet.x+2,"fresh simultaneous walk and jump work immediately after arrival")
	fingers.jump(false)
	fingers.move(0)
	fingers.fire(Vector2.UP)
	await ticks(50)
	check(shots.size()==1 and destination.player.is_on_floor(), "only a fresh aim release fires the gun and the player lands in the new room")

func west_wall_stops_player() -> void:
	var session := host.active
	var body := session.player
	var hull := (body.get_node("CollisionShape2D").shape as RectangleShape2D).size
	var door_x := float(host.active_doc.exits.d003.point[0])
	# This strip used to look like another door below the road. Check physical
	# rock inside the room, where an out-of-bounds blocker cannot help.
	var space := body.get_world_2d().direct_space_state
	var query := PhysicsPointQueryParameters2D.new()
	query.collision_mask = 1
	var road: Array = host.active_doc.entities.west_road.properties.points
	var tread: Array = host.active_doc.entities.hay_road_overlook.properties.points
	var road_top := float(road[0][1])
	var lower_top := float(tread[0][1])
	for phase: float in [.2,.5,.8]:
		query.position = Vector2(door_x+hull.x,lerpf(road_top,lower_top,phase))
		check(not space.intersect_point(query,1).is_empty(),"solid rock fills the former west-side daylight at "+str(query.position))
	# Start on the real lower overlook. Sweep the player hull from rest, then
	# approach on foot and compare its stop with that collision face.
	var start := Vector2(float(tread[0][0])+hull.x*2,lower_top-hull.y*.5)
	body.reset_at(start-Vector2.DOWN*3)
	for frame in 60:
		await physics_frame
		if body.is_on_floor() and body.contacts_current: break
	check(body.is_on_floor(),"the lower west approach starts with both feet on the actual overlook")
	var impact := KinematicCollision2D.new()
	var motion := Vector2(door_x-body.position.x,0)
	var blocked := body.test_move(body.global_transform,motion,impact)
	check(blocked and impact.get_collider().name=="Polygon_west_road", "the first obstruction from the lower overlook is the actual west road rock")
	if not blocked: return
	# The v43 overlook ends across an updraft. Exercise the blocked opening
	# below the road in descent; a character on this face is airborne.
	var stop_x := body.position.x+impact.get_travel().x
	body.reset_at(Vector2(stop_x+hull.x*.4,start.y))
	session.controller.router.set_move_axis(-1)
	var met_rock := false
	for frame in 16:
		await physics_frame
		if host.active != session: break
		for contact in body.get_slide_collision_count():
			var slide := body.get_slide_collision(contact)
			# Compare with the face hit by the hull sweep. An undercut can
			# block westward travel along an oblique rock face.
			if slide.get_collider() == impact.get_collider() and slide.get_normal().dot(impact.get_normal()) > .99:
				met_rock = true
		if met_rock: break
	host.active.controller.router.set_move_axis(0)
	check(host.active==session and met_rock and absf(body.position.x-stop_x)<hull.x*.5 and body.position.y>road_top+hull.y*.5,"the falling player meets the surveyed west rock below the road and remains in P03")

func walk_through_side_door(side: float) -> void:
	var source := host.active
	source.controller.router.set_move_axis(side)
	for frame in 180:
		await physics_frame
		if host.active != source and not host.crossing: break
	host.active.controller.router.set_move_axis(0)

func travel(edge: String, destination: String) -> bool:
	var session := host.active
	var source: String = session.room.room_id
	if not host.active_doc.exits.has(edge):
		check(false,source+" has no route to "+destination+" through "+edge)
		return false
	var gate: Dictionary = host.active_doc.exits[edge]
	var center := FixedWorldProvider.point(gate.point)
	var normal := FixedWorldProvider.point(gate.direction)
	var direction := host.catalog.physical_passage(source,edge)
	check(direction.ok and direction.destination == destination and direction.direction == normal, source+"/"+edge+" follows world topology")
	check(WorldPassage.crossed(gate,center-normal*2,center+normal*2) and not WorldPassage.crossed(gate,center+normal*2,center-normal*2), "oriented player crossing "+source+"/"+edge)
	var off_axis := center
	if normal.x == 0: off_axis.x = float(gate.span[1])+1
	else: off_axis.y = float(gate.span[1])+1
	check(not WorldPassage.crossed(gate,off_axis-normal*2,off_axis+normal*2), "outside opening cannot cross "+edge)
	if source == "P03" and edge == "d003": await west_wall_stops_player()
	if (source=="P02" and edge=="d002") or normal.y != 0 or edge in ["d003","d004","d222"]:
		# This suite starts each approach at its surveyed standing pad. Only
		# player input, gravity and the shipping host can cross these seams.
		session.player.reset_at(FixedWorldProvider.point(gate.spawn))
		await ticks(5)
		if edge=="d002":
			await cross_with_held_aim()
		elif source == "P06" and edge == "d005":
			await preload("m5_host_grate.gd").descend(host)
		elif normal.y != 0:
			var towards_shaft := signf(center.x-session.player.position.x)
			if normal.y < 0:
				session.controller.router.request_action(&"jump")
			else:
				session.controller.router.set_move_axis(towards_shaft)
			for frame in 180:
				await physics_frame
				if host.active != session and not host.crossing: break
				if host.active == session and normal.y > 0 and (center.x-session.player.position.x)*towards_shaft<=1:
					session.controller.router.set_move_axis(0)
			host.active.controller.router.set_move_axis(0)
			host.active.controller.router.request_action(&"jump_release")
		else:
			await walk_through_side_door(normal.x)
	else:
		# transfer consumes the crossing position, not the inbound standing pad.
		session.player.reset_at(center)
		await host.transfer(edge,destination)
	await ticks(8)
	if host.active.room.room_id != destination:
		check(false,source+"/"+edge+" -> "+destination+" "+host.last_error)
		return false
	seen[source+"/"+edge] = true
	var payload: Dictionary = slot.load_profile().payload
	check(payload.room == destination and payload.entry == edge and source in payload.explored and destination in payload.explored, "save visited rooms with exact entrance "+destination+"/"+edge)
	check(host.active.player.is_on_floor() and not host.crossing and host.active.controller.active, "restore control on landing "+destination+"/"+edge)
	return true

func old_road_branches() -> void:
	if not await travel("d004","P05"): return
	for branch: Array in [["d222","F01"],["d005","P06"]]:
		if not await travel(branch[0],branch[1]): return
		await reopen(branch[1],branch[0])
		if not await travel(branch[0],"P05"): return
	if not await travel("d004","P04"): return
	var flag := "discover_p04_old_road_niche"
	var site: Dictionary = host.active_doc.sites[flag]
	host.active.player.reset_at(FixedWorldProvider.point(site.at))
	await ticks(8)
	check(host.active.state.has(flag),"the old road reveals its niche before descent")
	if await travel("d010","P17"): await travel("d010","P04")

func run() -> void:
	slot.configure_world("user://world_seams_%d.json"%OS.get_process_id(),false,"seams")
	if not await boot():
		quit(1)
		return
	check(await preload("res://tests/plains_start_input.gd").take_ground_gun(host),"complete the waking input handoff and acquire the gun before testing held aim")
	await host.transfer("d223","F08")
	check(host.active.room.room_id=="P01" and not host.active.state.has("forest_slope_return_open"),"a new player cannot open the forest latch from the plains")
	# Start independently on the forest-side fixture to exercise its genuine, one-way latch.
	host.enter_room("F08","")
	await ticks(12)
	host.active.player.reset_at(FixedWorldProvider.point(host.active_doc.sites.d223.at))
	await ticks(3)
	host.active.controller.router.request_action(&"interact")
	await ticks(8)
	check(host.active.state.has("forest_slope_return_open"),"operate the actual latch inside F08")
	for step: Array in [["d223","P01"],["d223","F08"],["d223","P01"],["d001","P02"],["d002","P03"],["d003","P04"],["d003","P03"],["d017","P13"],["d017","P03"],["d002","P02"]]:
		if not await travel(step[0],step[1]): break
		if step[1] == "P04": await old_road_branches()
		if step[1] == "P13": await reopen("P13","d017")
	if host.active.room.room_id == "P02":
		var site: Dictionary = host.active_doc.sites.discover_p02_low_slope
		host.active.player.reset_at(FixedWorldProvider.point(site.at))
		await ticks(6)
		check(host.active.state.has("discover_p02_low_slope"),"reach the source reveal before using the grassy opening")
		for step: Array in [["d009","P16"],["d009","P02"],["d330","P19"],["d331","P20"],["d331","P19"],["d330","P02"],["d001","P01"]]:
			if not await travel(step[0],step[1]): break
			if step[1] == "P02": await reopen("P02",step[0])
	check(seen.size()==24,"visited every direction of twelve seams")
	await stop_host()
	for suffix: String in ["",".backup",".tmp",".corrupt"]: DirAccess.remove_absolute(slot.path+suffix)
	print("WORLD SEAM TRAVEL checks=",checks," failures=",failures)
	quit(1 if failures else 0)
