extends "res://tests/room_play_host.gd"
## Exercise the live keyboard edge. The touch route covers rest, death,
## phase changes, the spring's pickup and return visits without a guardian.
const Crest = Stage.CrestView

func tap(code: Key) -> void:
	press(code,true)
	await frames(3)
	press(code,false)
	await frames(2)

func verify(geometry: bool) -> void:
	var s := stage.active
	var view := stage.world_view as Crest
	var fight := s.encounters[0]
	var boss := fight.boss.encounter as WindkeeperPressureEncounter
	var native := boss.motor.get_node("Presentation") as WindkeeperPressurePresentation
	var beds := boss.get_children().filter(func(n): return n is Crest.Bed)
	check(s.room.room_id == "P22" and stage.geometry == geometry and view != null,"court selector")
	check(stage.plane == view.study and view.study.is_visible_in_tree() == geometry
		and view.finished.is_visible_in_tree() != geometry and view.finished == s.room.get_node("PlayScenery")
		and view.finished.get_script() == Stage.WorldView.FINISHED.P22,"one summit")
	check(s.room.self_modulate.a == float(geometry) and not stage.plane.scenery.is_empty() and stage.plane.scenery.keys().all(
		func(piece): return not piece.is_visible_in_tree()),"old background and platform paint stay hidden")
	check(view.keeper == boss.motor.get_node("KeeperDawn") and view.keeper.is_visible_in_tree() != geometry
		and native.body.is_visible_in_tree() == geometry and native.is_visible_in_tree(),"one guardian skin")
	check(beds.size() == 1 and beds[0].visible == geometry and beds[0].is_physics_processing()
		and native.hit_template.is_inside_tree() and boss.motor.get_node("Audio").encounter == boss,
		"one live thorn bed and original event consumers")
	var winds := s.room.get_children().filter(func(n): return n is WorldEnvironmentZone)
	check(winds.size() == 1 and winds[0].is_physics_processing() and winds[0].visible == geometry,
		"one active crosswind")
	check(fight.arena.entry_gate.portcullis.visible == geometry and fight.arena.exit_gate.portcullis.visible == geometry,
		"same pair of shutters")
	check(fight.hint == view.challenge and view.callout.z_index == (0 if geometry else 40)
		and s.player.get_node("PlayerBody").is_visible_in_tree(),"same player and native challenge prompt")
	var hud := stage.game_hud
	check(hud.location.self_modulate.a == float(geometry or not fight.battle_active())
		and hud.hearts.visible and hud.map_card.visible and hud.health_text.visible,
		"only the location paint recedes during a formal challenge")
	check(s.content_sites.positions.keys() == [Crest.CourtLabels.SPRING]
		and s.content_sites.hint.get_parent().visible == geometry,
		"only the locked spring uses this prompt")

func _start() -> void:
	_prepare(["P22","d595","H","view=geometry"])
	verify(true)
	await frames(8)
	var s := stage.active
	var view := stage.world_view as Crest
	var fight := s.encounters[0]
	var boss := fight.boss.encounter as WindkeeperPressureEncounter
	var actor := view.keeper
	var scenery := view.finished
	var camera := s.camera
	var player := s.player
	var hp := boss.health
	var solids := s.room.find_children("*","CollisionObject2D",true,false)
	var revision := s.state.revision
	for layer: Node2D in [actor,scenery]:
		check(layer.find_children("*","CollisionObject2D",true,false).is_empty()
			and layer.find_children("*","Timer",true,false).is_empty(),"art owns no collision or timers")
	await tap(KEY_F6)
	verify(false)
	var center := camera.get_screen_center_position()
	var zoom := camera.zoom
	scenery.call("_update_layers",FixedWorldProvider.rect(s.active_document.bounds))
	check(camera.is_current() and camera.get_screen_center_position() == center and camera.zoom == zoom,
		"atlas leaves fixed whole-room camera in place")
	press(KEY_A,true)
	await frames(37)
	press(KEY_A,false)
	await frames(8)
	check(fight.hint.is_visible_in_tree() and player.is_on_floor() and fight.awaiting_challenge
		and not fight.battle_active() and absf(player.position.x-408) < 12,"stand at the rear leg without auto-accept")
	for geometry in [true,false]:
		await tap(KEY_F6)
		verify(geometry)
		var prompt := fight.hint.get_global_rect()
		var anchor := fight.position + fight.start_offset
		var aligned := prompt.get_center().x - anchor.x
		check(fight.hint.is_visible_in_tree() and not fight.hint.text.is_empty() and not boss.active,
			"readable live prompt remains eligible")
		if geometry:
			check(absf(aligned) < 1 and prompt.position.y == anchor.y-68,"original hint in study")
		else:
			check(absf(aligned) < 30 and prompt.end.y <= boss.motor.position.y-187,
				"challenge hint stays above the mantle and takeoff")
	await tap(KEY_W)
	check(fight.arena.drop_warning > 0 and not fight.hint.visible and not fight.arena.sealed,"optional warning")
	for geometry in [true,false]:
		var warning := fight.arena.drop_warning
		await tap(KEY_F6)
		verify(geometry)
		check(fight.arena.drop_warning < warning and fight.arena.drop_warning > 0
			and fight.arena.screen_seal.collision_layer == 0,"warning continues with an open exit")
	await frames(148)
	check(boss.active and fight.arena.sealed and fight.arena.screen_seal.collision_layer == 1,
		"native shutters seated and boss active")
	for geometry in [true,false]:
		var age := boss._fight_age
		await tap(KEY_F6)
		verify(geometry)
		check(boss._fight_age > age and stage.active == s and s.camera == camera and camera.is_current()
			and player == s.player and boss.health == hp and fight.boss.encounter == boss and revision == s.state.revision,
			"same ticking encounter, camera, controller and ledger")
		check(stage.world_view.finished == scenery and view.keeper == actor
			and s.room.find_children("*","CollisionObject2D",true,false) == solids,"no rebuilt view, bodies or areas")
	paused = true
	var held := [boss.rig_pose(),boss._fight_age,s.player.position,boss.health.current]
	for geometry in [true,false]:
		await tap(KEY_F6)
		verify(geometry)
		check(held == [boss.rig_pose(),boss._fight_age,s.player.position,boss.health.current],
			"F6 under pause keeps accepted pose")
	paused = false
	if not _launch("P10","d595"): return
	await frames(5)
	check(not is_instance_valid(actor) and not is_instance_valid(scenery)
		and stage.world_view.finished.get_script() == Stage.WorldView.FINISHED.P10,"court released in mill")
	print("room_play_p22_views: %d checks, %d failures" % [checks,failures])
	quit(int(failures > 0))
