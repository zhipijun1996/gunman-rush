extends "res://tests/plains_p07.gd"
## Let actual enemy contact defeat the player, then use the ordinary death and entry flows.
func wait_to_fall(session:OrdinaryRoomSession,enemy_id:String)->bool:
	for frame in 2400:
		await physics_frame
		if not is_instance_valid(session) or host.active!=session:return true
		if session.controller.actor_resources.health.terminal or host.crossing:
			t.move(0)
			return true
		if session.room.enemies.has(enemy_id):
			var actor:EnemyActor=session.room.enemies[enemy_id]
			var dx:=actor.motor.position.x-session.player.position.x
			t.move(signf(dx) if absf(dx)>3 else 0)
	t.move(0)
	return false

func begin_fight() -> bool:
	if not check(await walk(178) and await land(502), "safe west bank before the cart inspection berth"):
		return false
	if not check(await vault(363,496) and not fight.battle_active(), "board the raised timber deck before committing"):
		return false
	if not check(await walk(452) and await vault(601,516), "cross from the loading deck onto the courtyard lip"):
		return false
	if not await walk(825):
		return check(false, "walk inside the courtyard")
	await ticks(3)
	return check(sealed() and fight.battle_active(), "upper approach joins the same sealed encounter")

func play()->void:
	if not await approach():return
	if not check(await walk(150) and await cross("P06",-1,"d006") and await land(852),"before committing the player can return to P06"):return
	if not await enter_vestibule() or not await begin_fight():return
	if not check(await press_gate(west,-1) and sealed(),"engaged west gate collides with the moving motor"):return
	t.move(-1)
	t.jump(true)
	for frame in 76:
		if frame==21:t.fire(Vector2.DOWN)
		await physics_frame
		if host.active.room.room_id!="P07" or host.active.player.position.x<west.bounds.end.x:
			t.jump(false);t.move(0)
			check(false,"recoil crosses the closed west shutter")
			return
	t.move(0);t.jump(false)
	if not check(await land(516) and sealed(),"full jump and a timed downward shot cannot escape above the closed west gate"):return
	if not check(await wait_wave(1),"the first group spawns"):return
	if not check(await walk(824) and await vault(954,445), "first-wave shuttle at its home stop reached from the inner gate bank with a normal jump"):return
	if not check(sealed() and fight.battle_active() and session_alive("coach_road_grub") and session_alive("east_road_grub"), "reading both approaches from the deck leaves all enemies active"):return
	var loaded_rail:WorldShotRail=host.active.room.element_runtime.nodes.weighyard_shuttle
	if not check(await walk(1010) and await ride(loaded_rail,1), "operate and leave the shuttle at the far station before failing"):return
	if not check(await walk(1105) and await land(616),"drop to the unobstructed center floor and return west below the shuttle"):return
	if not await take_wave_one() or not check(await wait_wave(2),"enter the second wave with the first two enemies already defeated"):return
	if not check(await fire_on("reserve_grub") and await fire_on("yard_hopper"),"pick off both ground reinforcements while the high lookout keeps the arena sealed"):return
	if not check(await walk(1168) and await vault(1346,453,Vector2(-.40,1),15) and await walk(1516) and await land(526) and await press_gate(east,1) and sealed(),"the closed eastern shutter blocks the player while the surviving high sentry is active"):return
	if not check(await vault(1436,453),"return to the live lookout before defeat"):return
	var session:=host.active
	var rest:Dictionary=session.state.value.rest.duplicate(true)
	var cycle:int=session.state.value.cycle
	if not check(loaded_rail.station == 1, "far rail state still belongs to this uncompleted encounter"):return
	if not check(await wait_to_fall(session,"ridge_lookout"),"live second-wave damage triggers death after the far station is reached"):return
	for frame in 700:
		await physics_frame
		if host.active!=session and not host.crossing and host.active.controller.active:break
	if not check(host.active!=session and not host.crossing and host.active.room.room_id==rest.room and host.active.player.position.distance_to(FixedWorldProvider.point(rest.point))<3 and host.active.state.value.cycle==cycle+1,"the death transition restores control at the actual saved rest point"):return
	if not check(not host.active.state.has("encounter_P07_clear") and host.active.services.ledger().gold==0,"dying before victory does not grant the flag or coins"):return
	# Shorten retracing the already-cleared P01–P06 world exactly as in the main replay.
	if not await start_at_p06():return
	if not check(await walk(140) and await cross("P06",-1,"d006") and await land(852),"after death the new approach can back out before the trigger"):return
	if not await enter_vestibule() or not await begin_fight() or not await wait_wave(1):return
	for id:String in fight.waves[0]:
		var enemy:EnemyActor=host.active.room.enemies[id]
		if not check(not enemy.health.terminal and is_equal_approx(enemy.health.current,enemy.health.capacity),"retry creates a fresh live first-wave member "+id):return
	var reset_rail: WorldShotRail = host.active.room.element_runtime.nodes.weighyard_shuttle
	check(reset_rail.station == 0 and reset_rail.destination == 0 and reset_rail.position.is_equal_approx(reset_rail.origin), "death restores the cargo shuttle to the western pickup station")
	check(not host.active.room.enemies.has("ridge_lookout") and sealed(),"retry begins at the first warning with the second formation pending")

	await clear_on_foot(reset_rail)

func clear_on_foot(reset_rail:WorldShotRail)->void:
	if not await take_wave_one() or not await wait_wave(2):return
	var session_retry:=host.active
	var low:EnemyActor=session_retry.room.enemies.reserve_grub
	if not check(await fire_on("yard_hopper"),"face west and defeat the additional jumper after retrying from a fresh first wave"):return
	if not check(await walk(1168) and await fire_on("reserve_grub"),"without firing either plate, face and defeat the low reinforcement on its own lane"):return
	if not check(await walk(1204) and await vault(1284,547) and await vault(1437,453,Vector2(-.35,1),12),"with the patrol down, climb the lower step and recoil over the lookout to its far flank"):return
	var high:EnemyActor=session_retry.room.enemies.ridge_lookout
	for shot in 8:
		if high.health.terminal:break
		if session_retry.player.position.x>1461:
			if not check(await vault(1436,453),"jump back from the east gate bank to the gunner shoulder"):return
		if not check(await walk(1438) and await land(453),"regain an east-bank firing position outside the lookout's contact radius"):return
		t.fire(session_retry.player.position.direction_to(high.motor.position))
		await ticks(19)
		if not check(is_instance_valid(session_retry) and session_retry==host.active and not session_retry.controller.actor_resources.health.terminal,"survive the mobile exchange at the gunner bank"):return
		print("DIRECT SHOT player=",session_retry.player.position," lookout=",high.motor.position," hp=",high.health.current)
	if not check(high.health.terminal and low.health.terminal and reset_rail.hit_packets.is_empty() and reset_rail.station==0,
			"the initial pistol also defeats the entire second wave without touching a rail plate"):return
	await ticks(15)
	if not check(raised() and await walk(1864) and await land(578),"the alternate combat route opens both shutters"):return
	t.tap(t.controls.interact_center)
	await ticks(18)
	check(session_retry.state.has("encounter_P07_clear") and session_retry.services.ledger().gold==35,
			"the direct route earns the same single 35-coin payment")

func result_label() -> String:
	return "PLAINS P07 RETRY"

func session_alive(member: String) -> bool:
	var actor: EnemyActor = host.active.room.enemies[member]
	return not actor.health.terminal
