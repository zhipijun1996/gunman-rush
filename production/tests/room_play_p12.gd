extends "res://tests/room_play_world_parts.gd"
## Probes place a body at an approach. Only ordinary router inputs move it
## through the measured part. Continuous inputs live under tools/room_play/p12.
const Replay = preload("res://game/room_play/replay.gd")
const CROWN := Visit.Parts.CROWN
var outside := ""

func approach(at: Vector2, commands: Array) -> Dictionary:
	s.player.reset_at(at)
	var input := Replay.new()
	input.commands = commands
	var result := {"top":at.y,"kick":false,"grip":false,"restored":false}
	while true:
		input.drive(s.controller.router,true)
		await physics_frame
		result.top = minf(result.top,s.player.position.y)
		var state := s.controller.traversal.state
		if state == &"wall_kick": result.kick = true
		if state == &"wall_attach":
			result.grip = true
			if s.controller.action_resources.shot_charges > 0: result.restored = true
		if input.segment == commands.size()-1 and not input.remaining: break
	print("  ",at," -> ",s.player.position," ",result)
	return result

func vista() -> void:
	await approach(Vector2(1398,1660),[[4,"R"]])
	check(not s.player.grounded_contact() and is_equal_approx(s.camera.zoom.x,1.6),"keep landing in ordinary view until grounded")
	host.select(true)
	await frames(109)
	host.select(false)
	s.controller.router.set_source_axis(Replay.SOURCE,0,true)
	var middle := s.camera.get_screen_center_position()
	var view := s.camera.get_viewport_rect().size / s.camera.zoom
	var top := middle.y - view.y*.5
	var floor_margin := (top+view.y-1740)*s.camera.zoom.y
	check(s.player.grounded_contact() and top<850 and floor_margin>75 and s.camera.zoom.x>.66,"see beam and bell with deck in view before door")
	print("  Vista ",middle," zoom ",s.camera.zoom.x," top ",top," feet ",floor_margin)
	s.controller.router.set_source_axis(Replay.SOURCE,-1,true)
	await frames(130)
	s.controller.router.set_source_axis(Replay.SOURCE,0,true)
	check(s.player.grounded_contact() and s.camera.zoom.x>1.28,"reverse restores follow before lip")

func edges() -> void:
	await open("P12","bottom","town")
	check(s.recovery.entry_verified and s.state.has("town_arrival") and s.player.position.distance_to(Vector2(1126,2226))<1,"town landing")
	check(not s.controller.traversal.wall_enabled and not s.controller.traversal.double_enabled,"first visit")
	check(s.room.enemies.minute_wing.definition.aerial and s.content_enemy_gold.minute_wing==20,"flying sentry profile")
	var swing: WorldElementGear = s.room.element_runtime.nodes.pendulum
	var pos := swing.hazard.wheel.global_position
	await frames(15)
	check(pos.distance_to(swing.hazard.wheel.global_position)>8 and absf(pos.distance_to(swing.global_position)-187)<.1,"moving arc")
	await vista()
	host.boundary.connect(func(edge): outside = edge)
	await approach(Vector2(1060,2170),[[20,""]])
	check(outside=="" and s.player.grounded_contact() and absf(s.player.position.y-2226)<1,"east lip")
	await approach(Vector2(895,2080),[[20,""]])
	check(outside=="" and s.player.grounded_contact() and absf(s.player.position.y-2170)<1,"west lip")
	# The throat now leads into a native ordinary session, not a compact visit.
	s.player.reset_at(Vector2(996,2225))
	await frames(100)
	var town := host.active
	check(outside=="" and not host.crossing and host.last_error.is_empty() and town.room.room_id=="P08"
		and town.state.value.entry=="d016" and town.player.is_on_floor() and absf(town.player.position.y-54)<1,"d016 return")
	await town.audio_service.shutdown()
	host.free()
	host = null
	await physics_frame
	await open("P12","left","ring")
	check(s.recovery.entry_verified and s.player.position.distance_to(Vector2(48,1550))<1,"ring landing")
	outside = ""
	host.boundary.connect(func(edge): outside = edge)
	await approach(Vector2(60,1318),[[7,"LF",1,0]])
	check(outside=="" and absf(s.player.position.x-12)<1,"d013 upper jamb")
	await stand(Vector2(48,1550))
	host.select(true)
	if await cross_ring(-1,"d013","P11",750):
		var meadow := host.active.get_node("Meadow") as CanvasItem
		check(not host.active_doc.has("play") and host.plane.is_visible_in_tree()
			and meadow.is_visible_in_tree() and meadow.z_index > host.plane.z_index,
			"d013 retains the live meadow above the geometry layer")
		if await mill_trip() and await cross_ring(1,"d013","P12",1550):
			check(host.active_doc.has("play") and host.active.room.get_node("PlayGeometry").visible,
				"d013 restores the compact room in geometry view")
	# A failed crossing may leave an ordinary session, not a Visit.
	await host.active.audio_service.shutdown()
	host.free()
	host = null
	await physics_frame

