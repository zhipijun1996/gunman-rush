extends "res://tests/plains_route_driver.gd"
## Starts each excursion at its receiving apron. All subsequent movement and
## door crossings use on-screen controls and the registered world host.
var session: OrdinaryRoomSession:
	get: return host.active

func verify(ok: bool, step: String) -> bool:
	checks += 1
	print("RIDGE ",ok," ",step," ",session.room.room_id," ",session.player.position," ",host.last_error)
	if not ok: failures+=1
	return ok

func begin(id: String, edge: String, wall := true) -> bool:
	await start_host()
	var s := session.state
	var next := s.candidate()
	for flag in (["gun","W"] if wall else ["gun"]):
		if flag not in next.flags: next.flags.append(flag)
	if not s.commit(next,s.revision): return false
	host.enter_room(id,edge)
	await ticks(18)
	return verify(session.room.room_id==id and session.player.is_on_floor() and host.last_error.is_empty(),"receiving bank "+id+"/"+edge)

func interact() -> void:
	touch.interact()
	await ticks(8)

func step_up(x: float, y: float) -> bool:
	var start:=Engine.get_physics_frames()
	touch.move(signf(x-session.player.position.x))
	touch.jump(true)
	var reached:=await walk(x)
	await ticks(maxi(0,24-(Engine.get_physics_frames()-start)))
	touch.jump(false)
	return verify(reached and await stand(y),"standing on "+str(Vector2(x,y)))

func shoot(id: String) -> bool:
	var enemy: EnemyActor=session.room.enemies[id]
	for burst in 20:
		if enemy.health.terminal: return true
		var direction:=session.player.position.direction_to(enemy.motor.position)
		touch.move(signf(direction.x))
		touch.fire(direction)
		await ticks(21)
		touch.move(0)
		await ticks(2)
		if not is_instance_valid(enemy): return false
	return enemy.health.terminal

func marker(label: String) -> void:
	print("RIDGE_FRAME ",label," ",Engine.get_process_frames())

func creek_road() -> bool:
	if not await begin("P13","d017"): return false
	if not await side("P03","d017",-1) or not await side("P13","d017",1): return verify(false,"P03 ledge round trip")
	marker("start")
	if not await walk(260) or not verify(await shoot("grass_grub"),"clear the field grub from the grassy approach"): return false
	if not await walk(928) or not await step_up(1010,668) or not await step_up(1118,587) or not await step_up(1244,507) or not await step_up(1380,425): return false
	if not await walk(1450) or not verify(await shoot("turning_scout"),"clear the charger and take the upper road"):return false
	if session.player.position.x<1350 and not await step_up(1420,425): return false
	return verify(await walk(1615) and await side("P14","d018",1) and await side("P13","d018",-1),"P14 side of the ridge returns to the upper apron")

func dock(haul: WorldMovingPlatform,destination: int) -> bool:
	for i in 720:
		await physics_frame
		if is_equal_approx(haul.dock_progress,float(destination)): return true
	return false

func ride_down() -> bool:
	if not await begin("P13","d018"):return false
	if not await walk(1600): return false
	if not verify(await shoot("turning_scout"),"clear the grass road before reversing toward the fissure"):return false
	if not await walk(730) or not await stand(750):return verify(false,"walk across four descending stone shoulders onto the high creel")
	var creel:WorldMovingPlatform=session.room.element_runtime.nodes.quarry_creel
	if not verify(creel.carries_player(),"select the down-road from the upper road junction"):return false
	marker("start")
	await interact()
	if not verify(await dock(creel,1) and creel.carries_player(),"ride past the limestone cut and come to rest at the lower landing"):return false
	if not await walk(850):return false
	if not verify(await cross("P15","d019") and await stand(60),"leave the lift at the fungal throat"): return false
	if not await walk(700):return false
	touch.jump(true)
	if not verify(await cross("P13","d019") and await stand(2042),"return to the fixed low eastern shoulder"):return false
	creel=session.room.element_runtime.nodes.quarry_creel
	if not await walk(930):return false
	await interact()
	if not verify(await dock(creel,1),"recall a distant creel from the fixed lower bank"):return false
	if not await step_up(748,2042) or not verify(creel.carries_player(),"board from the lower shoulder across the open throat"):return false
	await interact()
	return verify(await dock(creel,0) and creel.carries_player() and await walk(550) and await stand(750),"return to the real western approach on the same loaded carrier")

