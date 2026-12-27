extends "res://tests/room_play_host.gd"
## Both brushes must follow the same attack, including F6 between physics ticks.
const Plumes = preload("res://game/room_play/views/plumes.gd")

func painters() -> Array:
	return stage.active.room.get_children().filter(func(node): return node is Plumes or node is Plumes.Finch)

func verify(formal: bool) -> void:
	var s := stage.active
	check(s.room.get_node("PlayScenery").visible == formal and s.room.get_node("PlayGeometry").visible != formal,
		"terrace backdrop selection")
	var actors := []
	var beds := 0
	for layer in painters():
		check(layer.visible and layer.dawn == formal,"all live layers follow F6")
		if layer is Plumes:
			beds += 1
			check(layer.hero == s.player and layer.z_index == -4,"reeds observe this player below the birds")
		else:
			actors.append(layer.attack.actor)
			check(layer.z_index == -2 and layer.attack.chime.get_connections().size() == 1,"one chime per bird")
	check(beds == 1 and actors == s.room.enemies.values(),"one field and one skin per active bird")

func snapshot() -> Array:
	var s := stage.active
	return [s, s.player, s.player.position, s.camera, s.camera.get_screen_center_position(),
		s.room.get_meta("tick"), s.enemy_snapshot(), s.state.revision, painters()]

func swap_paused(formal: bool) -> void:
	paused = true
	await frames(2)
	var before := snapshot()
	var painted := {}
	for layer in painters():
		layer.draw.connect(func(): painted[layer] = layer.dawn, CONNECT_ONE_SHOT)
	press(KEY_F6,true)
	await frames(2)
	press(KEY_F6,false)
	await frames(1)
	verify(formal)
	check(painted.size() == 3 and painted.values().all(func(on): return on == formal),"paused F6 redraws all three layers")
	if formal:
		var scenery := stage.active.room.get_node("PlayScenery") as Plumes.Dawn
		var t := float(stage.active.room.get_meta("tick"))/60.
		var view := scenery.get_canvas_transform().affine_inverse()*scenery.get_viewport_rect()
		check(scenery.vista.clock == t and scenery.air.clock == t and scenery.vista.view == view
			and scenery.air.view == view,"reveal restores this camera and tick on the paused terrace")
	check(snapshot() == before,"F6 preserves the visit, camera and flight clock")
	paused = false

func check_crossing() -> void:
	# Crossing d002 holds the actor while the room already has a clock.
	if not _launch("P02","d002"): return
	await frames(5)
	press(KEY_D,true)
	for i in 120:
		if stage.active.room.room_id == "P03" and not stage.crossing: break
		await process_frame
	press(KEY_D,false)
	await frames(20)
	var s := stage.active
	if s.room.room_id != "P03":
		check(false,"cross d002 into the terraces")
		return
	var west: EnemyActor = s.room.enemies.west
	var bird: Plumes.Finch
	for layer in painters():
		if layer is Plumes.Finch and layer.attack.actor == west: bird = layer
	if not bird:
		check(false,"missing live finch after crossing")
		return
	var flight := bird.attack
	var input := Replay.new()
	input.commands = [[92,"R"],[33,"RJ"],[5,"L"],[33,"LJ"],[56,""]]
	var ages := []
	while input.segment < input.commands.size()-1 or input.remaining:
		input.drive(s.controller.router,s.controller.active)
		await process_frame
		if flight.state == &"strike": break
		if flight.state != &"ready": continue
		ages.append(bird.paint_tick()-flight.since)
		if ages.size() == 1:
			_toggle()
			check(bird.paint_tick() == s.room.get_meta("tick") and bird.paint_tick() > flight.tick,
				"the study retains the original room clock across d002")
			_toggle()
	check(ages == range(int(flight.tuning.warning_frames)) and flight.state == &"strike",
		"the painted warning starts at zero and ends on the last frame before strike")
	var target := west.damageable
	check(target.receive_damage({"event_id":"west_hit","amount":2,"source_faction":&"player",
		"target_actor_id":target.actor_id,"target_epoch":target.damage_epoch,"hit_direction":Vector2.RIGHT})
		and s.policy.resolve_batch().size() == 1,"one accepted hit")
	check(west.health.terminal and bird.paint_tick() == flight.hit,"fatal impact starts on its accepted frame")
	await frames(20)
	check(bird.paint_tick()-flight.hit == 20,"hit rays survive the stopped flight")
	await frames(1)
	check(bird.paint_tick()-flight.hit == 21,"hit rays expire after 21 frames")

func _start() -> void:
	_prepare(["P03","d002"])
	verify(true)
	await frames(5)
	var west: EnemyActor = stage.active.room.enemies.west
	var input := Replay.new()
	input.commands = [[83,"R"],[33,"RJ"],[5,"L"],[33,"LJ"],[6,""]]
	while input.segment < input.commands.size()-1 or input.remaining:
		var controller := stage.active.controller
		input.drive(controller.router,controller.active)
		await process_frame
	check(west.attack_behavior.state == &"ready","the first climb starts the west warning")
	await swap_paused(false)
	await frames(20)
	check(west.attack_behavior.state == &"strike","the same warning completes in the study")
	await swap_paused(true)
	_toggle()
	if not _launch("P03","d017"): return
	verify(false)
	await frames(5)
	check(not is_instance_valid(west),"retired actors released on re-entry")
	await swap_paused(true)
	await check_crossing()
	print("room_play_p03_views: %d checks, %d failures" % [checks,failures])
	quit(int(failures > 0))
