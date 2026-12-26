extends SceneTree
## Stage smoke and route probes. Only the setup of each approach relocates
## the player. Movement, attack, reload and crossing use the live host.
const Host = preload("res://game/room_play/stage/host.gd")
const Replay = preload("res://game/room_play/replay.gd")
var host: Host
var s: OrdinaryRoomSession
var checks := 0
var failures := 0
var outside := ""

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label+" at "+str(s.player.position))

func visit(edge: String) -> void:
	if host: await close()
	host = Host.new()
	host.start_room = "P11"
	host.start_edge = edge
	host.scripted = true
	host.boundary.connect(func(id): outside = id)
	root.add_child(host)
	s = host.active
	if not s:
		push_error("P11 failed to open "+host.last_error)
		quit(1)
		return
	await drive([[6,""]])
	check(s.recovery.entry_verified and s.state.has("gun") and not s.controller.traversal.wall_enabled
		and not s.controller.traversal.double_enabled,"first visit has only the gun")
	check(s.room.enemies.size() == 9 and s.room.has_node("Coin11"),"installed once")
	check(ProjectileField.fields_for(s.controller).size() == 5,"leaves pass ordinary bullets")
	check(s.state.value.entry == edge and not host.active_doc.has("play"),"ordinary stage arrival")

func close() -> void:
	await host.active.audio_service.shutdown()
	host.free()
	await physics_frame

func drive(rows: Array) -> void:
	var input := Replay.new()
	input.commands = rows
	while true:
		input.drive(s.controller.router,true)
		await physics_frame
		if input.segment == rows.size()-1 and not input.remaining: break

func stand(x: float, floor_y: float) -> void:
	s.player.reset_at(Vector2(x,floor_y-18))
	await drive([[4,""]])
	check(grounded(floor_y),"approach "+str(x))

func grounded(y: float) -> bool:
	return s.player.grounded_contact() and absf(s.player.position.y+18-y)<1

func crossing(axis: float, edge: String, destination: String, floor_y: float) -> void:
	var attempts := host.passage_attempts
	s.controller.router.set_source_axis(Replay.SOURCE,axis,true)
	for i in 120:
		await physics_frame
		if host.passage_attempts > attempts and not host.crossing: break
	s = host.active
	check(outside.is_empty() and host.passage_attempts == attempts+1 and not host.crossing
		and host.last_error.is_empty() and s.room.room_id == destination
		and s.state.value.entry == edge and grounded(floor_y),edge+" landing in "+destination)
	check(s.camera.is_current() and s.controller.active and s.state.has("gun"),"live session at "+edge)

func seams() -> void:
	await visit("d013")
	check(grounded(768),"east sill")
	await drive([[48,"D"]])
	check(grounded(768),"east sill cannot drop into the bank")
	host.select(true)
	await crossing(1,"d013","P12",1568)
	await crossing(-1,"d013","P11",768)
	check(s.room.has_node("Coin11"),"coin restored on east return")
	host.select(false)
	await visit("d012")
	check(grounded(518),"west sill")
	await drive([[48,"D"]])
	check(grounded(518),"west sill cannot drop into the bank")
	await crossing(-1,"d012","P10",2018)
	check(s.has_node("P10Rig") and not s.state.has("H"),"mill active without grapple")
	await crossing(1,"d012","P11",518)
	check(s.room.enemies.size() == 9 and s.room.has_node("Coin11"),"herd and coin restored on west return")

func hoppers() -> void:
	await visit("d013")
	await drive([[65,"L"],[25,"LJ"]])
	check(s.room.enemies.hopper_east.motor.position.y < 490,"first jump clears boots")
	await drive([[24,"LJ"]])
	check(grounded(716) and s.player.position.x < 2890,"run under the first hopper")
	await stand(2580,660)
	await drive([[8,"L"],[25,"LJ"]])
	check(s.room.enemies.hopper_field.motor.position.y < 435,"field hopper follows")
	await drive([[30,"LJ"]])
	check(grounded(660) and s.player.position.x < 2320,"cross the field")
	await stand(2360,660)
	await drive([[5,"J"],[30,"JF"],[20,""]])
	check(grounded(491),"downward recoil reaches east frond")
	await stand(340,518)
	await drive([[9,"R"],[34,"RJ"],[5,"R"]])
	check(grounded(469),"gate leaf")
	await drive([[28,"RJ"]])
	check(s.room.enemies.hopper_crown.motor.position.y < 185,"crown jump has full headroom")
	await drive([[22,"RJ"]])
	check(grounded(424) and s.player.position.x > 740,"crown landing")
	check(not host.events.has("hp"),"no contact damage on rolling jumps")

func framed(point: Vector2) -> bool:
	var span := s.camera.get_viewport_rect().size/s.camera.zoom
	return Rect2(s.camera.get_screen_center_position()-span*.5,span).has_point(point)

