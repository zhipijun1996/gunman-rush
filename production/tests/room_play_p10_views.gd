extends "res://tests/room_play_host.gd"
## Live keyboard, shared camera, loaded counterweight and a round trip through d012.
const Fittings = preload("res://game/room_play/views/weigh_rig/fittings.gd")

func tap(code: Key) -> void:
	press(code,true)
	await frames(3)
	press(code,false)
	await frames(2)

func verify(geometry: bool) -> void:
	var s := stage.active
	var view := stage.world_view
	var study := stage.mill_view
	check(s.room.room_id == "P10" and stage.geometry == geometry and not stage.plane,"mill selector")
	check(study == view.study and study.is_visible_in_tree() == geometry
		and study.ink.is_visible_in_tree() == geometry,"original study and motion")
	check(view.finished == s.room.get_node("PlayScenery") and view.finished.is_visible_in_tree() != geometry
		and view.finished.get_script() == Stage.WorldView.FINISHED.P10,"shaft landscape")
	check(study.motion == s.room.get_node("MillMotion") and study.motion.is_visible_in_tree() != geometry
		and study.motion.z_index < 0,"one set of rig artwork below the actor")
	check(s.get_children().filter(func(n): return n is Stage.Mill).size() == 1
		and s.get_node("P10Rig") == study.rig and study.rig.is_physics_processing()
		and not study.rig.drive.is_physics_processing(),"one live brake")
	for layer: CanvasItem in [s.get_node_or_null("PassageScenery"),s.room.get_node_or_null("TerrainComposer")]:
		if layer: check(not layer.is_visible_in_tree(),"native background suppressed")
	var nodes := s.room.element_runtime.nodes.values()
	check(nodes.filter(func(n): return n is GrappleAnchor).size() == 5
		and nodes.filter(func(n): return n is WorldCounterweight).size() == 1
		and nodes.filter(func(n): return n is WorldElementGear).size() == 2,"one set of mechanisms")
	for node in nodes:
		if node is WorldCounterweight or node is WorldMovingPlatform or node is WorldElementGear or node is GrappleAnchor:
			check(node.modulate.a == 0,"no native art over the custom view")

func cross_door(key: Key, destination: String) -> void:
	var life := stage.active.lifetime
	press(key,true)
	for i in 160:
		await process_frame
		if stage.active.room.room_id == destination and not stage.crossing: break
	press(key,false)
	await frames(3)
	check(not life.active and stage.active.room.room_id == destination and not stage.last_error
		and stage.active.player.is_on_floor() and stage.active.camera.is_current(),"d012 to "+destination)

func claim_buckle() -> void:
	# Isolate the west bank. The full approach is covered by the first-visit replay.
	var s := stage.active
	var skins := stage.mill_view.motion.get_children().filter(func(n): return n is Fittings)
	check(skins.size() == 1,"one buckle and hook observer")
	if skins.size() != 1: return
	var trim := skins[0] as Fittings
	s.player.reset_at(Vector2(Stage.Mill.PRIZE.x,1980-18))
	await frames(6)
	check(stage.mill_view.prize_visible,"unclaimed buckle on the west bank")
	var capacity := s.services.capacity()
	await tap(KEY_W)
	var held := s.acquisition.presentation
	var revision := s.state.revision
	check(paused and s.acquisition.active and is_instance_valid(held)
		and stage.mill_view.rig.claimed and s.services.capacity() == capacity+1,"one accepted buckle")
	await frames(24)
	for geometry in [true,false]:
		var elapsed := s.acquisition.elapsed
		await tap(KEY_F6)
		verify(geometry)
		check(paused and held.progress >= .15 and not stage.mill_view.prize_visible,
			"only the raised buckle while the study clock is paused")
		check(trim.handing_off and trim.acquisition == s.acquisition
			and s.acquisition.presentation == held and s.acquisition.elapsed > elapsed
			and s.state.revision == revision,"F6 retained the original acquisition clock and receipt")
	await tap(KEY_F6)
	if s.acquisition.active: await s.acquisition.finished
	await frames(3)
	check(stage.geometry and stage.mill_view.pickup < .195 and not stage.mill_view.prize_visible,
		"the study resumes with a fading light and no second buckle")
	await frames(36)
	check(not paused and not s.acquisition.active and not trim.handing_off and stage.mill_view.claimed
		and not s.content_sites.near(Stage.Mill.REWARD) and s.services.capacity() == capacity+1,
		"one pickup after the presentation")

func _start() -> void:
	_prepare(["P10","d012"])
	verify(false)
	await frames(6)
	var s := stage.active
	var study := stage.mill_view
	var rig := s.get_node("P10Rig") as Stage.Mill
	var motion := study.motion
	var landscape := stage.world_view.finished
	var camera := s.camera
	var player := s.player
	var actors := s.room.element_runtime.nodes.duplicate()
	for layer: Node2D in [landscape,motion]:
		check(layer.find_children("*","CollisionObject2D",true,false).is_empty(),"visuals own no collision")
	var center := camera.get_screen_center_position()
	var zoom := camera.zoom
	var follow := landscape.get_canvas_transform().affine_inverse()*landscape.get_viewport_rect()
	landscape.call("_update_layers",FixedWorldProvider.rect(s.active_document.bounds))
	landscape.call("_update_layers",follow)
	check(camera.get_screen_center_position() == center and camera.zoom == zoom,"atlas preserves camera")

	press(KEY_A,true)
	await frames(154)
	press(KEY_A,false)
	await frames(38)
	check(rig.rider == 1 and rig.d > 0 and rig.d < 150 and study.hint >= 0,"first ride without H")
	var revision := s.state.revision
	for geometry in [true,false]:
		var stroke := rig.d
		var lower := rig.lower
		var hint := study.hint
		await tap(KEY_F6)
		verify(geometry)
		check(stage.active == s and s.player == player and s.camera == camera and camera.is_current()
			and s.state.revision == revision,"F6 kept the visit, camera and ledger")
		check(study == stage.mill_view and motion == study.motion and landscape == stage.world_view.finished
			and rig == study.rig and s.room.element_runtime.nodes == actors,"F6 reused both pictures and all actors")
		check(rig.rider == 1 and rig.d > stroke and rig.lower != lower and study.hint > hint
			and absf(player.position.y+18-2100-rig.d) < 1,"ride, hammer and shared cue clock continued")

	paused = true
	var stopped_at := [rig.d,rig.upper,rig.lower,player.position,study.age,study.hint]
	for geometry in [true,false]:
		await tap(KEY_F6)
		verify(geometry)
		check([rig.d,rig.upper,rig.lower,player.position,study.age,study.hint] == stopped_at,
			"switching in pause does not advance the machinery or cues")
	paused = false

	options.view = "geometry"
	if not _launch("P10","d012"): return
	verify(true)
	await frames(5)
	check(not is_instance_valid(study) and not is_instance_valid(motion) and not is_instance_valid(landscape),
		"previous view released")
	var fresh := stage.mill_view.motion
	await tap(KEY_F6)
	verify(false)
	check(stage.mill_view.motion == fresh,"first switch reuses prepared motion")
	await tap(KEY_F6)
	await cross_door(KEY_D,"P11")
	check(not stage.mill_view and not is_instance_valid(fresh) and stage.geometry
		and stage.world_view.study.is_visible_in_tree(),"no mill in the nest")
	await cross_door(KEY_A,"P10")
	verify(true)
	await tap(KEY_F6)
	verify(false)
	await claim_buckle()
	print("room_play_p10_views: %d checks, %d failures" % [checks,failures])
	quit(int(failures > 0))
