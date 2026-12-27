extends "res://tests/room_play_host.gd"
## Real F6 edges between shots, before pickup and on both sides of d018.
const Freight = preload("res://game/room_play/views/glean_dawn/room.gd")
const Study = preload("res://game/room_play/views/p14.gd")

func tap(code: Key) -> void:
	press(code,true)
	await frames(2)
	press(code,false)
	await frames(1)

func drive(commands: Array) -> void:
	var input := Replay.new()
	input.commands = commands
	while input.segment < commands.size()-1 or input.remaining:
		var controller := stage.active.controller
		input.drive(controller.router,controller.active)
		await process_frame

func verify(grey: bool, access: bool) -> void:
	var s := stage.active
	var art := stage.world_view.finished as Freight
	var study := stage.return_view as Study
	check(stage.geometry == grey and study == stage.world_view.study and study.player == s.player
		and study.is_visible_in_tree() == grey and not stage.plane.is_visible_in_tree(),
		"alternate view uses the original coloured quay")
	check(s.room.get_node("PlayScenery") == art and art.is_visible_in_tree() != grey
		and art.freight_open == access and s.state.has("W") == access,"one landscape with real gate access")
	for piece: CanvasItem in stage.plane.scenery:
		check(not piece.is_visible_in_tree(),"no underlying terrain or stock scenery")
	if grey:
		var offset := (clampf(s.player.position.x,400,1100)-750)*.19
		check(is_equal_approx(study.horizon.position.x,offset),"study immediately follows the current player")
	elif paused:
		check(art.previous == art.tick,"first visible drawing uses the frozen pose")

func cross(code: Key, destination: String) -> void:
	press(code,true)
	for i in 120:
		await process_frame
		if stage.active.room.room_id == destination and not stage.crossing: break
	press(code,false)
	await frames(3)
	check(stage.active.room.room_id == destination and stage.active.state.value.entry == "d018"
		and not stage.last_error and stage.active.player.is_on_floor(),"walk d018 to "+destination)

func _start() -> void:
	_prepare(["P14","d221","W"])
	await frames(8)
	verify(false,true)
	var s := stage.active
	var study := stage.return_view as Study
	var art := stage.world_view.finished as Freight
	var camera := s.camera
	var actors := s.room.enemies.duplicate()
	var wheels := art.wheels
	check(wheels.soil.patrols == [actors.grass_grub,actors.bank_grub],
		"shadows and chaff observe both original patrols")
	for kind in ["CollisionObject2D","Timer","Camera2D","AudioStreamPlayer","AudioStreamPlayer2D"]:
		check(art.find_children("*",kind,true,false).is_empty(),"art has no "+kind)
	var follow := art.get_global_transform_with_canvas().affine_inverse()*art.get_viewport_rect()
	var bounds := FixedWorldProvider.rect(s.active_document.bounds)
	var before := [camera.get_screen_center_position(),camera.zoom,art.tick,study.time,s.state.revision]
	art._update_layers(bounds)
	art._update_layers(bounds)
	check(art.view == bounds and wheels.works.is_visible_in_tree() and wheels.mill.is_visible_in_tree()
		and is_equal_approx(wheels.mill.clock,art.tick/60.),"atlas samples both rotors at the current time")
	art._update_layers(follow)
	check(art.view == follow and before ==
		[camera.get_screen_center_position(),camera.zoom,art.tick,study.time,s.state.revision],
		"atlas preserves camera, clocks and ledger")
	await drive([[90,"L"],[26,"LJ"],[34,"L"],[29,"LF",-1,0]])
	check(actors.grass_grub.health.current == 4,"first shot wounded the live patrol")
	paused = true
	var frozen := [art.tick,study.time,s.player.position,actors.grass_grub.motor.position,s.state.revision]
	await tap(KEY_F6)
	verify(true,true)
	check(frozen == [art.tick,study.time,s.player.position,actors.grass_grub.motor.position,s.state.revision],
		"paused F6 preserves the hit, both clocks and player")
	paused = false
	await drive([[9,"LF",-1,0]])
	check(actors.grass_grub.health.terminal and s.services.ledger().drops.size() == 3
		and art.tick > frozen[0],"one defeat in the study while hidden scenery keeps time")
	paused = true
	var bodies := s.find_children("*","CollisionObject2D",true,false)
	var drops: Dictionary = s.services.ledger().drops.duplicate(true)
	var chaff := wheels.soil.kicks.duplicate(true)
	await tap(KEY_F6)
	verify(false,true)
	check(chaff.size() == 1 and chaff[0].age > 0 and chaff == wheels.soil.kicks
		and is_equal_approx(wheels.works.face.rotation,.28+art.tick/60.*.065),
		"paused reveal samples the current gear angle and the remaining hit effect")
	check(stage.active == s and s.camera == camera and camera.is_current() and s.room.enemies == actors
		and art == stage.world_view.finished and study == stage.return_view
		and s.find_children("*","CollisionObject2D",true,false) == bodies and s.services.ledger().drops == drops,
		"switching with uncollected drops retains the whole visit")
	paused = false
	await drive([[46,"L"]])
	check(s.services.ledger().gold == 3 and s.services.ledger().drops.is_empty()
		and wheels.soil.kicks.is_empty(),"one pickup per coin and no repeated impact")
	await tap(KEY_F5)
	await frames(5)
	verify(false,true)
	check(not is_instance_valid(art) and not is_instance_valid(study)
		and stage.active.room.enemies.grass_grub.health.terminal and stage.active.services.ledger().gold == 3,
		"retry releases both pictures and keeps the committed defeat")
	var exits := []
	stage.boundary.connect(func(edge: String): exits.append(edge))
	press(KEY_D,true)
	await frames(36)
	press(KEY_D,false)
	check(stopped and exits == ["d221"] and stage.active.room.room_id == "P14"
		and not stage.has_room("G05"),"earned gate still stops at the trial boundary")
	await tap(KEY_F6)
	verify(true,true)
	carry.W = false
	options.view = "geometry"
	if not _launch("P14","d018"): return
	verify(true,false)
	await frames(5)
	art = stage.world_view.finished
	await cross(KEY_A,"P13")
	check(not is_instance_valid(art) and stage.geometry and stage.return_view.get_script() == Stage.RETURN_VIEWS.P13,
		"left the freight scene behind")
	await tap(KEY_F6)
	check(not stage.geometry and not stage.plane.visible,"neighbour uses its own default view")
	await cross(KEY_D,"P14")
	verify(false,false)
	await stage.active.audio_service.shutdown()
	print("room_play_p14_views: %d checks, %d failures" % [checks,failures])
	quit(int(failures > 0))
