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
	if not check(await vault(815,516), "step back behind the loading deck to recover the western approach"):return
	if not await take_wave_one() or not check(await wait_wave(2),"enter the second wave with the first two enemies already defeated"):return
	if not check(await vault(1110,536) and await walk(1040) and await land(616),"retreat over the central wagon into the other low lane with both enemies active"):return
	if not check(host.active.room.enemies.reserve_grub.motor.position.x>=1146,"the wagon separates the player from the reserve during withdrawal"):return
	if not check(await vault(1131,536),"climb the wagon from the sheltered low route"):return
	if not check(await vault(1338,453,Vector2(-.68,1),13) and await walk(1516) and await land(526) and await press_gate(east,1) and sealed(),"skip the enemies and actually collide with the closed eastern shutter"):return
	if not check(await vault(1436,453) and await walk(1208) and await land(616),"return below the lookout into the live reinforcement's patrol"):return
	var session:=host.active
	var rest:Dictionary=session.state.value.rest.duplicate(true)
	var cycle:int=session.state.value.cycle
	var rail: WorldShotRail = session.room.element_runtime.nodes.weighyard_shuttle
	if not check(await vault(1104,536) and await vault(1018,445), "retreat to the live cargo shuttle before failing"): return
	var home_position := session.player.position
	t.fire(Vector2.RIGHT)
	t.move(1)
	await ticks(8)
	t.move(0)
	for frame in 150:
		await physics_frame
		if rail.station == 1: break
	if not check(rail.station == 1 and rail.hit_packets.size() == 1 and session.player.position.x > home_position.x + 126,
			"real shot moves the shuttle and transports the player east before the failed attempt"): return
	# Leave the moved shuttle under live fire. Either the sentry can finish
	# the dismount or the surviving patrol can finish the fall.
	t.move(-1)
	for frame in 45:
		await physics_frame
		if not is_instance_valid(session) or host.active != session or session.controller.actor_resources.health.terminal: break
		if session.player.is_on_floor() and session.player.position.y > 500: break
	if not check(await wait_to_fall(session,"reserve_grub"),"live second-wave damage triggers death after the far station is reached"):return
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

func result_label() -> String:
	return "PLAINS P07 RETRY"

func session_alive(member: String) -> bool:
	var actor: EnemyActor = host.active.room.enemies[member]
	return not actor.health.terminal
