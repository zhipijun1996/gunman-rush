extends "res://tests/room_play_host.gd"
## Exercise both drawings on the same charge, drop and camera path.
const Fork = preload("res://game/room_play/stage/p13.gd")
const Study = preload("res://game/room_play/views/p13.gd")
const Dawn = preload("res://game/room_play/views/loam_dawn/room.gd")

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

func verify(study_selected: bool) -> void:
	var s := stage.active
	var study := stage.return_view as Study
	var art := stage.world_view.finished as Dawn
	check(stage.geometry == study_selected and stage.world_view.study == study and study.player == s.player
		and study.is_visible_in_tree() == study_selected and not stage.plane.is_visible_in_tree(),
		"F6 selects the original fork study without generic geometry")
	check(s.room.get_node("PlayScenery") == art and art.is_visible_in_tree() != study_selected
		and art.works.contact.hero == s.player and art.works.contact.patrols == s.room.enemies.values(),
		"the new scenery observes the player, the scout and both grubs")
	for piece: CanvasItem in stage.plane.scenery:
		check(not piece.is_visible_in_tree(),"stock terrain stays hidden")
	if study_selected:
		var offset := (clampf(s.player.position.x,400,1350)-875)*.16
		check(is_equal_approx(study.horizon.position.x,offset) and study.time == study.farm.time,
			"first study frame shows the present horizon and sails")
	elif paused:
		check(art.previous == art.tick,"reveal redraws at the paused tick")

func snapshot() -> Array:
	var s := stage.active
	var art := stage.world_view.finished as Dawn
	var study := stage.return_view as Study
	var actors := []
	for enemy: EnemyActor in s.room.enemies.values():
		actors.append([enemy,enemy.motor,enemy.motor.position,enemy.health.current,enemy.health.terminal])
	return [s,s.player,s.player.position,s.player.velocity,s.controller.actor_resources.health.current,
		s.camera,s.camera.get_screen_center_position(),s.camera.zoom,s.camera.zones.zone("basket").duplicate(true),
		s.find_children("*","CollisionObject2D",true,false),actors,art,art.tick,study,study.time,
		art.works.contact.trails.duplicate(true),art.works.contact.impact_age,
		s.state.revision,s.services.ledger().gold,s.services.ledger().drops.duplicate(true)]

func swap_paused(study_selected: bool) -> void:
	paused = true
	var before := snapshot()
	await tap(KEY_F6)
	verify(study_selected)
	check(snapshot() == before,"paused F6 preserves actors, bodies, camera, clocks and ledger")
	paused = false

func cross(code: Key, destination: String) -> void:
	press(code,true)
	for i in 180:
		await process_frame
		if stage.active.room.room_id == destination and not stage.crossing: break
	press(code,false)
	await frames(3)
	check(stage.active.room.room_id == destination and stage.active.state.value.entry == "d018"
		and not stage.last_error and stage.active.player.is_on_floor(),"walk d018 to "+destination)

func atlas() -> void:
	var art := stage.world_view.finished as Dawn
	var follow := art.get_global_transform_with_canvas().affine_inverse()*art.get_viewport_rect()
	var bounds := FixedWorldProvider.rect(stage.active_doc.bounds)
	var before := snapshot()
	art._update_layers(bounds)
	art._update_layers(bounds)
	check(art.view == bounds and art.previous == art.tick and art.works.mill.is_visible_in_tree()
		and art.works.linen.is_visible_in_tree() and is_equal_approx(art.works.mill.time,art.tick/60.),
		"atlas reveals the sails and laundry even from the far bank")
	var rim := FixedWorldProvider.point(stage.active_doc.entities.basket.properties.points.front())
	check(art.works.basket.is_visible_in_tree() and art.works.basket.global_position == rim
		and art.works.sheave.is_visible_in_tree(),"the fixed basket matches its real top-left corner")
	art._update_layers(follow)
	check(art.view == follow and snapshot() == before,"the full-height draw leaves the live visit intact")

