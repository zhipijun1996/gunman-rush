extends "res://tests/plains_p18.gd"
func run()->void:
	configure_capture()
	var args := OS.get_cmdline_user_args()
	var from_checkpoint := args.has("--checkpoint")
	if from_checkpoint:
		var index := args.find("--checkpoint") + 1
		if index >= args.size() or DirAccess.copy_absolute(args[index], ProjectSettings.globalize_path(slot)) != OK:
			quit(1)
			return
		await start_host()
	else:
		var store := PlayableWorldSave.new()
		store.configure_world(slot, false)
		host = FieldArrival.new()
		host.storage = store
		host.room_changed.connect(rebind)
		root.add_child(host)
	if not host.active:
		printerr("OPEN ",host.last_error)
		quit(1)
		return
	await ticks(12)
	var ok := true
	if from_checkpoint:
		ok = milestone(host.active.room.room_id == "P09" and host.active.state.value.entry == "d011" and host.active.state.has("intro_active_skill"), "resume the genuine d011 checkpoint")
	else:
		ok = await tune_and_climb()
		if ok: ok = milestone(await use_vertical_door("P09","d011"), "enter the forecourt from the workshop roof")
	if ok: save_review_arrival("P09")
	if ok and not args.has("--clip") and capture_dir.is_empty():
		ok = await roof_approaches()
	if ok: ok = await explore(not from_checkpoint)
	print("P09 COURTYARD checks=",checks," failures=",failures)
	await stop_host()
	remove_route_save()
	quit(0 if ok and failures==0 else 1)

## Start on either end of the real workshop landing. A collision-free
## fallback coordinate alone does not prove the controlled arrival arc.
func roof_approaches() -> bool:
	for takeoff_x: float in [505.0, 407.0]:
		if not milestone(await use_vertical_door("P18","d011"),"drop back through the open workshop shaft"): return false
		if not milestone(await walk(takeoff_x) and await stand(62),"stand on roof before off-center jump"): return false
		var landed := await use_vertical_door("P09","d011")
		if not milestone(landed and host.active.state.has("intro_active_skill"),"land on the forecourt curb from roof x=" + str(takeoff_x)): return false
	return true

func milestone(ok:bool,label:String)->bool:
	checks+=1
	print(label," ",ok," at ",host.active.player.position," room=",host.active.room.room_id," error=",host.last_error," frame=",Engine.get_process_frames())
	if not ok:failures+=1
	return ok

func board(id: String, target: float, start_y: float, cutoff: float) -> bool:
	var carrier := host.active.room.element_runtime.nodes[id] as WorldMovingPlatform
	for tick in 380:
		await physics_frame
		if carrier.position.y >= cutoff: break
	touch.jump(true)
	var moved := await walk(target)
	touch.jump(false)
	for tick in 32:
		if carrier.carries_player(): return moved
		await physics_frame
	print("carrier ", id, " player=", host.active.player.position, " start=", start_y, " dock=", carrier.position)
	return false

func ride(id: String, upper_y: float) -> bool:
	var carrier := host.active.room.element_runtime.nodes[id] as WorldMovingPlatform
	for tick in 200:
		if not carrier.carries_player(): return false
		if carrier.position.y <= upper_y: return true
		await physics_frame
	return false

func drive_back_threat(id: String, hold_x: float, floor_y: float) -> bool:
	var session := host.active
	var threat: EnemyActor = session.room.enemies[id]
	for i in 6:
		if threat.health.terminal: break
		if not await walk(hold_x) or not await stand(floor_y): return false
		touch.fire(threat.motor.global_position-session.player.global_position)
		await ticks(26)
	print("P09 threat ",id," hp=",threat.health.current," player=",session.player.position)
	return await walk(hold_x) and await stand(floor_y)

func intercept_lower_dive() -> bool:
	var session := host.active
	var threat: EnemyActor = session.room.enemies.lower_diver
	var health := session.controller.actor_resources.health.current
	if not await walk(359) or not await stand(1066): return false
	for frame in 240:
		if threat.attack_behavior.state == &"telegraph":
			print("P09 dive warning after ",frame," ticks, from ",threat.motor.position," to ",threat.attack_behavior.attack_goal)
			if not await pulse(threat.motor.position - session.player.position): return false
			return threat.health.terminal and session.controller.actor_resources.health.current == health and await stand(1066)
		await physics_frame
	return false

