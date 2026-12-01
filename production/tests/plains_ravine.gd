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
	if not room.state.value.receipts.has("income:scatter22_P03"):
		var before:=int(room.services.ledger().gold)
		await use()
		for i in 10:
			await ticks(30)
			for coin:Dictionary in room.room.loot.pickups:
				if not coin.claimed and coin.source=="chest:P03/scatter22_P03":
					await walk(coin.position.x)
					break
			if int(room.services.ledger().gold)==before+5:break
		if not verify(int(room.services.ledger().gold)==before+5,"sweep all five freight coins"):return false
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
	if not verify(await shoot_enemy("ridge_watch_sentry"),"counter the gallery sentry"):return false
	return await switch_winds()

func switch_winds()->bool:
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
	if not verify(await enter_wind(388,265),"jump from the gauge to the upper jet"):return false
	touch.fire(Vector2.LEFT)
	if not verify(await walk(382) and await stand(356),"reverse in the upper wind and catch the eastern shoulder"):return false
	if not verify(await walk(355) and await climb(273,250),"turn west and jump onto the old road"):return false
	if not verify(not room.controller.traversal.wall_enabled and await side("P04","d003",-1) and await stand(925),"walk through both aligned halves of d003"):return false
	mark("end")
	return true

func p03_east()->bool:
	if not await load_bank("P03","d002") or not await stand(2260):return false
	if not await walk(197) or not await climb(311,2260):return false
	if not await climb(470,2170):return false
	if not await walk(625) or not await stand(2320):return false
	if not verify(await shoot_enemy("ravine_floor_grub"),"clear the lower rut"):return false
	if not await walk(1104) or not await stand(2320):return false
	touch.jump(true);await ticks(21);touch.fire(Vector2.DOWN);await ticks(85);touch.jump(false)
	if not verify(not room.controller.traversal.wall_enabled and await stand(2320) and not room.state.value.receipts.has("wr_TG02"),"recoil alone returns to the hollow floor"):return false
	var candidate:=room.state.candidate();candidate.flags.append("W")
	if not verify(room.state.commit(candidate,room.state.revision) and room.controller.traversal.wall_enabled,"later W save enables wall contact"):return false
	mark("start")
	touch.move(1);touch.jump(true)
	var kicks:=0
	for i in 700:
		await physics_frame
		if actor.position.y<1438 and actor.position.x>1075:break
		var tr:=room.controller.traversal
		if tr.state==&"wall_attach" and tr.wall_ready:
			touch.jump(true);await ticks(1);touch.move(signf(tr.wall_normal));kicks+=1
	touch.move(1)
	if not verify(kicks>=3 and await walk(1160) and await stand(1450),"alternate between true stone faces to reach the east shelf"):return false
	touch.jump(false)
	await use()
	if not verify(room.state.value.gear_ids.carried.count("TG02")==1,"actively collect TG02 on the ledge"):return false
	if room.acquisition.active:await room.acquisition.finished
	mark("relic")
	if not verify(await side("P13","d017",1) and await side("P03","d017",-1),"ordinary d017 works both ways"):return false
	if not verify(await walk(1090) and await stand(2320),"drop from W shelf into safe field rut"):return false
	mark("end")
	return true

func turnpike() -> bool:
	var beam:WorldRotatingBeam=room.room.element_runtime.nodes.turnpike_leaf
	if not verify(await walk(2960) and await stand(925) and beam.pose==0,"face the raised bridge from the safe east lane"):return false
	# A normal jump at the folded leaf lands on the rescue shelf without crossing.
	if not await walk(2918):return false
	touch.move(-1);touch.jump(true);await ticks(28);touch.jump(false)
	if not await walk(2775):return false
	if not verify(await stand(1047) and beam.pose==0,"miss the raised bridge and recover on the ditch floor"):return false
	if not await walk(2784) or not await climb(2850,987) or not await climb(2938,925):return false
	mark("axle")
	touch.fire(actor.position.direction_to(beam.global_position))
	await ticks(62)
	if not verify(beam.pose==1,"shoot the axle from the east return lip to deploy the leaf"):return false
	if not await walk(2911) or not verify(await climb(2800,826),"jump from the east lane onto the lowered leaf"):return false
	if not verify(await walk(2635) and await stand(839),"cross its full length onto the high west road"):return false
	mark("bridge")
	return true

func p04_west()->bool:
	if not await load_bank("P03","d003") or not verify(await side("P04","d003",-1) and await stand(925),"walk west from the summit into P04"):return false
	mark("start")
	if not verify(await walk(3280) and await shoot_enemy("road_grub"),"shoot or retreat on the long eastern bank"):return false
	if not await turnpike():return false
	if not await walk(2550) or not await climb(2440,762):return false
	if not await walk(2398) or not await climb(2290,692):return false
	if not verify(await walk(2130) and await shoot_enemy("bridge_scout"),"separate scout defends the upper field road"):return false
	if not await walk(2050):return false
	touch.jump(true);await ticks(19);touch.jump(false)
	if not verify(await stand(623) and await walk(2008),"mount the timber launch rail"):return false
	if not verify(await jump(1858,412,Vector2(.52,1),14),"diagonal recoil catches the western beam"):return false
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

func hidden_road()->bool:
	if not await load_bank("P04","d004") or not await stand(425):return false
	if not await walk(875) or not await stand(682):return false
	if not await walk(1072) or not await stand(682):return false
	mark("start")
	if not verify(await walk(1158) and await stand(774),"step down from the bridge onto the first pier"):return false
	if not verify(await walk(1064) and await stand(858) and await walk(974) and await stand(940),"follow the timber marks below the deck"):return false
	if not verify(not room.state.has("discover_p04_old_road_niche") and await walk(921) and await stand(1030) and room.state.has("discover_p04_old_road_niche"),"walking through grass reveals the culvert on its own shelf"):return false
	if not verify(await walk(984) and await stand(1124),"turn onto the lower east shelf"):return false
	if not verify(await walk(900) and await stand(1176) and await walk(931) and await stand(1247),"return west to the last stable lip"):return false
	if not verify(await walk(1000) and await cross("P17","d010"),"descend from the middle of the throat"):return false
	if not await walk(475):return false
	touch.jump(true)
	if not verify(await cross("P04","d010") and await stand(1247),"jump back to the west return sill"):return false
	if not verify(await walk(934) and await climb(883,1176),"jump west onto the first return shoulder"):return false
	if not verify(await walk(902) and await climb(980,1124),"jump east from the shoulder over the throat"):return false
	if not await walk(1012):return false
	touch.jump(true);await ticks(12)
	var returned:=await walk(906)
	touch.jump(false)
	if not verify(returned and await stand(1030),"jump west onto the grass entrance"):return false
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
