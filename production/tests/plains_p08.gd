extends "res://tests/plains_route_driver.gd"
## Walk from an issued, cleared P07 into the station, visit Mira, descend into the
## courtyard and walk back upstairs. All motion and menu choices use touch input.

func _initialize() -> void:
	run.call_deferred()

func verify(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL P08 ", label, " at ", host.active.player.position, " / ", host.last_error)
	return ok

func tap_button(button: Button) -> bool:
	var center := button.get_global_transform_with_canvas() * (button.size * 0.5)
	if not button.is_visible_in_tree() or not button.get_viewport().get_visible_rect().has_point(center): return false
	touch.finger(touch.USE, center, true)
	await process_frame
	touch.lift(touch.USE)
	for frame in 4: await process_frame
	return true

func use_site(id: String) -> bool:
	var sites := host.active.content_sites
	if not sites.near(id) or not host.active.player.is_on_floor(): return false
	touch.tap(touch.controls.interact_center)
	for frame in 6: await process_frame
	if sites.menu.visible_panel() and sites.menu.heading.text == "交互":
		var chosen := false
		for button: Button in sites.menu.choices.get_children():
			if button.text == WorldContentSites.title(sites.rows[id].data):
				chosen = await tap_button(button)
				break
		if not chosen: return false
	if sites.menu.visible_panel() and not await tap_button(sites.menu.dismiss): return false
	return not sites.menu.visible_panel()

func descend() -> void:
	var center: Vector2 = touch.controls.left_center
	touch.finger(touch.MOVE, center, true)
	touch.drag(touch.MOVE, center + Vector2.DOWN * touch.controls.radius)
	await ticks(2)
	touch.jump(true)
	await ticks(3)
	touch.jump(false)
	touch.lift(touch.MOVE)
	await ticks(12)

func enter_stair(x: float) -> bool:
	var center: Vector2 = touch.controls.left_center
	var direction := signf(x - host.active.player.position.x)
	var start_y := host.active.player.position.y
	touch.finger(touch.MOVE, center, true)
	touch.drag(touch.MOVE, center + Vector2(direction, -0.8).normalized() * touch.controls.radius)
	for frame in 100:
		await physics_frame
		if direction * (x - host.active.player.position.x) <= 1: break
	touch.lift(touch.MOVE)
	return host.active.player.position.y < start_y - 2 and absf(host.active.player.position.x - x) < 6

## Sample physics and the actual avatar anchor at 60 Hz across the shared
## interior of the flight, excluding the deliberate down+jump at its head.
func measure_stair_walk(destination: float) -> bool:
	var motor := host.active.player
	var avatar := PlayerPresentationRuntime.current_body(motor)
	var direction := signf(destination - motor.position.x)
	var samples := 0
	var previous_y := INF
	var largest_shift := 0.0
	var failed_ground := false
	touch.move(direction)
	for tick in 330:
		await physics_frame
		if motor.position.x >= 990 and motor.position.x <= 1225:
			samples += 1
			if not motor.is_on_floor() or not is_instance_valid(motor.stair_support) or avatar.animation_state != "run":
				failed_ground = true
			if is_finite(previous_y):
				largest_shift = maxf(largest_shift, absf(avatar.global_position.y - previous_y))
			previous_y = avatar.global_position.y
		if direction * (destination - motor.position.x) <= 1: break
	touch.move(0)
	print("P08 stair ", "up" if direction > 0 else "down", " frames=", samples, " body_dy_max=", largest_shift)
	return absf(motor.position.x - destination) < 6 and samples >= 40 and not failed_ground and largest_shift <= 3.0

func jump_and_fire_from_tread() -> bool:
	if not await walk(1265) or not await stand(850): return false
	await descend()
	if not await walk(1092): return false
	await ticks(8)
	var motor := host.active.player
	if not motor.is_on_floor() or not is_instance_valid(motor.stair_support): return false
	var start := motor.position
	var weapon := host.active.controller.shoot_ability
	var old_packet := weapon.packet_id
	touch.jump(true)
	await ticks(5)
	touch.jump(false)
	if motor.is_on_floor() or is_instance_valid(motor.stair_support) or motor.position.y >= start.y - 18: return false
	touch.fire(Vector2.RIGHT)
	await ticks(3)
	if weapon.packet_id <= old_packet or motor.recoil_velocity.x >= -30 or is_instance_valid(motor.stair_support): return false
	# Walk the rest of the way to the landing, then choose the upper flight again.
	await ticks(50)
	return await walk(931) and await stand(1042) and await enter_stair(980) and await walk(1328) and await stand(850)

func approach_windmill_well() -> bool:
	# The lower entrance leads off the courtyard through four alternating flights.
	if not await walk(1720): return false
	await descend()
	if not await stand(1042) or not await walk(925): return false
	await descend()
	for landing: Vector2 in [Vector2(898,1089), Vector2(1105,1267), Vector2(920,1448), Vector2(1084,1659)]:
		if not await walk(landing.x) or not await stand(landing.y): return false
	return true

func enter_windmill_yard() -> bool:
	if not await approach_windmill_well(): return false
	return verify(await use_vertical_door("P21", "d400"), "descend past the cellar sill and land in P21")

func climb_cellar() -> bool:
	if not await walk(1090) or not await stand(1659): return false
	for landing: Vector3 in [Vector3(1015,920,1448), Vector3(975,1105,1267), Vector3(1037,898,1089)]:
		if not await enter_stair(landing.x) or not await walk(landing.y) or not await stand(landing.z): return false
	return await enter_stair(944) and await walk(960) and await walk(930) and await stand(1042)

func cellar() -> bool:
	if not await enter_windmill_yard(): return false
	if not verify(await use_vertical_door("P08", "d400"), "jump back through the same seam and land in the cellar"): return false
	return await climb_cellar()

func inspect_clock_from_town() -> bool:
	if not await walk(1005) or not await jump(1005, 782) or not await use_observation_lift():
		return verify(false, "reach the north exit by the observation lift")
	if not verify(await use_vertical_door("P12", "d016") and await stand(2220), "reach the lookout from town"): return false
	if not verify(await jump(952, 2152), "board the lookout counterweight"): return false
	await use_chest()
	if not verify(await stand(1622), "ride to the lower lookout"): return false
	if not await jump(1040, 1622) or not await walk(1394) or not await jump(1510, 1550) or not await walk(2000):
		return verify(false, "walk beneath the belfry to the tower threshold")
	if not verify(await side("Z01", "d246", 1) and await stand(2250), "walk into the ground-level tower hall"): return false
	if not verify(not host.active.state.has("heart_inspected"), "entering the tower does not award inspection"): return false
	if not verify(await walk(640) and await use_site("heart_inspected") and host.active.state.has("heart_inspected"), "inspect the stopped axle in person"): return false
	if not verify(await walk(130) and await side("P12", "d246", -1) and await stand(1550), "walk back to the lookout through the tower door"): return false
	if not await walk(1040) or not await stand(1622):
		return verify(false, "reach the counterweight call point")
	var lift := host.active.room.element_runtime.nodes.get("counterweight") as WorldMovingPlatform
	if lift.dock_progress < .99:
		await use_chest()
		for frame in 260:
			await physics_frame
			if lift.dock_progress >= .99: break
	if not await jump(952, 1622):
		return verify(false, "reboard the counterweight from the tower side")
	await use_chest()
	if not await stand(2152) or not await jump(1120, 2220):
		return verify(false, "return to the town-side hatch")
	return verify(await use_vertical_door("P08", "d016") and await stand(54), "return to town with the inspection record")

func use_observation_lift() -> bool:
	var deck := host.active.room.element_runtime.nodes.get("observation_lift") as WorldMovingPlatform
	if deck == null or not deck.carries_player(): return false
	touch.tap(touch.controls.interact_center)
	for frame in 320:
		await physics_frame
		if deck.carries_player() and absf(host.active.player.position.y - 105) < 1.5:
			return true
	return false

func use_vertical_door(destination: String, edge: String) -> bool:
	var before := host.active
	var gate: Dictionary = host.active_doc.exits[edge]
	var upwards := float(gate.direction[1]) < 0
	if upwards: touch.jump(true)
	for frame in 350:
		await physics_frame
		if host.crossing or before != host.active:
			touch.move(0)
			touch.jump(false)
		elif not upwards:
			var dx := float(gate.point[0]) - host.active.player.position.x
			touch.move(signf(dx) if absf(dx) > 2.0 else 0.0)
		if host.active != before and not host.crossing: break
	touch.move(0)
	touch.jump(false)
	return host.active.room.room_id == destination and host.active.state.value.entry == edge and host.active.player.is_on_floor() and host.last_error.is_empty()

func market() -> void:
	if not verify(host.active.room.room_id == "P07" and host.active.state.has("encounter_P07_clear"), "continue at the cleared eastern road door"): return
	if not verify(await side("P08", "d007", 1) and await stand(850), "cross the actual west seam and land at the station"): return
	var session := host.active
	if not verify(not session.state.has("town_arrival") and not session.state.has("travel_P08"), "walking into town does not ring the station or speak to Mira"): return
	if not verify(await walk(300) and await use_site("tp_P08"), "ring the west bell"): return
	var pin: Vector2 = host.route_map.map_position("P08", FixedWorldProvider.point(host.active_doc.sites.tp_P08.at))
	if not verify(session.state.has("travel_P08") and host.route_map.known_markers("P08").get("station") == pin and not session.state.has("town_arrival"), "the map gains its station marker independently of town arrival"): return
	if not verify(await walk(1480) and await stand(850) and await use_site("town_arrival"), "enter the arcade and select Mira's introduction"): return
	if not verify(session.state.has("town_arrival") and not session.state.has("town_east_wicket_open") and session.services.ledger().gold == 35, "Mira opens the two vertical routes while the east wicket and wallet retain their state"): return
	if not verify(await walk(1265) and await stand(850), "find the wooden tread beside the street stair"): return
	await descend()
	if not verify(await measure_stair_walk(931) and await stand(1042), "descend continuously on grounded treads with a walking pose"): return
	if not verify(await walk(1660) and await stand(1042), "reach the hearth table at the base of the market"): return
	if not verify(await walk(931) and await stand(1042) and await enter_stair(980) and await measure_stair_walk(1328) and await stand(850), "walk up the same treads with continuous weight transfer"): return
	if not verify(await walk(1480) and await stand(850) and session.content_sites.near("town_arrival"), "return on foot to Mira's counter"): return
	if not verify(await jump_and_fire_from_tread(), "jump and fire freely from an actual tread, then regain the street"): return
	if not await approach_windmill_well(): return
	var was_blocked := not await use_vertical_door("P21", "d400")
	if not verify(was_blocked and host.active.room.room_id == "P08" and host.last_error == "passage_requirements_unmet" and "检修记录" in host.notice.text and await stand(1659), "Mira alone leaves the yard locked and the fallback grounded"): return
	if not await climb_cellar() or not await enter_stair(1010) or not await walk(1328) or not await inspect_clock_from_town(): return
	if not await leave_north_apron(): return
	if not verify(await cellar(), "return from P21 up the actual stair landings to the lower town"): return
	if not verify(await enter_stair(1010) and await walk(1328) and await stand(850), "regain the street on foot after the cellar circuit"): return
	if not verify(await walk(1005) and await jump(1005, 782) and await use_observation_lift(), "board the hoist with an ordinary jump and ring it to reach the roof"): return
	if not verify(await use_vertical_door("P12", "d016"), "jump out of the roof and land in P12"): return
	verify(await use_vertical_door("P08", "d016") and await stand(54) and host.active.state.has("town_arrival"), "walk back into the roof opening and land on its P08 arrival ledge")

func leave_north_apron() -> bool:
	# The west edge of the upper ledge is open all the way to the town street.
	return await walk(757) and await stand(850)

func run() -> void:
	var checkpoint := "res://tests/fixtures/v43_road_after_town.json"
	if DirAccess.copy_absolute(checkpoint, ProjectSettings.globalize_path(slot)) != OK:
		printerr("FAIL P08 could not install the native P07 checkpoint")
		quit(1)
		return
	await start_host()
	if host.active != null: await market()
	else:
		failures += 1
		printerr("FAIL P08 startup ", host.last_error)
	await stop_host()
	for suffix in ["", ".backup"]:
		if FileAccess.file_exists(slot + suffix): DirAccess.remove_absolute(slot + suffix)
	print("PLAINS P08 checks=", checks, " failures=", failures)
	quit(1 if failures else 0)
