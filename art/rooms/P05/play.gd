extends "../plains_intro/v29/side_play.gd"
## A first visit with no wall climb, from the old road through both sides of the fork.

func cross_horizontally(room_id: String, door: String, direction: float) -> bool:
	touch.move(direction)
	return await crossing_into(room_id,door)

func prepare_take(_room_id: String) -> bool:
	host.enter_room("P04","d004")
	await wait_ticks(24)
	if not check(host.active.room.room_id=="P04" and not host.active.controller.traversal.wall_enabled,"stage the first-visit character on the old road"): return false
	if not await walk_to(130) or not await land(255): return false
	await wait_ticks(18)
	mark("approach")
	if not await cross_horizontally("P05","d004",-1): return false
	if not await land(420): return false
	await wait_ticks(22)
	still("arrival")
	return true

func try_root(wall_approach: float, ground: float, direction: float) -> bool:
	if not await walk_to(wall_approach) or not await land(ground): return false
	await wait_ticks(32)
	still("root_route")
	await wait_ticks(10)
	touch.move(direction)
	touch.jump(true)
	var high_point := ground
	var against_wall := false
	for tick in 60:
		if tick == 8: touch.fire(Vector2.DOWN)
		await physics_frame
		high_point = minf(high_point,host.active.player.position.y)
		against_wall = against_wall or host.active.player.is_on_wall()
		if tick == 28: still("root_attempt")
	touch.jump(false)
	touch.move(0)
	if not await land(ground): return false
	return check(against_wall and high_point < ground-180 and not host.active.controller.traversal.wall_enabled,"reach the root face and fall back to its foot without W")

func clear_lower_patrol() -> bool:
	var scout := host.active.room.enemies.get("ditch_patrol") as EnemyActor
	if not check(scout != null and not scout.health.terminal, "encounter the living scout on the forest road"): return false
	await wait_ticks(14)
	var on_screen := scout.motor.get_global_transform_with_canvas().origin
	if not check(root.get_visible_rect().grow(-30).has_point(on_screen), "see the scout before aiming"): return false
	still("forest_patrol")
	for shot in 10:
		touch.fire(host.active.player.position.direction_to(scout.motor.position))
		await wait_ticks(23)
		if scout.health.terminal:
			mark("patrol_cleared")
			return true
	return check(false, "defeat the lower-road patrol with the opening gun")

func retry_briar() -> bool:
	var health := host.active.controller.actor_resources.health
	var before := health.current
	await wait_ticks(10)
	touch.move(1)
	for frame in 40:
		await physics_frame
		if health.current < before: break
	touch.move(0)
	if not check(health.current == before-1, "brushing the thorns costs one point"): return false
	still("briar_hit")
	await wait_ticks(67)
	if not await land(669): return false
	if not check(absf(host.active.player.position.x-772) < 12 and host.active.state.value.receipts.has("income:scatter22_P05"), "return to the safe shelf with the cash-box receipt intact"): return false
	still("briar_retry")
	return true

func find_forest() -> bool:
	if not await walk_to(738) or not await land(420): return false
	await wait_ticks(22)
	still("decision")
	if not await walk_to(676) or not await land(516): return false
	await wait_ticks(14)
	still("lower_junction")
	if not await walk_to(742) or not await land(609): return false
	await wait_ticks(14)
	still("briar_approach")
	var health_before := host.active.controller.actor_resources.health.current
	if not await vault(856,534): return false
	if not check(host.active.controller.actor_resources.health.current == health_before, "clear the thorns on the way to the cash box"): return false
	await wait_ticks(10)
	if not await open_cash_box("scatter22_P05",6): return false
	if not await walk_to(770) or not await land(669): return false
	if not await retry_briar(): return false
	if not await vault(743,609) or not await vault(670,516): return false
	if not await walk_to(575) or not await land(594): return false
	if not await walk_to(536) or not await land(626): return false
	if not await clear_lower_patrol(): return false
	if not await walk_to(215): return false
	await wait_ticks(14)
	still("forest_mouth")
	if not await cross_horizontally("F01","d222",-1) or not await land(746): return false
	await wait_ticks(12)
	if not await try_root(733,746,-1): return false
	if not await cross_horizontally("P05","d222",1) or not await land(626): return false
	await wait_ticks(13)
	still("forest_return")
	return true

func test_header() -> bool:
	var session := host.active
	touch.move(0)
	touch.jump(true)
	var hit_header := false
	for tick in 54:
		await physics_frame
		if host.active != session: return check(false, "a jump beside the opening must stay in P05")
		if session.player.is_on_ceiling() and not hit_header:
			hit_header = true
			still("roof_stop")
		if hit_header and session.player.is_on_floor(): break
	touch.jump(false)
	if not await land(137): return false
	return check(hit_header, "the timber header physically stops a jump right of the pass")

func follow_town_road() -> bool:
	if not await walk_to(503) or not await land(626): return false
	if not await vault(585,594) or not await vault(673,516): return false
	if not await vault(766,420) or not await walk_to(736): return false
	if not await vault(556,324): return false
	await wait_ticks(10)
	still("high_road")
	if not await walk_to(499) or not await vault(380,221): return false
	if not await walk_to(430) or not await vault(555,137): return false
	if not await walk_to(610) or not await land(137): return false
	await wait_ticks(12)
	still("pass_choice")
	if not await test_header(): return false
	if not await walk_to(598): return false
	touch.move(-1)
	touch.jump(true)
	await wait_ticks(8)
	if not await walk_to(540): return false
	if not await crossing_into("P06","d005") or not await land(958): return false
	await wait_ticks(12)
	still("north_road")
	if not await walk_to(540) or not await crossing_into("P05","d005") or not await land(60): return false
	await wait_ticks(16)
	still("upper_return")
	if not await walk_to(602) or not await land(137): return false
	if not await walk_to(469) or not await land(324): return false
	if not await walk_to(675) or not await land(516): return false
	if not await vault(771,420): return false
	if not await cross_horizontally("P04","d004",1) or not await land(255): return false
	await wait_ticks(14)
	mark("old_road_return")
	return true

func play_room() -> void:
	if not check(host.active.room.enemies.has("ditch_patrol") and not host.active.controller.traversal.wall_enabled,"the guarded forest fork is open before W"): return
	if await find_forest(): await follow_town_road()
