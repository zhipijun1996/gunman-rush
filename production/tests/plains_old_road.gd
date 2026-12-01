extends "res://tests/plains_ravine.gd"

func _initialize() -> void:
	run_all.call_deferred()

func run_all() -> void:
	await start_host()
	var ok:=verify(host.active!=null,"open the production adventure")
	if ok:ok=verify(await preload("res://tests/plains_start_input.gd").take_ground_gun(host),"acquire the starting gun")
	if ok:ok=await p04_west()
	if ok:ok=await hidden_road()
	if ok:
		var terrain:=room.room.get_node("TerrainComposer") as TerrainComposer
		for test_point:Vector2 in [Vector2(946,1050),Vector2(1091,1144),Vector2(909,1196),Vector2(939,1267)]:
			ok=verify(terrain.material_at(test_point,"")=="plains_exposed_subsoil","the tread and its inside corner share exposed regional subsoil") and ok
		ok=verify(terrain.material_at(Vector2(980,960),"")=="windchime_plains","surface grass belongs only to the outer bank") and ok
	if ok:
		ok=verify(room.state.value.gear_ids.carried.count("TG01")==1 and room.state.has("discover_p04_old_road_niche") and not room.services.ledger().owned.has("G02"),"the return retains the gear and its separate map discovery")
	if ok:
		await stop_host()
		slot="user://plains_old_road_evasion_%d.json"%Time.get_ticks_usec()
		await start_host()
		ok=verify(await preload("res://tests/plains_start_input.gd").take_ground_gun(host),"acquire the gun on a separate first visit")
		if ok:ok=await evade_cart_patrol()
	if not ok:verify(false,"finish both P04 routes and the alternate patrol approach")
	await stop_host()
	print("PLAINS OLD ROAD failures=",failures," checks=",checks)
	quit(1 if failures else 0)

func evade_cart_patrol() -> bool:
	if not await load_bank("P03","d003") or not await side("P04","d003",-1) or not await stand(925):return false
	var grub:EnemyActor=room.room.enemies.road_grub
	var initial_hp:=room.controller.actor_resources.health.current
	touch.move(-1)
	for i in 160:
		await physics_frame
		if actor.position.x-grub.motor.position.x < 102:break
	touch.jump(true)
	await ticks(16)
	touch.fire(Vector2(.85,1))
	if not verify(await walk(2968),"cross the patrol lane at running speed"):return false
	touch.jump(false)
	if not verify(await stand(925) and actor.position.x<grub.motor.position.x and not grub.health.terminal and room.controller.actor_resources.health.current==initial_hp,"recoil past the live patrol and land unhurt on the west side of it"):return false
	if not verify(await shoot_enemy("road_grub"),"clear the patrol from the opposite bank"):return false
	return verify(await walk(3350) and await side("P03","d003",1) and await stand(250),"retrace the eastern P04 apron into the P03 summit")
