extends "res://tests/world_shortcuts.gd"
## Exercise the actual room assembler and starting pistol, including surviving hits.
func run() -> void:
	check(catalog.load_locked().ok and catalog.load_bindings("res://config/imported_world/bindings.json").ok,"load world contract")
	var count := 0
	for id in ["P01","P02","P03","P04","P05","P09","P13","P18","P19"]:
		var s := await open_room(id,Storage.new())
		if s.room == null:
			await close(s)
			continue
		for key in s.room.enemies:
			var enemy: EnemyActor = s.room.enemies[key]
			var hp := 14 if enemy.definition.behavior_id in [&"charger",&"sentry",&"ground_fan_sentry"] else 9
			print("SPAWN ",id," ",key," ",enemy.health.current,"/",enemy.health.capacity)
			check(enemy.health.capacity == hp and enemy.health.current == hp,id+" "+key)
			count += 1
		if id in ["P02","P03"]:
			var target: EnemyActor = s.room.enemies["grass_verge_grub" if id=="P02" else "ridge_watch_sentry"]
			check(s.player.tuning.projectile_damage==5,id+" base attack")
			s.player.reset_at(target.motor.position + Vector2(-68,-6))
			await frames(7)
			var hits := 2 if id=="P02" else 3
			for shot in hits:
				var before := target.health.current
				s.controller.router.request_action(&"shoot_release",s.player.position.direction_to(target.motor.position))
				await frames(28)
				print("HIT ",id," ",before," -> ",target.health.current," ",s.player.position," ",target.motor.position)
				check(target.health.current==maxf(0,before-5) and target.health.terminal==(shot==hits-1),id+" round "+str(shot+1))
		await close(s)
	check(count==22,"resident plains encounter coverage")
	await check_saves()
	print("PLAINS HEALTH checks=",checks," failures=",failures," enemies=",count)
	quit(int(failures>0))

func check_saves() -> void:
	var store := Storage.new()
	var s := await open_room("P02",store)
	check(s.checkpoint(),"capture a real patrol record")
	await close(s)
	var records: Dictionary = store.saved.enemies
	records.grass_verge_grub.erase("capacity")
	records.grass_verge_grub.health = 3.0
	records.east_road_grub.erase("capacity")
	records.east_road_grub.health = 0.0
	s = await open_room("P02",store)
	check(s.room.enemies.grass_verge_grub.health.current == 9,"upgrade legacy full health")
	check(s.room.enemies.east_road_grub.health.terminal,"preserve legacy defeat")
	check(s.checkpoint(),"save upgraded enemies")
	await close(s)
	store.saved.enemies.grass_verge_grub.health = 3.0
	s = await open_room("P02",store)
	check(s.room.enemies.grass_verge_grub.health.current == 3,"preserve current wounded patrol")
	await close(s)
