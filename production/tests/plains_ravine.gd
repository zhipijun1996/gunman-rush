extends "res://tests/plains_route_driver.gd"
## Simulate real fingers on the exported host. Both monetary sites remain independent of the two doors.
var room:OrdinaryRoomSession:
	get: return host.active
var actor:PlayerMotor:
	get:return room.player

func verify(ok:bool,message:String)->bool:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL OLD ROADS ",message," ",room.room.room_id if host.active else "", " ",actor.position if host.active else Vector2.ZERO," ",host.last_error)
	return ok

func mark(key:String)->void:
	print("ROAD_FRAME ",key," ",Engine.get_process_frames()," ",room.room.room_id," ",actor.position)

func load_bank(id:String,edge:String)->bool:
	host.enter_room(id,edge)
	await ticks(12)
	return verify(host.active!=null and room.room.room_id==id and host.last_error.is_empty(),"load "+id+" through "+edge)

func use()->void:
	touch.tap(touch.controls.interact_center)
	await ticks(8)

func climb(x:float,y:float)->bool:
	var start:=Engine.get_physics_frames()
	touch.move(signf(x-actor.position.x))
	touch.jump(true)
	var reached:=await walk(x)
	await ticks(maxi(0,24-(Engine.get_physics_frames()-start)))
	touch.jump(false)
	return reached and await stand(y) and await walk(x)

func shoot_enemy(id:String)->bool:
	var foe:EnemyActor=room.room.enemies[id]
	for i in 12:
		if foe.health.terminal:return true
		touch.fire(actor.position.direction_to(foe.motor.position))
		await ticks(23)
	return foe.health.terminal

func on_dock(haul:WorldMovingPlatform,dock:int)->bool:
	for i in 600:
		await physics_frame
		if is_equal_approx(haul.dock_progress,float(dock)):return true
	print("HAUL BLOCKED ",haul.origin," pos=",haul.position," progress=",haul.dock_progress," target=",haul.target_dock," player=",actor.position)
	return false

func ride_to_quay()->bool:
	if not verify(await walk(197) and await climb(302,2260),"old loading yard"):return false
	if not verify(await climb(403,2170),"reach the freight shelf"):return false
	var haul:WorldMovingPlatform=room.room.element_runtime.nodes.field_haul
	if not await walk(482):return false
	await use()
	if not verify(await on_dock(haul,0),"recall freight carrier"):return false
	if not verify(await walk(583) and haul.carries_player(),"walk aboard empty carrier"):return false
	await use()
	if not verify(await on_dock(haul,1) and haul.carries_player(),"ride to the opposite unloading station"):return false
	return verify(await walk(814) and await stand(1530),"step onto the stable quay")

func enter_wind(exit_height:int,x:=407)->bool:
	if not await walk(x):return false
	touch.jump(true)
	for i in 240:
		await physics_frame
		if actor.position.y<=exit_height:
			touch.jump(false)
			return true
	touch.jump(false)
	return false

func p03_main()->bool:
	if not await load_bank("P02","d002") or not verify(await side("P03","d002",1) and await stand(2260),"walk into the valley through d002"):return false
	mark("start")
	if not await ride_to_quay():return false
	mark("quay")
	touch.move(1)
	await ticks(60)
	touch.move(0)
	if not verify(actor.position.x<918 and not room.controller.traversal.wall_enabled and not room.state.value.receipts.has("wr_TG02"),"the real divider stops a direct crossing from the high unloading road"):return false
	if not await walk(740) or not verify(await climb(637,1434),"take the western shoulder from the quay"):return false
	if not await walk(565) or not verify(await climb(471,1344),"reach watch gallery"):return false
	return await switch_winds()

