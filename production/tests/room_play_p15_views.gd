extends "res://tests/room_play_host.gd"
## Climb from the boundary without wall abilities, then walk back through d019.
const Canopy = preload("res://game/room_play/stage/p15.gd")
const Study = preload("res://game/room_play/views/p15.gd")
const Dawn = preload("res://game/room_play/views/spore_dawn/room.gd")
const Crown = preload("res://game/room_play/views/gill_dawn/crown.gd")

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

func verify(grey: bool) -> void:
	var s := stage.active
	var study := stage.return_view as Study
	var art := stage.world_view.finished as Dawn
	check(stage.geometry == grey and stage.world_view.study == study and study.player == s.player
		and study.is_visible_in_tree() == grey and not stage.plane.is_visible_in_tree(),
		"the alternate picture is the original colour study")
	check(s.room.get_node("PlayScenery") == art and art.is_visible_in_tree() != grey
		and art.caps.is_visible_in_tree() != grey,
		"the finished canopy and the study are mutually exclusive")
	check(art.caps.contact.hero == s.player and art.caps.contact.bugs == s.room.enemies.values(),
		"the canopy observes this visit's player and three patrols")
	for piece: CanvasItem in stage.plane.scenery:
		check(not piece.is_visible_in_tree(),"no stock scenery under either picture")
	if grey and paused:
		var offset := (s.player.position-Vector2(950,500))*Vector2(.047,.054)
		check(study.horizon.position.is_equal_approx(offset),"first study frame follows the current player")
	elif paused:
		check(art.previous == art.tick and is_equal_approx(art.caps.sheen.time,art.tick/60.)
			and art.caps.sheen.time == art.caps.drift.time,"gills and spores reveal at the frozen tick")

func snapshot() -> Array:
	var s := stage.active
	var art := stage.world_view.finished as Dawn
	var study := stage.return_view as Study
	var actors := []
	for enemy: EnemyActor in s.room.enemies.values():
		actors.append([enemy,enemy.motor,enemy.motor.position,enemy.health.current,enemy.health.terminal])
	var touches := []
	for hit in art.caps.contact.touches:
		touches.append([hit,hit.point,hit.age,hit.source])
	return [s,s.player,s.player.position,s.player.velocity,s.controller.actor_resources.health.current,
		s.camera,s.camera.get_screen_center_position(),s.camera.zoom,s.camera.zones.zone("canopy").duplicate(true),
		s.find_children("*","CollisionObject2D",true,false),actors,art,art.tick,study,study.time,touches,
		s.state.revision,s.services.ledger().gold,s.services.ledger().drops.duplicate(true)]

func swap_paused(grey: bool) -> void:
	paused = true
	var before := snapshot()
	await tap(KEY_F6)
	verify(grey)
	check(snapshot() == before,"paused switch preserves actors, bodies, camera, clocks and coins")
	paused = false

func atlas() -> void:
	var art := stage.world_view.finished as Dawn
	var follow := art.get_global_transform_with_canvas().affine_inverse()*art.get_viewport_rect()
	var bounds := FixedWorldProvider.rect(stage.active_doc.bounds)
	var before := snapshot()
	art._update_layers(bounds)
	art._update_layers(bounds)
	check(art.view == bounds and art.previous == art.tick and art.caps.sheen.view == bounds
		and art.caps.drift.view == bounds,"full canopy samples the current tick")
	var painted := []
	for layer in art.caps.get_children():
		if layer is Crown and layer.is_visible_in_tree():
			painted.append(layer.global_transform*layer.cap.rim)
	check(painted.size() == 4,"atlas reveals exactly four solid crowns")
	for id in ["wide_cap","east_cap","west_cap","small_cap"]:
		var expected := PackedVector2Array()
		for point in stage.active_doc.entities[id].properties.points:
			expected.append(FixedWorldProvider.point(point))
		check(expected in painted,"the full painted outline follows the collider for "+id)
	art._update_layers(follow)
	check(art.view == follow and art.caps.drift.view == follow and art.caps.sheen.view == follow
		and snapshot() == before,"atlas restores the live follow view")

