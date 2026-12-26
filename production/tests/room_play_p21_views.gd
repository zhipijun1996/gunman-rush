extends "res://tests/room_play_host.gd"
## Real keyboard edges through the yard. The touch, save and victory route
## in room_play_p21 checks both perches, failed settlement and the won return.
const View := Stage.YardView

func tap(code: Key) -> void:
	press(code,true)
	await frames(3)
	press(code,false)
	await frames(2)

func verify(study: bool) -> void:
	var s := stage.active
	var fight := s.encounters[0]
	var view := stage.world_view as View
	var boss := fight.boss.encounter as BellstriderEncounter
	var native := boss.motor.get_node("Presentation") as BellstriderPresentation
	check(stage.geometry == study and stage.tide_view == view.study
		and view.study.get_script() == Stage.TIDE_VIEWS.P21 and view.study.is_visible_in_tree() == study
		and view.study.is_physics_processing() and not stage.plane.is_visible_in_tree(),
		"approved moving study without a debug plane")
	check(view.finished == s.room.get_node("PlayScenery") and view.finished.get_script() == Stage.WorldView.FINISHED.P21
		and view.finished.is_visible_in_tree() != study and view.patrol == s.room.get_node("PatrolDawn")
		and view.patrol.is_visible_in_tree() != study,"one landscape and carriage")
	check(native.body.is_visible_in_tree() == study and native.is_visible_in_tree()
		and native.hit_template.is_visible_in_tree() and native.get_node("BellstriderAudio").is_inside_tree()
		and view.arrival.self_modulate.a == float(study),"native hit and sound consumers stay attached")
	check(fight.arena.entry_gate.portcullis.visible == study and fight.arena.exit_gate.portcullis.visible == study
		and view.study.cues.is_visible_in_tree() == study,"same shutter leaves and original cues")
	for part in fight.boss.get_children():
		if part is BossProjectile or part is PlainsBossEffects:
			check(part.visible == study,"switch existing shots and effects")
	check(s.player.get_node("PlayerBody").is_visible_in_tree() and stage.game_hud.hearts.visible
		and stage.game_hud.location.self_modulate.a == float(study or not fight.battle_active()),
		"health and actor retained, location yields to waves")

func _start() -> void:
	_prepare(["P21","d400","view=geometry"])
	verify(true)
	await frames(8)
	var s := stage.active
	var fight := s.encounters[0]
	var boss := fight.boss.encounter as BellstriderEncounter
	var view := stage.world_view as View
	var rig := s.get_node("YardRig") as Stage.Yard.YardRig
	var camera := s.camera
	var player := s.player
	var surfaces := s.room.find_children("*","CollisionObject2D",true,false)
	for layer in [view.finished,view.patrol]:
		check(layer.find_children("*","CollisionObject2D",true,false).is_empty()
			and layer.find_children("*","Timer",true,false).is_empty(),"paint owns no collision or timers")
	await tap(KEY_F6)
	verify(false)
	view.finished.call("_update_layers",FixedWorldProvider.rect(s.active_document.bounds))
	check(camera.is_current() and camera.get_screen_center_position().distance_to(Vector2(1000,350)) < .01
		and camera.zoom.is_equal_approx(Vector2(1.6,1.6)),"atlas keeps the live single screen")
	for target in [867,957]:
		press(KEY_D,true)
		for i in 60:
			await process_frame
			if player.position.x >= target: break
		press(KEY_D,false)
		await frames(30)
	check(player.is_on_floor() and fight.arena.drop_warning > 0 and not rig.folded,"approach by both open decks")
	for mode in [true,false]:
		var warning := fight.arena.drop_warning
		await tap(KEY_F6)
		verify(mode)
		check(fight.arena.drop_warning < warning and not rig.folded,"warning keeps counting")
	await frames(135)
	check(rig.folded and fight.arena.screen_seal.collision_layer == 1 and boss.active,"closed and seated")
	for mode in [true,false]:
		var clock := boss.clock
		await tap(KEY_F6)
		verify(mode)
		check(boss.clock != clock and view == stage.world_view and player == s.player and s.camera == camera
			and s.room.find_children("*","CollisionObject2D",true,false) == surfaces,"same ticking rig and motor")
	var shot: BossProjectile
	for i in 360:
		await process_frame
		for child in fight.boss.get_children():
			if child is BossProjectile and not child.spent:
				shot = child
				break
		if shot: break
	check(shot != null and not shot.visible and shot in view.patrol.shots,"late projectile starts on the selected skin")
	if shot:
		var pad := player.get_node("GamepadAdapter") as GamepadAdapter
		var body := player.get_node("PlayerBody") as UnderworldPlayer
		var router := s.controller.router
		pad.sample_tick(Vector2.ZERO,Vector2(.8,-.6))
		await frames(2)
		var aim := router.aim_direction
		var pose := body.animation_receipt()
		for mode in [true,false]:
			stage.select(mode)
			check(router.current_device == &"gamepad" and router.aim_engaged and router.aim_direction == aim
				and body.is_visible_in_tree() and pose.aim == aim and body.animation_receipt() == pose,
				"live gamepad aim and displayed barrel survive the switch")
		pad.sample_tick(Vector2.ZERO,Vector2.ZERO)
		paused = true
		var held := [boss.rig_pose(),shot.position,shot.lifetime,player.position,s.state.revision]
		for mode in [true,false]:
			await tap(KEY_F6)
			verify(mode)
			check(held == [boss.rig_pose(),shot.position,shot.lifetime,player.position,s.state.revision],
				"paused switch retains the shot, accepted pose and ledger")
		paused = false
	await tap(KEY_F5)
	check(stage.active != s and not is_instance_valid(player) and not is_instance_valid(view.patrol)
		and not is_instance_valid(view.finished) and not is_instance_valid(shot),"retry releases the old visit")
	verify(false)
	check(not stage.active.encounters[0].arena.started and stage.active.encounters[0].boss.encounter.health.current == 200,
		"clean retry without a second encounter")
	print("room_play_p21_views: %d checks, %d failures" % [checks,failures])
	quit(int(failures > 0))