func mill_trip() -> bool:
	# Only place the actor on the approaches. Walk, fall and jump through the gates.
	host.active.player.reset_at(Vector2(48,500))
	await frames(4)
	if not await cross_ring(-1,"d012","P10",2000): return false
	# An ordinary gun-only slot still cannot take d595, even with a
	# supplied approach on the crown and a full upward recoil.
	var mill := host.active
	var attempts := host.passage_attempts
	# Break the long fixture move at the lower landing so its swept
	# path does not cross the east eave spikes on the way to the crown.
	mill.player.reset_at(Vector2(850,2927))
	await frames(4)
	mill.player.reset_at(Vector2(490,170))
	await frames(4)
	var input := Replay.new()
	input.commands = [[19,"J"],[65,"F",0,1]]
	while input.segment < input.commands.size()-1 or input.remaining:
		input.drive(host.active.controller.router,host.active.controller.active)
		await physics_frame
	var refused: bool = host.has_room("P22") and host.active == mill and host.passage_attempts == attempts+1 \
		and not host.crossing and outside.is_empty() and host.last_error == "passage_requirements_unmet" \
		and mill.controller.active and not mill.state.has("H") and "P22" not in mill.state.value.explored \
		and mill.player.is_on_floor() and mill.player.position.distance_to(Vector2(490,170)) < 1
	check(refused,"d595 rolls the tower visitor back to the playable crown without H")
	if not refused: return false
	host.active.player.reset_at(Vector2(850,2999))
	host.active.player.normal_velocity = Vector2.DOWN*650
	if not await cross_ring(0,"d014","P06",82): return false
	host.active.controller.router.request_action(&"jump")
	if not await cross_ring(0,"d014","P10",2927): return false
	host.active.player.reset_at(Vector2(1352,2000))
	await frames(4)
	if not await cross_ring(1,"d012","P11",500): return false
	host.active.player.reset_at(Vector2(3352,750))
	await frames(4)
	return true

func cross_ring(axis: float, edge: String, destination: String, height: float) -> bool:
	var attempts := host.passage_attempts
	host.active.controller.router.set_source_axis(Replay.SOURCE,axis,true)
	for i in 120:
		await physics_frame
		if host.passage_attempts > attempts and not host.crossing: break
	var current := host.active
	var ok: bool = outside.is_empty() and host.last_error.is_empty() and not host.crossing \
		and host.passage_attempts == attempts + 1 and current.room.room_id == destination \
		and current.state.value.entry == edge and current.player.is_on_floor() \
		and absf(current.player.position.y-height)<1 and current.controller.active and current.camera.is_current()
	check(ok,edge+" stable landing in "+destination)
	check(current.state.has("gun") and current.controller.shoot_ability.enabled
		and not current.controller.traversal.wall_enabled and not current.controller.traversal.double_enabled
		and not current.controller.traversal.hook_enabled,
		edge+" gun only in "+destination)
	return ok

func walk_hall(x: float) -> void:
	var hall := host.active
	var axis := signf(x-hall.player.position.x)
	hall.controller.router.set_source_axis(Replay.SOURCE,axis,true)
	for frame in 180:
		await physics_frame
		if axis*(x-hall.player.position.x)<2: break
	hall.controller.router.set_source_axis(Replay.SOURCE,0,true)
	await frames(5)
	check(absf(hall.player.position.x-x)<12 and hall.player.is_on_floor(),"walk in the reception hall")