func passage(destination: String) -> bool:
	for i in 150:
		if stage.active.room.room_id == destination and not stage.crossing: break
		await process_frame
	await frames(3)
	var reached: bool = stage.active.room.room_id == destination and stage.active.state.value.entry == "d019"
	check(reached and not stage.last_error and stage.active.player.is_on_floor(),"d019 to "+destination)
	return reached

func ascent() -> void:
	_prepare(["P15","d225","view=geometry"])
	await frames(8)
	verify(true)
	var s := stage.active
	var art := stage.world_view.finished as Dawn
	var study := stage.return_view as Study
	var grub: EnemyActor = s.room.enemies.turf_grub
	check(art.breath.hero == s.player and art.breath.insects == s.room.enemies.values().map(
		func(actor): return actor.motor),"grass follows the three motors in room coordinates")
	var framing := s.get_children().filter(func(node): return node is Canopy.CanopyFraming)
	check(framing.size() == 1 and framing[0].session == s and framing[0].process_physics_priority == 1200,
		"one original framing adjustment")
	for kind in ["CollisionObject2D","Timer","Camera2D","AudioStreamPlayer","AudioStreamPlayer2D"]:
		check(art.find_children("*",kind,true,false).is_empty(),"art has no "+kind)
	check(not s.controller.traversal.wall_enabled and absf(s.player.position.y+18-928)<1,
		"start on the unassisted lower lip")
	await swap_paused(false)
	atlas()
	await drive([[10,"LJ"],[22,"LF"],[18,""],[14,"RJ"],[34,"RF",-.5,1],[12,""]])
	check(s.player.grounded_contact() and absf(s.player.position.y+18-668)<1,"reach the first stair")
	await swap_paused(true)
	await drive([[26,"RJ"],[13,""],[26,"RJ"],[14,""],[10,"J"],[63,"LF"]])
	await swap_paused(false)
	var contact := art.caps.contact
	check(contact.touches.any(func(hit): return not hit.source and absf(hit.point.y-270)<1 and hit.age>0),
		"the landing on turf kept its real age while hidden")
	await drive([[28,"LF",-1,0]])
	check(grub.health.current == 4,"first shot wounds the turf patrol")
	var tick := art.tick
	await swap_paused(true)
	await drive([[12,"LF",-1,0]])
	check(grub.health.terminal and s.services.ledger().drops.size() == 3 and art.tick > tick,
		"one defeat while the finished picture is hidden")
	await swap_paused(false)
	check(contact.touches.filter(func(hit): return hit.source == grub).size() == 2,
		"one observed impact per shot across the switch")
	await drive([[87,"L"],[12,""]])
	check(s.services.ledger().gold == 3 and s.services.ledger().drops.is_empty() and contact.touches.is_empty(),
		"collect exactly three coins with no stale impacts")
	await drive([[10,"J"],[22,"LF"],[20,""],[7,"J"]])
	for i in 4:
		if stage.crossing: break
		await process_frame
	check(stage.crossing and stage.active == s,"switch as the upper passage is being resolved")
	await tap(KEY_F6)
	if not await passage("P13"): return
	check(not is_instance_valid(art) and not is_instance_valid(study),"both pictures released after ascent")
	check(stage.geometry and stage.return_view.is_visible_in_tree() and not stage.world_view.finished.visible,
		"the same switch selected the village study during the transfer")
	await drive([[20,"L"],[8,""]])
	if not await passage("P15"): return
	verify(true)
	await swap_paused(false)
	await tap(KEY_F5)
	await frames(5)
	verify(false)
	check(stage.active.room.enemies.turf_grub.health.terminal and stage.active.services.ledger().gold == 3
		and stage.active.services.ledger().drops.is_empty() and not stage.active.state.has("W"),
		"re-entry and retry retain the defeat, coins and original abilities")

func _start() -> void:
	RenderingServer.render_loop_enabled = false
	await ascent()
	await stage.active.audio_service.shutdown()
	print("room_play_p15_views: %d checks, %d failures" % [checks,failures])
	quit(int(failures > 0))