func freight() -> bool:
	if not await begin("P14","d018"):return false
	var terrain := session.room.get_node("TerrainComposer") as TerrainComposer
	var threshold := terrain.seams.filter(func(seam: Dictionary) -> bool:
		return seam.axis == "vertical" and seam.x == 1328 and seam.start == 518
	)
	if not verify(threshold.size() == 1 and not threshold[0].swap_materials and threshold[0].texture.ends_with("plains_gear_city_transitions.png"), "the authored bank uses a plains-to-gear transition tile at the existing threshold"): return false
	marker("start")
	if not await walk(940) or not await stand(633):return verify(false,"stone weighing apron")
	if not await step_up(1055,572) or not await step_up(1210,500):return false
	if not await walk(1420) or not verify(await side("G05","d221",1) and await side("P14","d221",-1),"qualified city receiver and return"):return false
	if not await walk(652) or not await step_up(559,582) or not await walk(403) or not await step_up(335,525):return false
	return verify(await walk(115) and await side("P13","d018",-1),"cargo route from city to familiar plains")

func closed_gate() -> bool:
	if not await begin("P14","d221",false):return false
	touch.move(1)
	var before:=host.passage_attempts
	for i in 180:
		await physics_frame
		if host.passage_attempts>before and not host.crossing:break
	touch.move(0)
	return verify(session.room.room_id=="P14" and host.last_error=="passage_requirements_unmet" and session.player.is_on_floor(),"without W the city gate refuses and returns to a safe bank")

func grotto() -> bool:
	if not await begin("P15","d019"):return false
	marker("start")
	if not await walk(1520) or not verify(await stand(590),"walk the daylight tongue and drop at its eastern turn"):return false
	if not await walk(931) or not verify(await stand(910),"turn under the tongue and read the lower bank before the hole"):return false
	if not await walk(848) or not verify(await cross("M01","d225"),"fall into the natural caverns receiver"):return false
	touch.jump(true)
	if not verify(await cross("P15","d225") and await stand(910),"jump from the cavern receiver and land on the same low bank"):return false
	if not await walk(1000) or not await step_up(1062,826) or not await walk(1115) or not await step_up(1181,744) or not await walk(1268) or not await step_up(1338,663) or not await walk(1384) or not await step_up(1484,590):return false
	if not await walk(1510) or not await step_up(1451,496) or not await step_up(1374,410) or not await walk(1294) or not await step_up(1204,320) or not await walk(1144) or not await step_up(1051,234) or not await walk(978) or not await step_up(888,150) or not await walk(814) or not await step_up(733,60):return false
	if not await walk(700):return false
	touch.jump(true)
	return verify(await cross("P13","d019") and await stand(2042),"climb back under the root shoulder to the P13 lower bank")

func _initialize() -> void: run.call_deferred()

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	var modes:Array=args if args.size()>0 else ["road","deep","freight","locked","grotto"]
	for mode in modes:
		var ok:=false
		match mode:
			"road": ok=await creek_road()
			"deep": ok=await ride_down()
			"freight": ok=await freight()
			"locked": ok=await closed_gate()
			"grotto": ok=await grotto()
		verify(ok,str(mode)+" complete")
		marker("end")
		await stop_host()
		slot=slot.get_basename()+"_next.json"
	print("PLAINS BACKRIDGE failures=",failures," checks=",checks)
	quit(1 if failures else 0)