func supported_wind_source(id: String) -> bool:
	var footprint := FixedWorldProvider.rect(host.active_doc.entities[id].properties.bounds)
	var mounted := false
	for node in room.room.get_children():
		if node is WorldEnvironmentZone and node.mode == "wind" and node.bounds.is_equal_approx(footprint):
			mounted = node.wind_direction.is_equal_approx(Vector2.UP) and node.wind_at(footprint.get_center()).y<0
	if not mounted:return false
	var space := actor.get_world_2d().direct_space_state
	for fraction: float in [.15,.5,.85]:
		var foot := Vector2(lerpf(footprint.position.x,footprint.end.x,fraction),footprint.end.y)
		var ray := PhysicsRayQueryParameters2D.create(foot-Vector2(0,12),foot+Vector2(0,12),1,[actor.get_rid()])
		var hit := space.intersect_ray(ray)
		if hit.is_empty() or absf(Vector2(hit.position).y-foot.y)>1 or Vector2(hit.normal).y>-.95:
			return false
	return true

func switch_winds()->bool:
	if not verify(supported_wind_source("cut_wind") and supported_wind_source("return_jet"),"each wind mouth meets a real floor across its full grille"):return false
	if not await walk(482):return false
	touch.jump(true)
	var ordinary_apex:=actor.position.y
	for frame in 55:
		await physics_frame
		ordinary_apex=minf(ordinary_apex,actor.position.y)
	touch.jump(false)
	if not verify(ordinary_apex>1060 and await stand(1344),"ordinary jump outside the lower air current returns to the gallery"):return false
	mark("lower_vent")
	if not verify(await enter_wind(1100),"the lower vent lifts above ordinary jump height"):return false
	if not verify(await walk(506) and await stand(1042),"leave the current early and rest on the short eastern wind shoulder"):return false
	if not verify(await enter_wind(897),"rise into the lower jet"):return false
	var closest:=INF
	var touches_hood:=false
	for i in 36:
		await physics_frame
		closest=minf(closest,actor.position.y)
		touches_hood = touches_hood or actor.is_on_ceiling()
	if not verify((touches_hood or absf(closest-(819+18))<1) and actor.position.y>819,"pushing straight up meets the solid stone hood"):return false
	if not verify(await walk(331) and await stand(932),"leave the rising stream to the west beneath the stone hood"):return false
	mark("windbreak")
	var foe:EnemyActor=room.room.enemies.ridge_watch_sentry
	if not verify(not clear_aim(foe),"stone hood protects the lower west wind gauge from the gunner"):return false
	if not verify(await enter_wind(701,265) and await walk(190) and await stand(718),"leave the jet on the west firing shelf"):return false
	if not verify(clear_aim(foe) and actor.position.distance_to(foe.motor.position)<=actor.tuning.projectile_range,"the opposing alcoves share a firing line within the original pistol range"):return false
	mark("firing_window")
	for i in 95:
		if foe.attack_behavior._serial>0:break
		await physics_frame
	if not verify(foe.attack_behavior._serial>0,"the live sentry fires into the shared window"):return false
	if not verify(await shoot_enemy("ridge_watch_sentry"),"shoot through the alcove mouth from the firing ledge"):return false
	if not verify(await enter_wind(388,263),"return from the firing shelf to the upper jet"):return false
	touch.fire(Vector2.LEFT)
	if not verify(await walk(382) and await stand(356),"reverse in the upper wind and catch the eastern shoulder"):return false
	if not verify(not room.room.enemies.orchard_grub.health.terminal and not room.room.enemies.crown_outrider.health.terminal and not room.state.value.receipts.has("income:scatter22_P03"),"neither reward-route enemy nor chest is required on the west road"):return false
	if not await leave_for_old_road():return false
	mark("bypass")
	if not verify(await side("P03","d003",1) and await stand(250) and await walk(380) and await stand(356),"return from P04 and descend to the optional branch"):return false
	if not await crest_cache() or not await leave_for_old_road():return false
	mark("end")
	return true

func leave_for_old_road()->bool:
	if not verify(await walk(355) and await climb(273,250),"turn west and jump onto the old road"):return false
	if not verify(not room.controller.traversal.wall_enabled and await side("P04","d003",-1) and await stand(925),"walk through both aligned halves of d003"):return false
	return true

func clear_aim(foe:EnemyActor)->bool:
	var ray:=PhysicsRayQueryParameters2D.create(actor.position,foe.motor.position,1,[actor.get_rid(),foe.motor.get_rid()])
	return actor.get_world_2d().direct_space_state.intersect_ray(ray).is_empty()