func cover_upper_deck() -> bool:
	var session := host.active
	var carrier := session.room.element_runtime.nodes.air_lift as WorldMovingPlatform
	var threat: EnemyActor = session.room.enemies.upper_diver
	for i in 4:
		# At the apex, leave the deck before a downward recoil can break contact.
		if i >= 2 and carrier.position.y <= 537: break
		if threat.health.terminal: break
		touch.fire(threat.motor.global_position-session.player.global_position)
		for frame in 26:
			var offset := carrier.position.x - session.player.position.x
			touch.move(clampf(offset / 24.0,-1,1))
			await physics_frame
		touch.move(0)
		if not carrier.carries_player(): break
	print("P09 upper guard hp=",threat.health.current," player=",session.player.position," carrier=",carrier.position)
	return carrier.carries_player()

func explore(expect_uninspected: bool) -> bool:
	if not milestone(await stand(1436), "lower tuning door reception"): return false
	record("climb")
	if not milestone(await jump(551,1344), "jump onto the fixed launch bank"): return false
	if not milestone(await walk(433) and await stand(1436) and await jump(551,1344), "a missed launch falls to a fixed catch and the player can retry"): return false
	if not milestone(await board("lower_air",625,1344,1285) and await ride("lower_air",1190), "board the first moving platform and ride to the upper end"): return false
	if not milestone(await jump(395,1066), "land on the lower transfer deck beneath the air threat"): return false
	if OS.get_cmdline_user_args().has("--pulse"):
		if not milestone(await intercept_lower_dive(), "intercept a committed dive with a pulse and land the recoil without damage"): return false
	elif not milestone(await drive_back_threat("lower_diver",354,1066), "hold the transfer deck under the first dive"): return false
	if not milestone(await walk(395) and await board("middle_air",466,1066,1034) and await ride("middle_air",937), "board the second moving platform and carry toward the junction"): return false
	if not milestone(await jump(695,836) and await walk(760) and await jump(821,750), "land on the open loading yard"): return false
	record("factory")
	if not milestone(await walk(910) and await jump(1012,660) and await jump(1180,750), "use real cargo top and land in the yard"): return false
	if not milestone(await walk(1290) and await jump(1444,630,Vector2(-.92,.39),12) and await jump(1682,750) and await walk(1760) and await stand(750), "use the upper edge to bypass the rushing enemy and reach the entrance"): return false
	if expect_uninspected and not milestone(not host.active.state.has("heart_inspected"), "counterexample enters P09 without an inspection record"): return false
	if not milestone(await side("G01", "d220", 1) and await stand(650), "enter the roofed receiving hall through the open loading gate"): return false
	if not milestone(await walk(510) and await stand(650), "reach the first indoor receiving bay"): return false
	if not milestone(await side("P09", "d220", -1) and await stand(750), "return through the same factory gate"): return false
	record("")
	if not milestone(await walk(1585) and await drive_back_threat("runner",1585,750), "face the yard enemy from the factory side"): return false
	if not milestone(await walk(1170) and await stand(750), "return underneath the elevated firing ledge"): return false
	if not milestone(await walk(1139) and await jump(1012,660) and await jump(821,750), "return across the cargo top to the fixed junction"): return false
	record("west")
	if not milestone(await jump(697,679) and await walk(646), "reach the third carrier from the factory junction"): return false
	if not milestone(await board("air_lift",505,679,595) and await ride("air_lift",588), "ride the third slanted carrier toward town"): return false
	if not milestone(await cover_upper_deck(), "address the upper dive from the moving platform"): return false
	if not milestone(await jump(371,445), "dismount onto the upper fixed deck"): return false
	if not milestone(await walk(318) and await jump(188,350), "leave the upper deck for town grade"): return false
	if not milestone(await walk(94) and await stand(350), "reach the town latch from the forecourt"): return false
	if not host.active.state.has("town_east_wicket_open"):
		touch.interact()
		await ticks(12)
	if not milestone(host.active.state.has("town_east_wicket_open"), "open the town shortcut from the correct side"): return false
	return milestone(await side("P08", "d008", -1) and await stand(850) and await side("P09", "d008", 1) and await stand(350), "return through the town shortcut in both directions")