func tower() -> void:
	await open("P12","right","tower")
	check(s.recovery.entry_verified and s.player.position.distance_to(Vector2(1910,1722))<1,"tower landing")
	await approach(Vector2(1820,1722),[[60,"R"]])
	check(is_equal_approx(s.camera.zoom.x,1.6),"no reveal on d246 return")
	check(host.passage_attempts==0 and absf(s.player.position.x-2063)<1,"walk past and meet east wall")
	await use()
	check(host.passage_attempts==0,"distant interaction")
	await stand(Vector2(1910,1722))
	s.state.storage.blocked = true
	await use()
	await frames(42)
	check(host.active==s and host.passage_attempts==1 and not host.crossing and s.player.grounded_contact() and s.controller.active,"failed crossing rolls back")
	s.state.storage.blocked = false
	await use()
	await frames(30)
	check(host.active.room.room_id=="Z01" and host.active_doc.reception and host.active.player.position.distance_to(Vector2(170,2250))<1,"actual reception")
	var hall := host.active
	await walk_hall(640)
	check(not hall.state.has("heart_inspected"),"arrival and approach do not inspect the axle")
	hall.controller.router.request_action(&"interact")
	await frames(6)
	check(hall.state.has("heart_inspected") and hall.state.value.receipts.has("heart_inspected"),"active inspection at the gauge")
	if hall.content_sites.menu.visible_panel(): hall.content_sites.menu.close()
	await frames(120)
	await walk_hall(170)
	host.select(true)
	host.active.controller.router.request_action(&"interact")
	await frames(30)
	s = host.active
	check(s.room.room_id=="P12" and s.state.has("heart_inspected") and s.room.get_node("PlayGeometry").visible and not host.crossing and s.player.position.distance_to(Vector2(1910,1722))<1,"return with F6")
	host.select(false)

func grant(flag: String) -> void:
	var next := s.state.candidate()
	next.flags.append(flag)
	check(s.state.commit(next,s.state.revision),"ability "+flag)
	await frames(3)

func crown() -> void:
	await grant("W")
	var point := FixedWorldProvider.point(s.active_document.sites[CROWN].at)
	await stand(point)
	check(not s.content_sites.claim(CROWN,s.state.revision),"W alone refused even at fixture")
	var beam := await approach(Vector2(1585,797),[[5,""],[22,"J"],[55,"RF"]])
	check(not beam.grip and beam.top>487,"beam shot clears no lip")
	var single := await approach(Vector2(1716,407),[[5,""],[22,"J"],[65,"F"]])
	check(single.top>point.y and s.player.grounded_contact() and absf(s.player.position.y-407)<1,"W jumpshot falls back onto eave")
	var left := await approach(Vector2(1586,344),[[13,""],[6,"R"],[21,"RJ"],[35,"RF",-.5,1]])
	var right := await approach(Vector2(1846,344),[[13,""],[6,"L"],[21,"LJ"],[35,"LF",.3,1]])
	for trial: Dictionary in [left,right]:
		check(trial.kick and trial.restored and trial.top>point.y,"kick restores, crown stays out of reach")
	await grant("D")
	await approach(Vector2(1716,407),[[5,""],[21,"J"],[1,""],[19,"J"],[45,"F"]])
	check(s.player.grounded_contact() and s.player.position.distance_to(point)<1 and not s.state.value.receipts.has(CROWN),"two jumps, one recoil, no auto claim")
	check(s.content_sites.hint.visible and s.content_sites.hint.global_position.y>60,"pickup hint below tray")
	s.state.storage.blocked = true
	check(not s.content_sites.claim(CROWN,s.state.revision) and not s.services.ledger().owned.has("99") and s.content_sites.markers[CROWN].visible,"failed grant leaves item")
	s.state.storage.blocked = false
	await use()
	check(s.acquisition.active and s.services.ledger().owned.get("99")==1 and s.state.value.receipts.has(CROWN) and not s.content_sites.markers[CROWN].visible,"owned with unique receipt")
	await frames(120)
	await open("P12","bottom","tower")
	check(s.state.value.entry=="d246" and s.controller.traversal.wall_enabled and s.controller.traversal.double_enabled,"entry and abilities restored")
	await stand(point)
	check(not s.content_sites.claim(CROWN,s.state.revision) and s.services.ledger().owned.get("99")==1 and not s.content_sites.markers[CROWN].visible,"no second copy after reload")
	s.controller.router.request_action(&"drop_through")
	await frames(50)
	check(s.player.grounded_contact() and absf(s.player.position.y-407)<1,"leave crown safely")

func run() -> void:
	await edges()
	await tower()
	await crown()
	await finish()