func crest_cache()->bool:
	if not await walk(550):return false
	mark("upper_cut")
	touch.move(1);touch.jump(true)
	await ticks(27);touch.jump(false)
	if not verify(await walk(792) and await stand(486),"a plain jump misses the east chest and settles on the catch floor"):return false
	if not verify(await walk(654) and await climb(607,413) and await climb(547,356),"the basin has a walkable two-jump return to the launch bank"):return false
	if not verify(await jump(884,258,Vector2(-.82,1),19),"diagonal gun recoil carries the second jump to the east chest bank"):return false
	mark("basin_landing")
	var grub:EnemyActor=room.room.enemies.orchard_grub
	if not verify(actor.position.distance_to(grub.motor.position)>32 and not grub.health.terminal and await walk(961) and await defend_firing_position(grub),"land clear of the patrolling field grub and counter from the basin rim"):return false
	if not verify(await walk(1064) and await climb(1151,174),"step up onto the middle shoulder beyond the old chest position"):return false
	var guard:EnemyActor=room.room.enemies.crown_outrider
	if not verify(not clear_aim(guard),"the shoulder screens the climber from the crown charger's attack"):return false
	var phases:Array[StringName]=[]
	guard.attack_behavior.state_changed.connect(func(state:StringName):phases.append(state))
	if not await walk(1169):return false
	for i in 200:
		if guard.motor.position.x>1310:break
		await physics_frame
	if not verify(await climb(1235,92),"jump from cover to the upper field where the outrider can see the player"):return false
	for i in 100:
		if &"attack" in phases:break
		await physics_frame
	if not verify(&"telegraph" in phases and &"attack" in phases,"the upland outrider warns and rushes along the chest terrace"):return false
	mark("crest_guard")
	if not verify(await jump(1340,92),"clear the charge by jumping over the outrider to the reward side"):return false
	if not verify(await defend_firing_position(guard),"counter the outrider separately from the lower patrol"):return false
	if not verify(await walk(1341) and await stand(92),"walk up to the crest chest on its own far shoulder"):return false
	mark("upper_cache")
	var before:=int(room.services.ledger().gold)
	var other_coins:=unclaimed_except_chest()
	await use()
	for i in 12:
		await ticks(22)
		for coin:Dictionary in room.room.loot.pickups:
			if not coin.claimed and coin.source=="chest:P03/scatter22_P03":
				await walk(coin.position.x)
				break
		if int(room.services.ledger().gold)==before+5+other_coins-unclaimed_except_chest():break
	if not verify(int(room.services.ledger().gold)==before+5+other_coins-unclaimed_except_chest() and room.state.value.receipts.has("income:scatter22_P03"),"opening the old crest chest accounts for all five locked-map coins"):return false
	if not verify(await walk(1187) and await stand(174) and await walk(1081) and await stand(258),"walk back down both crown terraces after collection"):return false
	return verify(await walk(808) and await stand(486) and await walk(654) and await climb(605,413) and await climb(550,356),"return to the main road with the chest collected")

func defend_firing_position(enemy:EnemyActor)->bool:
	# The gun also moves the player. Keep a real thumb on the stick while
	# firing from a field edge rather than letting the recoil fall into the pool.
	for shot in 10:
		if enemy.health.terminal:return true
		var direction:=actor.position.direction_to(enemy.motor.position)
		touch.move(signf(direction.x))
		touch.fire(direction)
		await ticks(14)
		touch.move(0)
		await ticks(9)
	return enemy.health.terminal

func unclaimed_except_chest()->int:
	var total:=0
	for coin:Dictionary in room.services.ledger().drops.values():
		if coin.source!="chest:P03/scatter22_P03":total+=int(coin.amount)
	return total

