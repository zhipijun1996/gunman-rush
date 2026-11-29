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

func check_grass(revealed: bool) -> bool:
	var cover := host.active.room.element_runtime.nodes.get("grass_screen") as WorldForegroundCover
	if not check(cover != null,"the room contains its authored foreground grass"): return false
	for tile: Dictionary in cover.chunks.values():
		if tile.open:
			return check(revealed,"the grass stays closed outside the passage")
	return check(not revealed,"the grass opens beside the player")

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
	await wait_ticks(22)
	still("roadside")
	await wait_ticks(4)
	touch.jump(true)
	await wait_ticks(18)
	touch.jump(false)
	if not await land(438) or not await walk_to(1342): return
	await wait_ticks(12)
	still("launch_rail")
	# A plain jump really misses the western timber and recovers to the road.
	if not await vault(1192,507,Vector2.ZERO,16): return
	if not check(not host.active.state.value.receipts.has("wr_TG01"),"a missed jump leaves the gear untouched"): return
	if not await walk_to(1384) or not await land(507): return
	touch.jump(true)
	await wait_ticks(18)
	touch.jump(false)
	if not await land(438) or not await walk_to(1342): return
	if not await vault(1192,227,Vector2(.52,1),14): return
	await wait_ticks(15)
	still("relay")
	if not await walk_to(1226) or not await vault(1377,114): return
	if not await walk_to(1384): return
	await wait_ticks(15)
	still("guardrail")
	await interact()
	if not check(host.active.state.value.gear_ids.carried.count("TG01")==1 and not host.active.state.has(DISCOVERY),"take the survey gear independently of the buried path"): return
	await wait_ticks(13)
	if not await walk_to(1120) or not await walk_to(900) or not await land(407): return
	if not await walk_to(446) or not await land(407): return
	await wait_ticks(20)
	still("bridge_deck")
	if not check(not host.active.state.has(DISCOVERY),"crossing above the hollow reveals no map entrance"): return
	if not await vault(302,381) or not await walk_to(290) or not await vault(146,255): return
	if not await cross_to("P05",-1,"d004"): return
	await wait_ticks(16)
	mark("west_arrival")
	await wait_ticks(20)
	if not await cross_to("P04",1,"d004"): return
	if not await walk_to(312) or not await land(381): return
	await wait_ticks(14)
	still("grass_distant")
	if not await walk_to(396) or not await land(507): return
	await wait_ticks(22)
	if not check_grass(false): return
	still("grass_closed")
	await wait_ticks(16)
	if not await walk_to(440): return
	if not check_grass(false) or not check(not host.active.state.has(DISCOVERY),"standing against the grass reveals no route"): return
	if not await vault(484,479,Vector2.ZERO,3): return
	await wait_ticks(14)
	if not check(host.active.state.has(DISCOVERY),"cross the grass and discover the side path"): return
	if not check_grass(true): return
	still("grass_open")
	await wait_ticks(12)
	if not await walk_to(516) or not await land(585): return
	await wait_ticks(16)
	still("tile_path")
	await wait_ticks(12)
	if not await walk_to(544) or not await land(717): return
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
	await wait_ticks(12)
	touch.jump(true)
	if not await cross_to("P04",0,"d010") or not await land(717): return
	touch.jump(false)
	await wait_ticks(22)
	still("return_sill")
	if not await vault(512,585,Vector2.ZERO,3): return
	await wait_ticks(16)
	still("return_path")
	await wait_ticks(4)
	if not await vault(471,479,Vector2.ZERO,3): return
	if not await walk_to(397) or not await land(507): return
	await wait_ticks(32)
	if not check_grass(false) or not check(host.active.state.has(DISCOVERY),"leave the grass with the discovery recorded"): return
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
