extends "../plains_intro/v29/play.gd"
## Film an unassisted first visit using the production shell, phone controls and real doors.
const DISCOVERY := "discover_p04_old_road_niche"

func cross_to(room_id: String, direction: float, edge: String) -> bool:
	touch.move(direction)
	for i in 380:
		await physics_frame
		if host.active.room.room_id == room_id and not host.crossing:
			touch.move(0)
			await wait_ticks(6)
			return check(host.active.state.value.entry == edge and host.last_error.is_empty(), "arrived through "+edge)
	touch.move(0)
	return check(false,"cross into "+room_id+" through "+edge)

func shoot_at(id: String) -> bool:
	var enemy: EnemyActor = host.active.room.enemies[id]
	for i in 10:
		if enemy.health.terminal: return true
		touch.fire(host.active.player.position.direction_to(enemy.motor.position))
		await wait_ticks(28)
	return check(enemy.health.terminal,"defeat the approaching "+id)

func show_old_road() -> void:
	host.enter_room("P03","d003")
	await wait_ticks(16)
	if not await cross_to("P04",-1,"d003"): return
	await wait_ticks(16)
	still("arrival")
	var health := host.active.controller.actor_resources.health.current
	if not await walk_to(1722) or not await land(507): return
	if not await shoot_at("road_grub"): return
	if not await walk_to(1460) or not await shoot_at("bridge_scout"): return
	if not await walk_to(1384) or not await land(507): return
	touch.jump(true)
	await wait_ticks(18)
	touch.jump(false)
	if not await land(419): return
	await wait_ticks(12)
	still("guardrail")
	await interact()
	if not check(host.active.state.value.gear_ids.carried.count("TG01")==1 and not host.active.state.has(DISCOVERY),"collect the independent guardrail gear before the hidden route"): return
	await wait_ticks(15)
	if not await walk_to(1115) or not await land(507): return
	if not await vault(998,407): return
	if not await walk_to(696) or not await land(407): return
	await wait_ticks(18)
	still("bridge_deck")
	if not await walk_to(468) or not await land(407): return
	if not check(not host.active.state.has(DISCOVERY),"the upper road remains independent from the awning"): return
	if not await vault(365,332) or not await walk_to(293) or not await vault(195,255): return
	if not await cross_to("P05",-1,"d004"): return
	await wait_ticks(16)
	mark("west_arrival")
	await wait_ticks(20)
	if not await cross_to("P04",1,"d004"): return
	if not await walk_to(1135) or not await land(507): return
	touch.move(-1)
	await wait_ticks(2)
	touch.move(0)
	await wait_ticks(28)
	still("awning")
	await wait_ticks(15)
	mark("cloth_closed")
	if not await walk_to(876) or not await land(507): return
	await wait_ticks(14)
	if not check(host.active.state.has(DISCOVERY),"approach the fabric and discover the stone steps"): return
	still("under_bridge")
	await wait_ticks(16)
	if not await walk_to(656) or not await land(717): return
	if not await walk_to(602) or not await cross_to("P17",0,"d010"): return
	if not await walk_to(108) or not await land(111): return
	await wait_ticks(12)
	if not check(not host.active.services.ledger().owned.has("G02"),"gear is still available in the cellar"): return
	await interact()
	if not check(host.active.services.ledger().owned.has("G02"),"claim the real equipment in P17"): return
	if not check(health==host.active.controller.actor_resources.health.current,"both cuts use the same unharmed first visit"): return
	await wait_ticks(20)
	mark("cellar_gear")
	var menu := host.active.content_sites.menu
	if menu.visible_panel():
		touch.tap(menu.dismiss.get_global_rect().get_center())
		await wait_ticks(6)
		if not check(not menu.visible_panel(),"touch the reward panel's close button"): return
	if not await walk_to(285) or not await land(60): return
	touch.jump(true)
	if not await cross_to("P04",0,"d010") or not await land(717): return
	touch.jump(false)
	await wait_ticks(22)
	still("return_sill")
	if not await vault(714,643) or not await vault(774,575) or not await vault(850,507): return
	await wait_ticks(15)
	mark("return_road")

func run() -> void:
	if not await start_title():
		quit(1)
		return
	if await collect_weapon():
		await show_old_road()
	await wait_ticks(20)
	check(await preload("res://tests/world_audio_cleanup.gd").drain(shell),"audio playback drained")
	if not failed: print("P04_REVIEW failures=0")
	shell.queue_free()
	await process_frame
	await process_frame
	quit(1 if failed else 0)
