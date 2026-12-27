extends "res://tests/room_play_host.gd"
## Ride from the city side, then jump to the pressure bridge. Exercise real
## F6 edges on the board, during the delivery and while the tree is paused.
const Sound := preload("res://game/room_play/views/p09_sound.gd")

func tap(code: Key) -> void:
	press(code,true)
	await frames(2)
	press(code,false)
	await frames(1)

func drive(commands: Array) -> void:
	var input := Replay.new()
	input.commands = commands
	while input.segment < commands.size()-1 or input.remaining:
		input.drive(stage.active.controller.router,stage.active.controller.active)
		await process_frame

func verify(grey: bool) -> void:
	var s := stage.active
	var view := stage.world_view as Stage.QuayView
	var study := stage.approach_view
	check(stage.geometry == grey and view.study == study and study.is_visible_in_tree() == grey
		and not stage.plane.is_visible_in_tree(),"alternate is the approved colour study")
	check(view.finished == s.room.get_node("PlayScenery") and view.finished.get_script() == Stage.WorldView.FINISHED.P09
		and view.finished.is_visible_in_tree() != grey and view.spindle == s.room.get_node("SpindleDawn")
		and view.spindle.is_visible_in_tree() != grey,"both Dawn layers switch together")
	var sound := study.get_node("MillSound") as Sound
	check(s.find_children("MillSound","",true,false) == [sound] and sound.is_physics_processing()
		and sound.drive == study.drive and sound.player == s.player
		and (sound.mill.stream_paused if paused else sound.mill.playing),"mill sound follows the pause state")
	check(study.drive == s.room.element_runtime.nodes["wheel/drive"] and study.drive.carriers.size() == 8
		and view.spindle.drive == study.drive and view.spindle.decks.size() == study.drive.carriers.size()
		and study.feed == s.get_node("Feed") and study.feed.bale == s.room.get_node("Bale")
		and view.spindle.cargo.feed == study.feed and view.spindle.release.feed == study.feed
		and view.spindle.release.study == study and view.spindle.wicket.gate == study.latch
		and study.latch == s.room.get_node("Latch_d008") and not study.latch.arch.visible,
		"observe the live wheel, bale and latch")
	var native := study.drive.carriers + [study.drive,study.feed.plate]
	check(native.all(func(part): return part.visible and part.self_modulate.a == 0),"mask only native paint")

func _start() -> void:
	_prepare(["P09","d220","view=geometry"])
	verify(true)
	await frames(8)
	var s := stage.active
	var view := stage.world_view as Stage.QuayView
	var study := stage.approach_view
	var wheel := study.drive
	var feed := study.feed
	var sound := study.get_node("MillSound") as Sound
	var actors := s.find_children("*","CollisionObject2D",true,false)
	var voices := sound.get_children()
	var playback := sound.mill.get_stream_playback()
	var camera := s.camera
	var player := s.player
	for layer: Node2D in [view.finished,view.spindle]:
		for kind in ["CollisionObject2D","Timer","AudioStreamPlayer","AudioStreamPlayer2D"]:
			check(layer.find_children("*",kind,true,false).is_empty(),"no "+kind+" in Dawn")
	await tap(KEY_F6)
	verify(false)
	var before := [camera.get_screen_center_position(),camera.zoom,wheel.motion_clock,feed.elapsed]
	var follow := view.finished.get_global_transform_with_canvas().affine_inverse()*view.finished.get_viewport_rect()
	view.finished.call("_update_layers",FixedWorldProvider.rect(s.active_document.bounds))
	view.finished.call("_update_layers",follow)
	check(before == [camera.get_screen_center_position(),camera.zoom,wheel.motion_clock,feed.elapsed],
		"atlas and follow redraw preserve framing and time")
	await drive([[208,"L"],[8,""]])
	await frames(posmod(36-roundi(wheel.motion_clock*60),120))
	await drive([[16,"RJ"],[1,"F"],[78,""]])
	var carriers := wheel.carriers.filter(func(deck): return deck.carries_player())
	check(carriers.size() == 1,"mounted one passing board")
	var t := wheel.motion_clock
	# Pause immediately after physics, before the usual idle draw.
	paused = true
	await frames(1)
	check(view.spindle.decks[0].global_position == wheel.carriers[0].global_position
		and wheel.motion_clock == t,"freeze the last physical pose, not the previous draw")
	paused = false
	await tap(KEY_F6)
	verify(true)
	check(carriers.size() == 1 and carriers[0].carries_player() and wheel.motion_clock > t
		and sound.previous > t,"ride and mill clock continue under F6")
	await frames(posmod(73-roundi(wheel.motion_clock*60),120)+120)
	var events := []
	feed.sent.connect(func(): events.append("sent"))
	feed.landed.connect(func(): events.append("landed"))
	feed.delivered.connect(func(): events.append("delivered"))
	await drive([[16,"R"],[112,""],[16,"RJ"],[1,"RF",-1,0],[49,"R"],[1,""]])
	check(events == ["sent"] and feed.plate.committed_outputs().occupied
		and feed.bale.collision_layer == 0,"one real plate press before delivery")
	paused = true
	var frozen := [wheel.motion_clock,feed.elapsed,feed.center,sound.previous,s.state.revision]
	await tap(KEY_F6)
	verify(false)
	check(frozen == [wheel.motion_clock,feed.elapsed,feed.center,sound.previous,s.state.revision]
		and view.spindle.cargo.global_position == feed.center,
		"switching a paused shipment cannot advance its phase")
	for index in wheel.carriers.size():
		check(view.spindle.decks[index].global_position == wheel.carriers[index].global_position,
			"Dawn resumes at the current board position even before the next process callback")
	paused = false
	await frames(42)
	check(events == ["sent","landed"] and study.landed_at > 0 and study.delivered_at < 0
		and feed.bale.collision_layer == 0,"hidden study received the impact without enabling support")
	await tap(KEY_F6)
	verify(true)
	await frames(25)
	await tap(KEY_F6)
	verify(false)
	check(events == ["sent","landed","delivered"] and study.delivered_at > study.landed_at
		and feed.arrived and feed.bale.collision_layer == 1 and view.spindle.cargo.global_position == feed.center,
		"one delivery enables the actual bale")
	check(stage.active == s and s.lifetime.active and s.camera == camera and camera.is_current()
		and s.player == player and stage.world_view == view and stage.approach_view == study
		and sound.get_children() == voices and sound.mill.get_stream_playback() == playback
		and s.find_children("*","CollisionObject2D",true,false) == actors,
		"F6 preserves the visit, camera, player, sound voices and all bodies")
	await tap(KEY_F5)
	await frames(6)
	verify(false)
	check(not is_instance_valid(study) and not is_instance_valid(feed) and not is_instance_valid(sound)
		and not is_instance_valid(view.spindle) and not is_instance_valid(view.finished)
		and stage.approach_view.feed.elapsed < 0 and stage.approach_view.feed.bale.collision_layer == 0,
		"retry releases both pictures and starts one empty feed")
	await stage.active.audio_service.shutdown()
	print("room_play_p09_views: %d checks, %d failures" % [checks,failures])
	quit(int(failures > 0))