func p03_east()->bool:
	if not await load_bank("P03","d002") or not await stand(2260):return false
	if not await walk(197) or not await climb(311,2260):return false
	if not await climb(470,2170):return false
	mark("wash_entry")
	if not verify(await walk(751) and await stand(2734),"walk off the freight deck and the rail end into the dry wash"):return false
	mark("wash")
	if not verify(await shoot_enemy("ravine_floor_grub"),"counter the patrol across the cyclic grate"):return false
	if not verify(await pass_grate(937),"wait for a real retraction and cross the exposed wash floor"):return false
	if not verify(await climb(1033,2650) and await climb(1101,2566) and await climb(1179,2480),"the ground route climbs the entire opposite bank"):return false
	if not verify(await walk(1211) and await climb(1167,2372),"turn west onto the east servicing platform from below"):return false
	if not verify(await walk(1114) and await jump(1170,2246,Vector2(-.20,1),16),"recoil past the dock lip and reach the same W entrance without using the trolley"):return false
	if not verify(await walk(1106) and await stand(2372) and await walk(1212) and await stand(2480),"descend from the east dock over the service bay"):return false
	if not verify(await walk(947) and await stand(2734) and await pass_grate(747),"cross the grate again in its next safe interval"):return false
	if not verify(await walk(629) and await climb(566,2658) and await climb(492,2576),"missed freight crossing has climbable west bank return steps"):return false
	if not verify(await climb(413,2492) and await climb(337,2412) and await climb(261,2336) and await climb(194,2260),"the west bank climbs back to the original valley entry"):return false
	if not verify(await climb(311,2260) and await climb(470,2170) and await walk(665) and await stand(2554),"drop onto the real rail car above the grate"):return false
	mark("rail")
	if not verify(await push_trolley(1) and await push_trolley(2),"two actual sidearm impacts carry the rider to the east switchback dock"):return false
	if not verify(await walk(1174) and await stand(2246),"walk from the carriage to the climbing entrance"):return false
	touch.jump(true);await ticks(21);touch.fire(Vector2.DOWN);await ticks(85);touch.jump(false)
	if not verify(not room.controller.traversal.wall_enabled and await stand(2246) and not room.state.value.receipts.has("wr_TG02"),"recoil alone returns to the east dock below both walls"):return false
	var candidate:=room.state.candidate();candidate.flags.append("W")
	if not verify(room.state.commit(candidate,room.state.revision) and room.controller.traversal.wall_enabled,"later W save enables wall contact"):return false
	mark("start")
	touch.move(1);touch.jump(true)
	var kicks:=0
	for i in 760:
		await physics_frame
		if actor.position.y<1438 and actor.position.x>1150:break
		var tr:=room.controller.traversal
		if tr.state==&"wall_attach" and tr.wall_ready:
			touch.jump(true);await ticks(1);touch.move(signf(tr.wall_normal));kicks+=1
	touch.move(1)
	if not verify(kicks>=3 and await walk(1260) and await stand(1450),"alternate between the true east gully faces to reach the shelf"):return false
	touch.jump(false)
	await use()
	if not verify(room.state.value.gear_ids.carried.count("TG02")==1,"actively collect TG02 on the ledge"):return false
	if room.acquisition.active:await room.acquisition.finished
	mark("relic")
	if not verify(await side("P13","d017",1) and await side("P03","d017",-1),"ordinary d017 works both ways"):return false
	if not verify(await walk(1173) and await stand(2246),"drop down from the east wall gate onto the actual rail landing"):return false
	mark("root_refuge")
	if not verify(await walk(1081) and await stand(2372),"the service scaffold catches the return even when the trolley is on the opposite bank"):return false
	if not verify(await walk(1175) and await walk(1212) and await stand(2480) and await walk(1110) and await stand(2566),"switch back along the graded eastern bank"):return false
	if not verify(await shoot_enemy("ravine_floor_grub") and await walk(935) and await stand(2734) and await pass_grate(747) and await walk(629),"return through the grounded wash and its real safe window"):return false
	if not verify(await climb(566,2658) and await climb(492,2576) and await climb(413,2492) and await climb(337,2412) and await climb(261,2336) and await climb(194,2260) and await side("P02","d002",-1),"exit the valley through the same foot door after the return"):return false
	mark("end")
	return true

func pass_grate(x:float)->bool:
	var grate:WorldRetractingSpikes=room.room.element_runtime.nodes.wash_grate
	var saw_exposed:=false
	for i in 420:
		await physics_frame
		saw_exposed=saw_exposed or grate.extension()>.95
		if saw_exposed and grate.phase=="retracted" and grate.elapsed<.15:
			var hp:=room.controller.actor_resources.health.current
			return await walk(x) and await stand(2734) and room.controller.actor_resources.health.current==hp
	return false

