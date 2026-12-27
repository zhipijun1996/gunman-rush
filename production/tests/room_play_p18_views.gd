extends "res://tests/room_play_host.gd"
## Real F6 edges during pickup, a deflection, a travelling wave and a hoist ride.
const Touch = preload("res://tests/plains_touch_driver.gd")
const Study = preload("res://game/room_play/views/p18.gd")
const PULSE := WorldContentSites.INTRO_PULSE
var touch := Touch.new()

func tap(code: Key) -> void:
	press(code,true)
	await frames(2)
	press(code,false)
	await frames(1)

func approach(x: float) -> void:
	touch.move(1)
	for i in 50:
		await process_frame
		if stage.active.player.position.x >= x: break
	touch.move(0)

func verify(grey: bool) -> void:
	var s := stage.active
	var view := stage.world_view as Stage.WorkshopView
	var study := view.study as Study
	var guard := study.hopper.attack_behavior as Stage.Workshop.Sparring
	check(stage.geometry == grey and stage.tide_view == study and study.is_visible_in_tree() == grey
		and study.is_physics_processing() and not stage.plane.is_visible_in_tree(),"one live colour study")
	check(view.finished == s.room.get_node("PlayScenery") and view.finished.is_visible_in_tree() != grey
		and view.finished.get_script() == Stage.WorldView.FINISHED.P18
		and view.instruments == s.room.get_node("DiapasonDawn") and view.instruments.is_visible_in_tree() != grey
		and view.instruments.study == study,"both observers read the same visit")
	check(view.chime == study.bell.motor.get_node("Presentation") and view.chime.visible == grey
		and view.chime.is_processing() and view.lift == study.hoist and view.lift.visible
		and s.room.self_modulate.a == float(grey) and view.lift.self_modulate.a == float(grey)
		and view.lift.collision_layer == 1 and view.lift.shape_node.one_way_collision,
		"native chime, boards and carrier paint only in the original study")
	check(guard.pose.dawn != grey and guard.pose.visible != study.hopper.health.terminal
		and (not guard.pose.art or guard.pose.art.is_visible_in_tree() != grey),"same hopper, including defeat")
	check(s.content_sites.pulse_diaphragm.visible != s.state.has(PULSE)
		and s.content_sites.pulse_diaphragm.position.y == -56,"original diaphragm follows the receipt")

