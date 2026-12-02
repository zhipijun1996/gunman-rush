extends "res://tests/plains_p08_interiors.gd"
## Start from the issued route, charge in the west station and suffer a real
## boss defeat. Re-enter through the same town well with normal touch input.

func run() -> void:
	var source := "res://tests/fixtures/v43_road_after_town.json"
	if DirAccess.copy_absolute(source, ProjectSettings.globalize_path(slot)) != OK:
		quit(1)
		return
	await start_host()
	var ok := await recover_after_death()
	await stop_host()
	for suffix: String in ["", ".backup"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(slot) + suffix)
	print("PLAINS P21 RECOVERY failures=", failures, " checks=", checks, " complete=", ok)
	quit(int(not ok or failures != 0))

func recover_after_death() -> bool:
	if not verify(host != null and host.active.room.room_id == "P07" and await side("P08", "d007", 1), "arrive from the issued west road"): return false
	if not await visit(WEST) or not await do_rest() or not await leave(WEST): return false
	if not await walk(1480) or not await use_site("town_arrival"): return false
	if not await inspect_clock_from_town() or not await leave_north_apron(): return false
	if not await enter_windmill_yard() or not await stand(62): return false
	var initial := host.active
	var rest: Dictionary = initial.state.value.rest
	if not verify(rest.room == "P08" and rest.entry == "building/west_station/rest" and FixedWorldProvider.point(rest.point) == CHARGER, "the real descent preserves the charged checkpoint"): return false
	var gold: int = initial.services.ledger().gold
	var cycle := int(initial.state.value.cycle)
	if not await walk(350) or not await stand(158) or not await walk(260) or not await stand(254): return false
	await descend()
	if not await stand(357) or not await walk(449) or not await stand(457): return false
	if not await walk(527) or not await stand(557) or not await walk(765): return false
	for tick in 3600:
		await physics_frame
		if host.active != initial and not host.crossing: break
	if not verify(at_house(WEST) and await stand(CHARGER.y) and host.active.player.position.distance_to(CHARGER) < 3, "boss defeat revives at the actual charging station"): return false
	observe("p21_boss_death_return")
	var restored := host.active
	if not verify(restored.room.station_animation != null and not restored.room.station_animation.illustrated and restored.services.ledger().gold == gold and int(restored.state.value.cycle) == cycle + 1, "the charger is present and one recovery preserves the wallet"): return false
	if not await leave(WEST) or not await enter_windmill_yard() or not await stand(62): return false
	var room := host.active
	var fight := room.encounters[0] as WorldRoomEncounter
	observe("p21_retry_arrival")
	return verify(fight.boss != null and not fight.battle_active() and not fight.arena.cleared and not room.state.has("encounter_P21_clear") and room.state.value.hp == room.controller.actor_resources.health.capacity, "re-enter at full health with the boss reset and its reward unclaimed")
