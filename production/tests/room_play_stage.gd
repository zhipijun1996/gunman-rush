extends "res://tests/room_play_host.gd"
## --headless --fixed-fps 60. Drive the normal keyboard path on both sides
## of d006. The image switch must never be a new room or a new lifetime.

func _check_stage(id: String) -> void:
	var active := stage.active
	check(active.room.room_id == id,"Wrong stage at "+id)
	check(stage.storage == null and active.state.storage is OrdinaryRoomSession.RoomMemory,"Unexpected profile")
	check(active.controller.shoot_ability.enabled,"Fresh room missing sidearm")
	check(active.get_node_or_null("PlainsSound") != null,"Missing audio")
	var life := active.lifetime
	var player := active.player
	var camera := active.camera
	var plane := stage.plane
	_check_surfaces()
	var art := active.get_node("Plains06/MorningTide" if id == "P06" else "Slate7")
	var original := stage.geometry
	var before := stage.tick
	for toggle in [not original,original]:
		press(KEY_F6,true)
		await frames(4)
		press(KEY_F6,false)
		await frames(2)
		check(stage.geometry == toggle and plane.visible == toggle,"F6 edge")
		check(plane.scenery.size() == 3,"Expected sky and both ground layers")
		for piece: CanvasItem in plane.scenery:
			check(piece.visible != toggle,"Wrong scenery visibility")
		check(stage.active == active and life.active and active.player == player,"F6 replaced actor or room")
		check(active.camera == camera and art.is_visible_in_tree(),"F6 detached camera or assembly")
		if id == "P06":
			check(art.stage.visible and art.wind.visible,"Lost bells, basket or particles")
		else:
			check(art.get_node("Beasts").visible and art.get_node("Deck").visible,"Lost threats or machinery")
			check(art.east_action.is_inside_tree() and art.east_winch.is_inside_tree(),"Lost east exit")
	check(stage.tick > before,"Clock stalled")

func _check_surfaces() -> void:
	var plane := stage.plane
	var ground := plane._ground_bodies()
	var live := plane._live_bodies()
	check(not ground.is_empty() and not live.is_empty(),"Expected fixed and live shapes")
	for body in live:
		check(body not in ground and live.count(body) == 1,"Duplicate support "+str(body.get_path()))
	var crossing := stage.active.get_node_or_null("Plains06")
	if crossing:
		for body in crossing.find_children("*","StaticBody2D",true,false):
			check(body in live,"Missing ferry, dock or latch")
	for part in stage.active.room.element_runtime.nodes.values():
		if part is WorldCarrierSurface:
			check(part in live,"Missing moving platform")
		elif part is WorldElementGate:
			check(part.body in live,"Missing shutter")

func _check_loaded_deck() -> void:
	# Enter from the west and let the first wave weight depress the deck
	# after the background has already been drawn at its original height.
	if not _launch("P07","d006"): return
	var plane := stage.plane
	var ground := plane._ground_bodies()
	var center: WorldCarrierSurface = stage.active.room.element_runtime.nodes.middle
	var top := center.global_position.y
	press(KEY_D,true)
	await frames(23)
	press(KEY_SPACE,true)
	await frames(38)
	press(KEY_SPACE,false)
	await frames(12)
	press(KEY_SPACE,true)
	await frames(8)
	press(KEY_SPACE,false)
	await frames(125)
	press(KEY_D,false)
	for frame in 160:
		await process_frame
		if center.global_position.y - top > 40.0: break
	check(center.global_position.y - top > 40.0,"The first wave did not load the platform")
	check(plane.visible and center not in ground and center not in plane._ground_bodies(),
		"Moving platform was baked into terrain")
	check(plane._live_bodies().count(center) == 1,"Expected exactly one moving platform contour")

func _cross(code: Key, id: String) -> void:
	var life := stage.active.lifetime
	press(code,true)
	for frame in 240:
		await process_frame
		if stage.active.room.room_id == id and not stage.crossing: break
	press(code,false)
	await frames(3)
	check(not life.active and stage.active.room.room_id == id,"Failed real d006 crossing")
	check(stage.last_error.is_empty() and stage.active.player.is_on_floor(),"Arrival unstable")
	check(stage.geometry and stage.plane.visible,"Lost geometry across door")

func _start() -> void:
	_prepare(["P06","d006"])
	await frames(6)
	await _check_stage("P06")
	press(KEY_F6,true)
	await frames(2)
	press(KEY_F6,false)
	await frames(2)
	await _cross(KEY_D,"P07")
	await _check_stage("P07")
	await _cross(KEY_A,"P06")
	var old := stage.active.lifetime
	press(KEY_F5,true)
	await frames(3)
	press(KEY_F5,false)
	await frames(4)
	check(not old.active and stage.active.lifetime.active and stage.geometry,"F5 did not retry in same view")
	await _check_loaded_deck()
	print("room_play_stage: %d checks, %d failures" % [checks,failures])
	quit(int(failures > 0))
