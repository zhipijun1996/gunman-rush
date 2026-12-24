extends "res://tests/plains_p08.gd"
## Ordinary world physics and touch on the isolated street. No campaign edits.
const Stage = preload("res://game/room_play/stage/host.gd")
const Town = preload("res://game/room_play/stage/p08.gd")

func run() -> void:
	var stage := Stage.new()
	stage.start_room = "P08"
	stage.start_edge = "d007"
	host = stage
	host.room_changed.connect(rebind)
	root.add_child(host)
	await ticks(10)
	if host.active == null:
		printerr("P08 startup: ",host.last_error)
		quit(1)
		return
	await check_source()
	await tour()
	await stop_host()
	print("P08 layout checks=",checks," failures=",failures)
	quit(1 if failures else 0)

func check_source() -> void:
	var source := WorldRoomDocument.read(host.catalog.room_document("P08").path)
	var doc := Town.build(source)
	verify(doc == host.active_doc and doc.exits == source.exits and not doc.has("play"),"same world source and surveyed mouths")
	verify(WorldBuildingRooms.validate(doc).is_empty() and WorldContentRoomBridge.prepare(doc,host.catalog).ok,"ordinary buildings and catalog")
	var made := WorldRoomDocument.instantiate(doc)
	if not verify(made.has("room"),"instantiate ordinary document"): return
	made.room.free()
	for id: String in doc.exits:
		var gate: Dictionary = doc.exits[id]
		var error := await WorldPassage.validate_landing(host,doc,gate,FixedWorldProvider.point(gate.point),host.active.player)
		verify(error.is_empty(),"landing "+id+" "+error)

func tour() -> void:
	var s := host.active
	var lift := s.room.element_runtime.nodes.observation_lift as WorldMovingPlatform
	var shutter := s.get_node("CourtyardShutter") as StaticBody2D
	if not verify(not lift.motion_running and shutter.collision_layer == 1,"both routes initially closed"): return
	if not verify(await walk(800) and await stand(850) and s.content_sites.choices() == ["town_arrival"],"Mira introduction alone"): return
	if not verify(await walk(891) and await stand(850) and s.content_sites.choices() == ["npc20_town"],"separate shop"): return
	if not verify(await walk(1005) and await jump(1005,782),"board the stationary hoist"): return
	touch.interact()
	await ticks(30)
	if not verify(lift.carries_player() and lift.dock_progress == 0 and not s.state.has("town_arrival"),"no ride before talking"): return
	if not verify(await walk(735) and await stand(850),"cross the green grate"): return
	await descend()
	await ticks(36)
	print("drop ",s.player.position)
	if not verify(await walk(851) and await stand(1022),"walk down to bench level"): return
	if not verify(await walk(620) and await stand(1022) and s.content_sites.choices().is_empty(),"walk under the bridge to the bench"): return
	if not verify(await walk(1000) and await stand(1128),"reach courtyard"): return
	await descend()
	print("shutter ",s.player.position)
	if not verify(await stand(1128),"sealed cellar"): return
	if not verify(await walk(914) and await jump(891,1077),"first terrace"): return
	if not verify(await jump(851,1022),"upper terrace"): return
	print("upper ",s.player.position)
	if not verify(await enter_stair(775) and await walk(656) and await stand(850),"climb back up"): return
	if not verify(await walk(800) and await use_site("town_arrival") and lift.motion_running,"recognition unlocks the hoist"): return
	if not verify(await walk(1005) and await jump(1005,782) and await use_observation_lift(),"ride to the north gallery"): return
	# Isolate the recall controls at the surveyed northern spawn. The
	# offset-preserving crossing itself belongs to the separate seam route.
	lift.reset_motion()
	s.player.reset_at(FixedWorldProvider.point(host.active_doc.exits.d016.spawn))
	await ticks(12)
	if not verify(await stand(54) and lift.dock_progress == 0,"north arrival with an empty shaft"): return
	touch.interact()
	await ticks(150)
	if not verify(lift.dock_progress == 1,"upper call retrieves the empty car"): return
	if not verify(await walk(766) and await stand(850),"drop back to street"): return
	if not verify(await walk(1071) and await stand(850),"reach lower call"): return
	touch.interact()
	await ticks(150)
	if not verify(lift.dock_progress == 0,"lower dock retrieves the car"): return
	if not verify(await gain("heart_inspected") and shutter.collision_layer == 0,"inspection fixture opens cellar"): return
	if not verify(await walk(735) and await stand(850),"return to stair"): return
	await descend()
	await ticks(36)
	if not verify(await walk(1000) and await stand(1128),"reach open cellar"): return
	await descend()
	await ticks(30)
	print("well ",s.player.position)
	for landing: Vector2 in [Vector2(1104,1267),Vector2(918,1448),Vector2(1084,1659)]:
		if not verify(await walk(landing.x) and await stand(landing.y),"descend to "+str(landing)): return
	for landing: Vector3 in [Vector3(1015,918,1448),Vector3(975,1104,1267),Vector3(1037,913,1128)]:
		if not verify(await enter_stair(landing.x) and await walk(landing.y) and await stand(landing.z),"ascend to "+str(landing)): return