func _start() -> void:
	_prepare(["P18","d401","view=geometry"])
	verify(true)
	await frames(10)
	var s := stage.active
	var view := stage.world_view as Stage.WorkshopView
	var study := view.study as Study
	var camera := s.camera
	var player := s.player
	var actors := s.room.enemies.duplicate()
	var surfaces := s.room.find_children("*","CollisionObject2D",true,false)
	for layer: Node2D in [view.finished,view.instruments]:
		check(layer.find_children("*","CollisionObject2D",true,false).is_empty()
			and layer.find_children("*","Timer",true,false).is_empty(),"no gameplay nodes in the artwork")
	await tap(KEY_F6)
	verify(false)
	var framing := [camera.get_screen_center_position(),camera.zoom,study.clock]
	var follow := view.finished.get_canvas_transform().affine_inverse()*view.finished.get_viewport_rect()
	view.finished.call("_update_layers",FixedWorldProvider.rect(s.active_document.bounds))
	view.finished.call("_update_layers",follow)
	check(framing == [camera.get_screen_center_position(),camera.zoom,study.clock],"atlas cannot move the camera or time")
	press(KEY_D,true)
	await frames(61)
	var label := s.content_sites.hint
	var head := player.get_global_transform_with_canvas() * Rect2(-20,-34,40,37)
	var text := label.get_global_transform_with_canvas() * Rect2(Vector2.ZERO,label.size)
	check(label.is_visible_in_tree() and not text.intersects(head),"native prompt clears the middle step")
	await frames(20)
	press(KEY_D,false)
	await frames(30)
	check(s.content_sites.near(PULSE) and s.content_sites.hint.is_visible_in_tree(),"approach without taking the skill")
	check(not view.review.visible and label.self_modulate.a == 1 and label.text == "↑ / W　共鸣脉冲",
		"keep the native action before pickup")
	await tap(KEY_W)
	var raised := s.acquisition.presentation
	var revision := s.state.revision
	check(paused and is_instance_valid(raised) and s.state.has(PULSE),"one accepted pulse")
	check(raised.caption.text == "获得了共鸣脉冲\n瞄准练习铃，按 Q。","aim at the bell on pickup")
	for grey in [true,false]:
		var elapsed := s.acquisition.elapsed
		await tap(KEY_F6)
		verify(grey)
		check(paused and s.acquisition.presentation == raised and s.acquisition.elapsed > elapsed
			and s.state.revision == revision,"F6 keeps the native acquisition and its clock")
		check(raised.caption.text == "获得了共鸣脉冲\n瞄准%s练习铃，按 Q。" % ("右下" if grey else ""),
			"F6 switches the caption on the same paused presentation")
	if s.acquisition.active: await s.acquisition.finished
	await frames(30)
	check(view.review.is_visible_in_tree() and view.review.text == "↑ / W　查看共鸣脉冲"
		and label.self_modulate.a == 0,"once claimed, up reviews the pulse")
	await tap(KEY_UP)
	var menu := s.content_sites.menu
	var native := s.content_sites.text_for(PULSE)
	for grey in [false,true,false]:
		if stage.geometry != grey: await tap(KEY_F6)
		var expected := native if grey else native.replace("瞄准右下方的练习铃","瞄准练习铃")
		check(paused and menu.visible_panel() and menu.message.text == expected and s.state.revision == revision
			and not s.acquisition.active and view.review.visible != grey and label.self_modulate.a == float(grey),
			"review preserves controls, route, revision and original study")
	await tap(KEY_ESCAPE)
	var pad := player.get_node("GamepadAdapter") as GamepadAdapter
	pad.sample_tick(Vector2.UP,Vector2.ZERO)
	await frames(3)
	check(menu.visible_panel() and menu.message.text.begins_with("瞄准练习铃，按 Y / △。")
		and view.review.text == "左摇杆 ↑　查看共鸣脉冲","gamepad review keeps its bindings")
	await tap(KEY_ESCAPE)
	pad.sample_tick(Vector2.ZERO,Vector2.ZERO)
	touch.attach(s)
	await frames(2)
	check(view.review.is_visible_in_tree() and view.review.text == "左杆 ↑　查看共鸣脉冲",
		"review follows the active touch controls")
	var guard := study.hopper.attack_behavior as Stage.Workshop.Sparring
	var skin := guard.pose.art
	touch.fire(Vector2.RIGHT)
	for i in 15:
		await process_frame
		if not guard.blocked_hits.is_empty(): break
	check(guard.blocked_hits.size() == 1 and study.block_time < .1 and skin.guard_age < .1
		and study.hopper.health.current == 5 and not study.hoist.motion_running,"one deflection on both drawings")
	for grey in [true,false]:
		var age := skin.guard_age
		await tap(KEY_F6)
		verify(grey)
		check(guard.pose.art == skin and skin.guard_age > age,"deflection progresses under F6")
	await frames(60)
	await approach(425)
	await frames(20)
	touch.tap(touch.controls.skill_center)
	await tap(KEY_F6)
	verify(true)
	check(s.controller.shoot_ability.behavior().phase == &"intro_pulse","one touch starts the native charge")
	for i in 45:
		await process_frame
		if study.pulse_hit_id >= 0: break
	var waves := s.controller.shoot_ability.get_projectiles().filter(func(shot): return shot.tide_wave != null)
	check(waves.size() == 1 and waves[0].shot_id == study.pulse_hit_id
		and study.hopper.health.terminal and not study.hoist.motion_running,"recorded wave through the shell before the bell")
	if waves.size() == 1:
		paused = true
		var at := [study.clock,study.pulse_hit_id,waves[0].position,study.hoist.motion_clock,s.state.revision]
		await tap(KEY_F6)
		verify(false)
		check(at == [study.clock,study.pulse_hit_id,waves[0].position,study.hoist.motion_clock,s.state.revision],
			"switching a paused flight cannot advance it")
		paused = false
	await frames(10)
	check(study.hoist.motion_running and study.strike < .25 and view.chime.hit > 0,"same committed bell strike")
	await approach(506)
	touch.jump(true)
	await approach(618)
	touch.jump(false)
	for i in 150:
		await process_frame
		if study.hoist.carries_player() and study.hoist.position.y < 450: break
	check(study.hoist.carries_player(),"jump onto the actual rising carrier")
	for grey in [true,false]:
		var clock := study.hoist.motion_clock
		var height := player.position.y
		await tap(KEY_F6)
		verify(grey)
		check(study.hoist.carries_player() and player.position.y < height and study.hoist.motion_clock > clock
			and stage.active == s and stage.world_view == view
			and player == s.player and s.camera == camera and camera.is_current() and actors == s.room.enemies
			and s.room.find_children("*","CollisionObject2D",true,false) == surfaces,"same hoist, player and actors")
	await tap(KEY_F5)
	await frames(6)
	verify(false)
	check(not is_instance_valid(player) and not is_instance_valid(view.finished) and not is_instance_valid(study)
		and not is_instance_valid(view.instruments) and stage.active.state.has(PULSE)
		and stage.active.room.enemies.hopper_workshop.health.terminal,"retry releases observers without reviving the shell")
	print("room_play_p18_views: %d checks, %d failures" % [checks,failures])
	quit(int(failures > 0))