func push_trolley(dock:int)->bool:
	var rail:WorldShotRail=room.room.element_runtime.nodes.sluice_trolley
	if not rail.carries_player():return false
	var step:=signi(dock-rail.station)
	if not await walk(rail.position.x+step*24):return false
	touch.move(step)
	touch.fire(actor.position.direction_to(rail.position+Vector2(58*step,-25)))
	for i in 185:
		await physics_frame
		var dx:=rail.position.x-actor.position.x
		touch.move(signf(dx) if absf(dx)>10 else 0.0)
		if rail.station==dock and rail.settle_remaining<=0:
			touch.move(0)
			return rail.carries_player()
	print("rail did not settle: ",rail.element_state()," at ",rail.position," rider ",actor.position)
	return false

func take_old_road() -> bool:
	if not verify(await walk(2800) and await climb(2710,844),"leave the cart road and jump up the first level orchard bank"):return false
	if not verify(await walk(2577) and await climb(2457,764),"jump up to the resting place above the orchard fence"):return false
	return verify(await walk(2372) and await climb(2280,692),"ordinary movement reaches the upper field road")

func p04_west()->bool:
	if not await load_bank("P03","d003") or not verify(await side("P04","d003",-1) and await stand(925),"walk west from the summit into P04"):return false
	mark("start")
	if not verify(await walk(3280) and await shoot_enemy("road_grub"),"shoot or retreat on the long eastern bank"):return false
	if not await take_old_road():return false
	if not verify(await walk(2130) and await shoot_enemy("bridge_scout"),"separate scout defends the upper field road"):return false
	if not await walk(2050):return false
	touch.jump(true);await ticks(19);touch.jump(false)
	if not verify(await stand(623) and await walk(2030),"mount the timber launch rail"):return false
	if not verify(await jump(1864,376,Vector2(.2,1),20),"diagonal recoil catches the western beam"):return false
	if not verify(await walk(1892) and await climb(2043,299),"reverse the jump to the actual gear"):return false
	await use()
	if not verify(room.state.value.gear_ids.carried.count("TG01")==1,"collect high gear independently"):return false
	if room.acquisition.active:await room.acquisition.finished
	mark("gear")
	if not await walk(1930) or not await stand(692):return false
	if not await walk(1252) or not verify(await climb(1080,682),"cross the break on the upper bridge"):return false
	if not await walk(841) or not await climb(785,670):return false
	if not await walk(775) or not await climb(700,581):return false
	if not await walk(664) or not await climb(574,503):return false
	if not await walk(517) or not await climb(428,425):return false
	if not verify(not room.state.has("discover_p04_old_road_niche") and await side("P05","d004",-1) and await stand(700),"main road reaches the forest side without opening the culvert"):return false
	mark("end")
	return true

func grass_frame(_phase: String) -> void:
	pass

func grass_at(point: Vector2) -> float:
	return preload("res://tests/p04_grass_approach.gd").opacity(room.room.element_runtime.nodes.grass_screen,point)

func on_bank(id:String) -> bool:
	return verify(preload("res://tests/p04_grass_approach.gd").supported_only_by(actor,id),"only "+id+" carries the feet here")

func step_into_cover() -> bool:
	var partial:=false
	touch.move(-1)
	for i in 100:
		await physics_frame
		if actor.position.x<=975:touch.move(0)
		var alpha:=grass_at(Vector2(932,985))
		if not partial and alpha>.12 and alpha<.88:
			partial=true
			print("CULVERT_FADE active=",alpha," at=",actor.position)
			await grass_frame("opening")
		if actor.position.x<=975 and actor.is_on_floor() and absf(actor.position.y-940)<1:
			return partial and on_bank("east_meadow_road")
	touch.move(0)
	return false