func verify_rim(id: String) -> void:
	var marker: RoomWaymarker = s.room.recovery_markers[id]
	var revision := s.state.revision
	for geometry in [true,false]:
		host.select(geometry)
		check(s.room.recovery_markers[id] == marker and marker.selected and marker.is_visible_in_tree()
			and marker.self_modulate.a == float(geometry) and s.state.revision == revision,
			"F6 retains the selected return point "+id)

func nest_from_west() -> void:
	await visit("d012")
	await stand(1150,549)
	await drive([[30,"R"]])
	check(s.recovery.selected.get("id") == "west_rim" and framed(Vector2(1416,830)),
		"west approach sees the low pair and registers its rim")
	verify_rim("west_rim")
	await drive([[56,"R"]])
	check(host.terrain_return != null and s.controller.actor_resources.health.current == 4,
		"running off the west leaf reaches the narrow spike bed")
	await drive([[40,""]])
	check(grounded(610) and absf(s.player.position.x-1240)<1 and not host.crossing,
		"west spike returns to the rim")
	await stand(1350,718)
	await drive([[2,"RJ"]])
	var bugs := s.room.enemies
	check(bugs.hopper_west_leaf.attack_behavior.state == &"telegraph"
		and bugs.hopper_west_pit.attack_behavior.state == &"telegraph"
		and bugs.hopper_west_core.attack_behavior.state == &"idle","only the west pair crouch")
	await drive([[41,"RJ"],[20,""]])
	check(grounded(782) and s.player.position.x > 1535 and absf(bugs.hopper_west_leaf.motor.position.y-702)<1,
		"jump the narrow bed while a hopper takes the vacated leaf")
	await drive([[13,"J"],[21,"RJ"]])
	check(bugs.hopper_west_core.motor.position.y < 610 and bugs.hopper_east_core.motor.position.y < 610,
		"the central pair answer the next jump")
	await drive([[26,"J"],[12,""]])
	check(grounded(782) and absf(s.player.position.x-1627)<2 and s.controller.actor_resources.health.current == 4,
		"stand between the two guards without another hit")

func nest_from_east() -> void:
	await visit("d013")
	await stand(2095,610)
	await drive([[48,""]])
	check(s.recovery.selected.get("id") == "east_rim" and framed(Vector2(1986,744)),
		"east rim shows the step guard")
	verify_rim("east_rim")
	await drive([[47,"LJ"],[21,"L"]])
	check(framed(Vector2(1720,974)) and framed(Vector2(1674,782)),"both the spikes and core in view")
	await drive([[20,"LJ"],[50,""]])
	var bugs := s.room.enemies
	check(grounded(782) and absf(s.player.position.x-1713)<2 and not host.events.has("hp"),
		"east leaf to core, clear of the guard")
	check(absf(bugs.hopper_east_leaf.motor.position.y-846)<1 and bugs.hopper_east_core.motor.position.y>764,
		"the leaf passes sight but the solid core blocks it")
	await drive([[10,"R"],[90,""]])
	check(grounded(610) and absf(s.player.position.x-2100)<1 and not host.crossing
		and s.controller.actor_resources.health.current == 4,"deep bed returns to the east rim")
	check(s.services.ledger().gold == 0,"coin detour optional")
	await deflections(bugs.hopper_east_core)

func deflections(guard: EnemyActor) -> void:
	# Cast real rounds beside the core so the player can stay at the rim.
	# The first deflection is full length. Later ones stop short of thorns.
	for i in 3:
		var bullet := PlayerProjectile.new()
		bullet.owner_body = s.player
		bullet.owner_controller = s.controller
		bullet.owner_id = s.player.get_instance_id()
		bullet.session_id = s.controller.session_id
		bullet.direction = Vector2.RIGHT
		bullet.damage = s.player.tuning.projectile_damage
		bullet.shot_id = 101+i
		bullet.position = guard.motor.position-Vector2(36,0)
		s.add_child(bullet)
		bullet.advance(.04)
		await drive([[12,""]])
		check(guard.attack_behavior.state == &"attack" and guard.health.current == 5,"deflect ground round")
		await drive([[38,""]])
		var target := Vector2(1702 if i == 0 else 1706,766)
		check(guard.motor.position.distance_to(target)<1,"deflection keeps both feet clear of thorns")

func nest_pocket() -> void:
	await visit("d013")
	# Approach the guard on foot. Its full knockback must leave space to
	# recover before the next step could put the player on the spike bed.
	await stand(2061,610)
	await drive([[39,""],[28,"LJ"],[27,"L"],[23,""]])
	check(grounded(974),"coin pocket can be entered from the open side")
	await drive([[12,"R"],[70,""]])
	check(grounded(974) and s.player.position.x > 1796 and s.controller.actor_resources.health.current == 4,
		"walking into the pocket guard costs only one heart")

func run() -> void:
	await seams()
	await hoppers()
	await nest_from_west()
	await nest_from_east()
	await nest_pocket()
	await close()
	print("P11 ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