func _start() -> void:
	RenderingServer.render_loop_enabled = false
	_prepare(["P13","d018","W"])
	await frames(8)
	verify(false)
	var s := stage.active
	var art := stage.world_view.finished as Dawn
	var study := stage.return_view as Study
	var scout: EnemyActor = s.room.enemies.turning_scout
	var framing := s.get_children().filter(func(node): return node is Fork.BasketFraming)
	check(framing.size() == 1 and framing[0].session == s and framing[0].process_physics_priority == 1200,
		"one original basket camera adjustment")
	for kind in ["CollisionObject2D","Timer","Camera2D","AudioStreamPlayer","AudioStreamPlayer2D"]:
		check(art.find_children("*",kind,true,false).is_empty(),"art has no "+kind)
	atlas()
	await drive([[32,"L"],[26,"LF",-1,0],[13,"LF",-1,0]])
	check(scout.health.current == 4 and scout.attack_behavior.state == &"attack","two hits during the charge")
	check(art.works.contact.trails.any(func(row): return row.get("actor") == scout),
		"impact observes the actual wounded scout")
	var tick := art.tick
	await swap_paused(true)
	await drive([[13,"L"],[10,"LF",-1,0]])
	check(scout.health.terminal and s.services.ledger().drops.size() == 1 and art.tick > tick,
		"the study records one defeat while the hidden scenery keeps time")
	await swap_paused(false)
	await drive([[52,"L"]])
	check(s.services.ledger().gold == 5 and s.services.ledger().drops.is_empty()
		and art.works.contact.trails.is_empty(),"one five-coin pickup, no lingering or repeated impact")
	await cross(KEY_D,"P14")
	check(not is_instance_valid(art) and not is_instance_valid(study),"both pictures released on leaving")
	await tap(KEY_F6)
	await cross(KEY_A,"P13")
	verify(true)
	await swap_paused(false)
	await tap(KEY_F5)
	await frames(5)
	verify(false)
	check(stage.active.room.enemies.turning_scout.health.terminal and stage.active.state.has("W")
		and stage.active.services.ledger().gold == 5 and stage.active.services.ledger().drops.is_empty(),
		"re-entry and retry retain the defeat and pickup")
	carry.W = false
	options.view = "geometry"
	if not _launch("P13","d018"): return
	await frames(8)
	verify(true)
	await drive([[60,"L"]])
	check(stage.active.controller.actor_resources.health.current == 4,"a live scout charge still hurts")
	await swap_paused(false)
	if not _launch("P13","d018"): return
	await frames(8)
	await drive([[52,"L"],[26,"LJ"],[119,"L"]])
	s = stage.active
	check(s.player.position.x > 792 and s.camera.get_screen_center_position().y+225 > 925,
		"the camera reveals the basket before leaving the bank")
	await swap_paused(true)
	await drive([[43,"L"],[12,""]])
	check(s.player.grounded_contact() and absf(s.player.position.y+18-893)<1,"study lands on the same rim")
	await swap_paused(false)
	art = stage.world_view.finished
	check(art.works.basket.is_visible_in_tree() and art.works.sheave.is_visible_in_tree(),
		"reveal on the rim restores the basket and pulley together")
	var contact := art.works.contact
	check(absf(contact.last_impact.y-893)<1 and contact.impact_age > 0 and contact.impact_age < 1
		and art.works.ties.age == contact.impact_age,"basket response keeps the real landing time across F6")
	options.view = "geometry"
	if not _launch("P13","d019"): return
	await frames(8)
	verify(true)
	await swap_paused(false)
	art = stage.world_view.finished
	check(stage.active.player.grounded_contact() and absf(stage.active.player.position.y+18-2060)<1
		and not stage.active.state.has("W") and art.works.contact.impact_weight == 0,
		"unassisted entry on the lower sill does not shake the basket")
	atlas()
	check(not art.works.mill.is_visible_in_tree() and not art.works.linen.is_visible_in_tree()
		and not art.works.basket.is_visible_in_tree() and not art.works.sheave.is_visible_in_tree(),
		"after the atlas only the lower shaft is in view")
	await stage.active.audio_service.shutdown()
	print("room_play_p13_views: %d checks, %d failures" % [checks,failures])
	quit(int(failures > 0))
