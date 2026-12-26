extends "res://tests/room_play_p08.gd"
## Real stage slot. Touch from the street, existing controller replay for
## the tower ascent, touch again for the inspection, cellar and entire fight.
const Replay = preload("res://game/room_play/replay.gd")
const WON := "encounter_P21_clear"
const INCOME := "income:enc_P21"

func run() -> void:
	seed(86)
	working_room = "P21"
	await start_host()
	var ok := await street() and await tower_trip() and await cellar_trip()
	if ok:
		save_review_arrival("P21")
		ok = proof(await use_vertical_door("P08","d400") and await stand(1659),"reverse d400 landing") \
			and proof(await use_vertical_door("P21","d400") and await stand(187),"re-enter before combat") \
			and await defeat_and_retry() and await victory() and await revisit()
	proof(ok,"complete stage route")
	await finish()

func street() -> bool:
	if not proof(host.active.get_node("CourtyardShutter").collision_layer == 1,"fresh shutter"): return false
	if not await walk(345) or not await enter_or_leave(WEST) or not await walk(CHARGER.x): return false
	touch.interact()
	for i in 8: await process_frame
	if not await tap_button(host.active.equipment_menu.rest): return false
	await ticks(250)
	if not proof(host.active.state.value.rest.entry == "building/west_station/rest","west charger"): return false
	if not await walk(DOOR.x) or not await enter_or_leave(""): return false
	if not await walk(800) or not await use_site("town_arrival"): return false
	return proof(host.active.state.has("town_arrival") and host.active.get_node("CourtyardShutter").collision_layer == 1,"Mira alone leaves d400 closed")

func tower_trip() -> bool:
	if not await walk(1005) or not await jump(1005,782) or not await use_observation_lift(): return false
	if not proof(await use_vertical_door("P12","d016") and await stand(2226),"ascend to P12"): return false
	if not await walk(1126): return false
	var replay := Replay.new()
	var file := ProjectSettings.globalize_path("res://")+"../tools/room_play/p12/first.keys"
	if replay.setup(file,""): return false
	replay.commands.pop_back() # Stop in Z01, before the return interaction.
	while replay.segment < replay.commands.size()-1 or replay.remaining > 0:
		replay.drive(host.active.controller.router,host.active.controller.active)
		await physics_frame
	if not proof(host.active.room.room_id == "Z01" and not host.active.state.has("heart_inspected"),"tower reception"): return false
	if not await walk(640) or not await use_site("heart_inspected"): return false
	if not proof(host.active.state.has("heart_inspected"),"inspect axle"): return false
	if not await walk(170): return false
	await use_chest()
	if not await cross("P12","d246") or not await stand(1722): return false
	if not await walk(1160) or not await stand(2226): return false
	if not await walk(980) or not await cross("P08","d016") or not await stand(54): return false
	return proof(host.active.get_node("CourtyardShutter").collision_layer == 0 and await leave_north_apron(),"return with inspection")

func cellar_trip() -> bool:
	if not await walk(735) or not await stand(850): return false
	await descend()
	await ticks(36)
	if not await walk(1000) or not await stand(1128): return false
	await descend()
	await ticks(30)
	for at: Vector2 in [Vector2(1104,1267),Vector2(918,1448),Vector2(1084,1659)]:
		if not proof(await walk(at.x) and await stand(at.y),"cellar landing "+str(at)): return false
	return proof(await use_vertical_door("P21","d400") and await stand(187),"d400 landing")

func enter_yard() -> bool:
	return await walk(869) and await stand(325) and await walk(959) and await stand(557)

func defeat_and_retry() -> bool:
	var s := host.active
	var gold: int = s.services.ledger().gold
	var cycle := int(s.state.value.cycle)
	if not await enter_yard(): return false
	for frame in 3600:
		await physics_frame
		if host.active != s and not host.crossing: break
	if not proof(at_house(WEST) and await stand(CHARGER.y) and host.active.state.value.cycle == cycle+1 and host.active.services.ledger().gold == gold,"death returns to west station"): return false
	if not await walk(DOOR.x) or not await enter_or_leave("") or not await cellar_trip(): return false
	var fight := host.active.encounters[0]
	return proof(fight.boss != null and not fight.arena.started and not host.active.state.has(WON),"fresh attempt")