func hidden_road()->bool:
	if room.room.room_id!="P05" and not await load_bank("P05","d004"):return false
	if not verify(await side("P04","d004",1) and await stand(425),"walk back from the forest junction through d004 onto the bridge approach"):return false
	if not await walk(875) or not await stand(682):return false
	if not await walk(1072) or not await stand(682):return false
	mark("start")
	if not verify(await walk(1158) and await stand(774) and on_bank("east_meadow_road"),"step down from the bridge onto the first pier"):return false
	if not verify(await walk(1064) and await stand(858) and on_bank("east_meadow_road"),"look down from the first grass shoulder"):return false
	await ticks(24)
	if not verify(grass_at(Vector2(925,1041))>.98 and grass_at(Vector2(980,1100))>.98 and grass_at(Vector2(999,1234))>.98 and not room.state.has("discover_p04_old_road_niche"),"ordinary opaque sod conceals the whole well from above"):return false
	if not verify(grass_at(Vector2(960,957))<.01 and grass_at(Vector2(946,1060))>.98,"real east turf has a single crown and closed earth hides the underground west rim"):return false
	await grass_frame("closed")
	if not verify(await step_into_cover(),"observe the partial fade while stepping onto the connected east bank"):return false
	if not verify(not room.state.has("discover_p04_old_road_niche") and await walk(921) and await stand(1030) and on_bank("west_field") and room.state.has("discover_p04_old_road_niche"),"walking through grass reveals the culvert on its own shelf"):return false
	await ticks(20)
	if not verify(grass_at(Vector2(925,1041))<.08 and grass_at(Vector2(980,1100))<.08 and grass_at(Vector2(999,1234))>.98,"only nearby turf opens over the actual entrance and successive stone tread"):return false
	await grass_frame("open")
	if not verify(await walk(984) and await stand(1124) and on_bank("east_meadow_road"),"turn onto the natural lower east shelf"):return false
	await ticks(12)
	await grass_frame("inside")
	if not verify(await walk(900) and await stand(1176) and on_bank("west_field") and await walk(931) and await stand(1247) and on_bank("west_field"),"descend along the west bank to the last stable lip"):return false
	if not verify(await walk(1000) and await cross("P17","d010"),"descend from the middle of the throat"):return false
	if not await walk(475):return false
	touch.jump(true)
	if not verify(await cross("P04","d010") and await stand(1247) and on_bank("west_field"),"jump back to the west bank above the paired doorway"):return false
	await ticks(12)
	await grass_frame("return-sill")
	if not verify(await walk(934) and await climb(883,1176),"jump west onto the first return shoulder"):return false
	if not verify(await walk(902) and await climb(980,1124),"jump east from the shoulder over the throat"):return false
	if not verify(await walk(1002) and await climb(906,1030),"jump west from the east clay shelf onto the grass entrance"):return false
	await ticks(24)
	if not verify(grass_at(Vector2(925,1041))<.08,"return path reopens around the player's feet"):return false
	await grass_frame("return")
	if not verify(await climb(991,940) and await walk(1007) and await climb(1070,858),"climb from the well mouth to the outer grass shoulder"):return false
	await ticks(24)
	if not verify(grass_at(Vector2(925,1041))>.98 and room.state.has("discover_p04_old_road_niche"),"turf closes after the return and discovery persists"):return false
	await grass_frame("closed-again")
	mark("end")
	return true

func drive(mode:String)->bool:
	match mode:
		"P03":return await p03_main()
		"east":return await p03_east()
		"P04":return await p04_west()
		"hidden":return await hidden_road()
	return false

func run_mode(mode:String)->void:
	await start_host()
	var ok:=verify(host.active!=null,"production startup")
	if ok:ok=verify(await preload("res://tests/plains_start_input.gd").take_ground_gun(host),"pick up the real starting weapon")
	if ok:
		if mode=="campaign":
			ok=await p03_main() and await p03_east()
		else:
			ok=await drive(mode)
	if not ok:verify(false,"finish "+mode)
	await ticks(18)
	await stop_host()
	if mode=="campaign":print("PLAINS RAVINE failures=",failures)
	else:print("V43 ROADS ",mode," failures=",failures)
	quit(1 if failures else 0)

func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	run_mode.call_deferred(args[0] if args.size()>0 else "campaign")
