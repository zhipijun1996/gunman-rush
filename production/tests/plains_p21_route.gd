extends "plains_p08.gd"
## A continuous touch route from the town into the working yard and the tuning shed.
## For short recording sessions an optional checkpoint can start the camera at d400.

var yard_ticks := 0
var scale_held := true

func observe_yard_scale() -> void:
	if not is_instance_valid(host.active) or host.active.room.room_id != "P21" or host.crossing: return
	yard_ticks += 1
	var canvas := host.get_viewport()
	var native: Rect2 = canvas.get_canvas_transform().affine_inverse()*canvas.get_visible_rect()
	var room_box := FixedWorldProvider.rect(host.active_doc.bounds)
	scale_held = scale_held and host.active.camera.zoom.is_equal_approx(Vector2(1.6, 1.6)) and native.position.distance_to(room_box.position)<.01 and native.end.distance_to(room_box.end)<.01

func fight_in_yard() -> bool:
	# Descend from the P08 receiving lip onto the service balcony; walking
	# off its east end lands in the admitted portion of the courtyard.
	if not await walk(869) or not await stand(325) or not await walk(959) or not await stand(557): return false
	var session := host.active
	var gate := session.encounters[0]
	var boss := gate.boss.encounter as BellstriderEncounter
	# Leave enough room inside each closed panel to turn back toward the bell.
	var west := gate.arena.entry_gate.bounds.end.x + 45.0
	var east := gate.arena.exit_gate.bounds.position.x - 45.0
	var gold_before: int = session.services.ledger().gold
	print("YARD_ENTER ", Engine.get_process_frames())
	for frame in 2400:
		await physics_frame
		if host.active != session or session.controller.actor_resources.health.terminal: return false
		if boss.health.terminal: break
		var player := session.player
		var gap := boss.motor.position.x - player.position.x
		var side := signf(-gap)
		if boss.motor.position.x + side * 180 < west or boss.motor.position.x + side * 180 > east: side = -side
		var aim_x := clampf(boss.motor.position.x + side * 180, west, east)
		touch.move(signf(aim_x-player.position.x) if absf(aim_x-player.position.x)>14 else 0.0)
		if not boss.accepts_combat_damage(): continue
		if player.is_on_floor():
			var evade := boss.mode in [&"roll", &"lob_lock"] and absf(gap)<170
			for shot: BossProjectile in boss._projectiles:
				if is_instance_valid(shot) and shot is BellstriderRingProjectile and absf(shot.global_position.x-player.position.x)<90:
					evade = true
			if evade: touch.jump(true)
		if frame%20 == 6: touch.jump(false)
		if frame%21 == 0 and absf(gap)<310:
			var sight := player.position.direction_to(boss._core.global_position)
			var muzzle := (player.get_node("CourierVisual") as CourierVisual).muzzle_position(sight)
			touch.fire(muzzle.direction_to(boss._core.global_position))
	touch.move(0)
	touch.jump(false)
	if not verify(boss.health.terminal, "initial sidearm defeats the two-phase machine"): return false
	print("YARD_WON ", Engine.get_process_frames())
	await ticks(145)
	if not await walk(gate.position.x) or not await stand(557): return false
	touch.tap(touch.controls.interact_center)
	await ticks(30)
	if not verify(session.state.has("encounter_P21_clear") and session.services.ledger().gold == gold_before+45, "confirm the locked first-win purse"): return false
	if not await walk(1310) or not await stand(557): return false
	return await side("P18", "d401", 1) and await stand(437)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var source := args[0] if args.size()>0 else "res://tests/fixtures/v43_road_after_town.json"
	if DirAccess.copy_absolute(source, ProjectSettings.globalize_path(slot)) != OK:
		quit(1)
		return
	await start_host()
	physics_frame.connect(observe_yard_scale)
	var ready := is_instance_valid(host.active)
	if ready and host.active.room.room_id=="P07":
		ready = await side("P08","d007",1) and await walk(740) and await walk(1480) and await use_site("town_arrival")
		if ready:
			ready = await inspect_clock_from_town() and await leave_north_apron() and await enter_windmill_yard()
	if ready and host.active.room.room_id == "P21" and args.size() > 2:
		verify(DirAccess.copy_absolute(ProjectSettings.globalize_path(slot), args[2]) == OK, "write the actual d400 checkpoint")
	var ok := ready and host.active.room.room_id=="P21" and await fight_in_yard()
	verify(ok, "walk through d401 and land in P18 after the fight")
	if ok and args.size() > 1:
		verify(DirAccess.copy_absolute(ProjectSettings.globalize_path(slot), args[1]) == OK, "write the actual d401 checkpoint")
	physics_frame.disconnect(observe_yard_scale)
	verify(yard_ticks > 0 and scale_held, "all four edges and the normal zoom hold through arrival, shutters, fight, claim and departure")
	await stop_host()
	print("PLAINS YARD ROUTE failures=", failures, " checks=", checks)
	quit(int(failures!=0))