func victory() -> bool:
	var s := host.active
	var fight := s.encounters[0]
	var boss := fight.boss.encounter as BellstriderEncounter
	var wallet: int = s.services.ledger().gold
	if not await enter_yard(): return false
	var warned := false
	var sealed := false
	var phase_two := false
	var stable := true
	# Use the same sidearm and evasive touch policy as plains_p21_route.
	for frame in 2400:
		await physics_frame
		if host.active != s or s.controller.actor_resources.health.terminal: return false
		stable = stable and is_equal_approx(s.camera.zoom.x,1.6) and s.camera.get_screen_center_position().distance_to(Vector2(1000,350)) < .01
		warned = warned or fight.arena.drop_warning > 0
		sealed = sealed or fight.arena.screen_seal.collision_layer == 1
		phase_two = phase_two or boss.stage_phase == 2
		if boss.health.terminal: break
		var gap := boss.motor.position.x - s.player.position.x
		var side := signf(-gap)
		if boss.motor.position.x + side * 180 < 645 or boss.motor.position.x + side * 180 > 1355: side = -side
		var dx := clampf(boss.motor.position.x + side * 180,645,1355) - s.player.position.x
		touch.move(signf(dx) if absf(dx)>14 else 0.0)
		if not boss.accepts_combat_damage(): continue
		if s.player.is_on_floor():
			var evade := boss.mode in [&"roll",&"lob_lock"] and absf(gap)<170
			for shot: BossProjectile in boss._projectiles:
				if is_instance_valid(shot) and shot is BellstriderRingProjectile and absf(shot.global_position.x-s.player.position.x)<90:
					evade = true
			if evade: touch.jump(true)
		if frame%20 == 6: touch.jump(false)
		if frame%21 == 0 and absf(gap)<310:
			var bell := boss.motor.to_global(boss.core_offset())
			var muzzle := (s.player.get_node("CourierVisual") as CourierVisual).muzzle_position(s.player.position.direction_to(bell))
			touch.fire(muzzle.direction_to(bell))
	touch.move(0)
	touch.jump(false)
	if not proof(stable and warned and sealed and phase_two and boss.health.terminal,"single screen and both phases"): return false
	await ticks(145)
	if not proof(fight.arena.cleared and not s.state.has(WON) and s.services.ledger().gold == wallet,"release before confirmation"): return false
	if await side("P18","d401",1) or not proof(host.last_error == "passage_requirements_unmet" and host.active == s,"d401 refused before confirmation"): return false
	touch.move(0)
	if not await walk(fight.position.x) or not await stand(557): return false
	var old := FileAccess.get_file_as_bytes(slot)
	host.storage.blocked = true
	touch.interact()
	await ticks(12)
	host.storage.blocked = false
	if not proof(s.state.error == "write_blocked" and not s.state.has(WON) and not s.state.value.receipts.has(INCOME) and s.services.ledger().gold == wallet and FileAccess.get_file_as_bytes(slot)==old,"failed purse is atomic"): return false
	touch.interact()
	await ticks(30)
	if not proof(s.state.has(WON) and s.state.value.receipts.has(INCOME) and s.services.ledger().gold == wallet+45,"retry confirms 45 once"): return false
	if not await walk(1310) or not await stand(557): return false
	return proof(await side("P18","d401",1) and await stand(437),"d401 to workshop")

func revisit() -> bool:
	save_review_arrival("P18")
	var receipt := MetaSaveService.canonical_json(host.active.state.value.receipts[INCOME])
	var gold: int = host.active.services.ledger().gold
	await stop_host()
	await start_host()
	if not proof(host.active.room.room_id == "P18" and not host.active.state.has("intro_active_skill"),"reopen before claim"): return false
	if not await side("P21","d401",-1) or not await stand(557): return false
	var fight := host.active.encounters[0]
	return proof(fight.arena.cleared and not fight.boss and host.active.services.ledger().gold == gold and MetaSaveService.canonical_json(host.active.state.value.receipts[INCOME]) == receipt,"cleared return without second purse")
