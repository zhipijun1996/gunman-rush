extends "res://tests/plains_route_driver.gd"
## Enter the mill on foot. Only the later G08/T18 progression is a save fixture.
var balance: WorldCounterweight:
	get: return host.active.room.element_runtime.nodes["grain_balance/drive"]
var player: PlayerMotor:
	get: return host.active.player
var traversal: TraversalAbility:
	get: return host.active.controller.traversal

func _initialize() -> void:
	run.call_deferred()

func verify(ok: bool, description: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL P06 ",description," in ",host.active.room.room_id," at ",player.position," / ",host.last_error)
	return ok

func gain_on_return(flag: String) -> bool:
	var state := host.active.state
	var save := state.candidate()
	save.flags.append(flag)
	return state.commit(save,state.revision)

func jump_onto_pan(x: float, pan: WorldMovingPlatform, shot:=Vector2.ZERO, delay:=12) -> bool:
	touch.move(signf(x-player.position.x))
	touch.jump(true)
	await ticks(delay)
	if not shot.is_zero_approx(): touch.fire(shot)
	var reached := await walk(x)
	touch.jump(false)
	for frame in 100:
		if pan.carries_player(): return reached
		await physics_frame
	return false

func loaded_transfer(try_direct_jump := false) -> bool:
	var resting_height:=balance.carriers[1].position.y
	if not await jump(1644,1251) or not await jump_onto_pan(1726,balance.carriers[0]): return false
	if try_direct_jump and not verify(await resting_pan_miss(0),"jump as soon as the high A pan catches the player; a downward recoil falls short of the bridge"): return false
	for frame in 250:
		if balance.progress>=0.76: break
		await physics_frame
	if not verify(balance.progress>=0.76 and balance.carriers[1].position.y<resting_height-180,"standing on A raises the opposite physical pan"): return false
	return await jump_onto_pan(1544,balance.carriers[1],Vector2(.27,1),14)

func resting_pan_miss(pan_index: int) -> bool:
	var pan:=balance.carriers[pan_index]
	# Ground contact must restore the initial air shot before we launch from A.
	for frame in 3:
		if player.is_on_floor() and pan.carries_player(): break
		await physics_frame
	var launch_load:=balance.progress
	if not player.is_on_floor() or not pan.carries_player() or launch_load>0.02: return false
	var collider:=player.get_node("CollisionShape2D") as CollisionShape2D
	var foot_offset: float=(collider.transform * collider.shape.get_rect()).end.y
	var bridge:=FixedWorldProvider.rect(host.active_doc.entities.mill_road_bridge.properties.rect)
	var apex:=player.position+Vector2.DOWN*foot_offset
	touch.jump(true)
	for frame in 95:
		if frame==22 or frame==39: touch.fire(Vector2.DOWN)
		await physics_frame
		var foot:=player.position+Vector2.DOWN*foot_offset
		if foot.y<apex.y: apex=foot
		if frame>22 and player.is_on_floor() and pan.carries_player(): break
	touch.jump(false)
	var clearance:=apex.y-bridge.position.y
	print("P06 pan ",pan_index," launch load=%.4f, apex foot=%.2f, bridge=%.2f, short=%.2f"%[launch_load,apex.y,bridge.position.y,clearance])
	var expected_gap:=67.0 if pan_index==0 else 126.0
	return (apex.x>=bridge.position.x and apex.x<=bridge.end.x and absf(clearance-expected_gap)<5.0
		and player.is_on_floor() and pan.carries_player())

func collect(cache: String, amount: int) -> bool:
	var chest:=host.active.room.physical_action(cache) as WorldCoinChest
	var ledger_before:=int(host.active.services.ledger().gold)
	var income:="income:"+cache
	if chest==null or chest.opened(): return false
	await use_chest()
	if not chest.opened() or not host.active.state.value.receipts.has(income): return false
	var loose_value:=0
	for unit: Dictionary in host.active.room.loot.pickups:
		if unit.source=="chest:P06/"+cache and not unit.claimed: loose_value+=int(unit.amount)
	if loose_value==0 or loose_value+int(host.active.services.ledger().gold)-ledger_before!=amount: return false
	await ticks(60)
	for sweep in 15:
		var units:=host.active.room.loot.pickups
		var remaining: Dictionary={}
		for unit: Dictionary in units:
			if unit.source=="chest:P06/"+cache and not unit.claimed:
				remaining=unit
				break
		if remaining.is_empty(): break
		if not await walk(remaining.position.x): return false
		await ticks(14)
	await use_chest()
	return host.active.services.ledger().gold==ledger_before+amount

func feed_hoist() -> bool:
	var lift: WorldMovingPlatform=host.active.room.element_runtime.nodes.feed_pan
	var clutch: WorldPressurePlate=host.active.room.element_runtime.nodes.mill_clutch
	if not verify(await walk(1020) and await jump(1131,1554),"jump past the feed clutch onto the parked loading cradle"): return false
	await ticks(50)
	if not verify(lift.carries_player() and not clutch.active and not lift.motion_running and lift.position.is_equal_approx(lift.origin),"boarding alone leaves the transfer cradle parked below the grainyard"): return false
	# Try the delivery shelf directly from the highest resting surface.
	var start := lift.position
	var high_foot := player.position.y+18
	touch.move(1)
	touch.jump(true)
	for frame in 115:
		if frame == 22: touch.fire(Vector2.DOWN)
		await physics_frame
		high_foot = minf(high_foot,player.position.y+18)
		if player.position.x >= 1260: touch.move(0)
		if frame>30 and player.is_on_floor(): break
	touch.move(0)
	touch.jump(false)
	if not verify(high_foot>1219 and not lift.motion_running and lift.position.is_equal_approx(start) and await stand(1638),
			"full jump and late recoil from the parked cradle miss the delivery shelf and return to the loading floor"): return false
	if not verify(await walk(1132) and await jump(1056,1581), "recover directly to the clutch from the failed approach"): return false
	if not verify(await walk(1056) and await stand(1581),"step down onto the feed clutch"): return false
	await ticks(4)
	if not verify(clutch.occupied and lift.motion_running,"the weight of a player on the clutch releases the hoist"): return false
	if not verify(await jump_onto_pan(1137,lift),"jump back on the loading cradle during the clutch hold"): return false
	for i in 320:
		await physics_frame
		if lift.position.y<1310:break
	if not verify(lift.carries_player() and lift.position.y<1310 and not clutch.occupied,"the cradle carries its rider to the upper sill after leaving the clutch"): return false
	return await jump(1309,1201)

func grainyard() -> bool:
	if not verify(await feed_hoist(),"stand on the old road lip above the grainyard"): return false
	# Try the former shortcut around the sill from a genuinely reachable edge.
	if not await walk(1309): return false
	touch.move(1)
	touch.jump(true)
	await ticks(30)
	touch.fire(Vector2(-.174,.985))
	if not await walk(1460): return false
	touch.move(-1)
	await ticks(25)
	touch.move(0)
	touch.jump(false)
	if not verify(await stand(1293) and is_zero_approx(balance.progress),"a late reversing recoil from the old lip falls back to the yard with A untouched"): return false
	if not verify(await walk(1438) and await jump_onto_pan(1540,balance.carriers[1]),"reach B before loading A"): return false
	if not verify(await resting_pan_miss(1),"a full jump and repeated fire from the unloaded B miss both exits and land back on B"): return false
	if not verify(await loaded_transfer(true),"retry from B via A and recoil back onto the lifted west pan"): return false
	if not verify(await jump(1376,889,Vector2(.48,1),12) and await walk(1330) and await stand(889),"turn under the solid canopy and stand by the purse"): return false
	if not verify(await collect("coin20_P06",35),"open the freight chest and collect exactly 35 physical coins once"): return false
	if not verify(await walk(1428) and await stand(1293),"step out of the cargo hatch and return to the yard"): return false
	for frame in 810:
		if is_zero_approx(balance.progress): break
		await physics_frame
	if not verify(is_zero_approx(balance.progress),"unattended balance returns to its low loading position (%.4f, blocked=%s)"%[balance.progress,balance.blocked]): return false
	if not verify(await jump_onto_pan(1540,balance.carriers[1]),"reboard B from the freight floor"): return false
	if not verify(await loaded_transfer() and await walk(1583) and await jump(1700,834,Vector2(-.3,1),16),"transfer to B and recoil through the upper bridge"): return false
	if not verify(await walk(2060) and await jump(2250,860) and await jump(2370,834) and await walk(2625) and await stand(834),"cross the mill drain and follow the level fence line into the town commons"): return false
	if not verify(await side("P07","d006",1) and await stand(484),"enter town across the upper east road"): return false
	return verify(await side("P06","d006",-1) and await stand(834),"walk back from P07 on the matching bridge")

func wall_climb(start_x: float, facing: int, finish_x: float, center_y: float) -> bool:
	if not await walk(start_x) or not await stand(497): return false
	touch.jump(true)
	await ticks(6)
	touch.move(facing)
	var kicks:=0
	for frame in 320:
		await physics_frame
		if player.position.y<center_y-4: break
		if traversal.state==&"wall_attach" and traversal.wall_ready:
			touch.jump(true)
			await physics_frame
			if traversal.state==&"wall_kick": kicks+=1
	touch.move(0)
	touch.jump(false)
	return kicks>0 and await walk(finish_x) and await stand(center_y)

func ferry_crossing() -> bool:
	var ferry: WorldMovingPlatform=host.active.room.element_runtime.nodes.mill_ferry
	if not await walk(1645): return false
	for attempt in 2:
		for frame in 440:
			if ferry.carries_player() and ferry.position.y>785: break
			if not ferry.carries_player() and player.is_on_floor() and ferry.position.y>790:
				touch.jump(true)
				await ticks(8)
				touch.jump(false)
			await physics_frame
		if not verify(ferry.carries_player(),"board the mill arm from the road"): return false
		for frame in 210:
			if ferry.position.y<(735 if attempt==0 else 566): break
			await physics_frame
		print("P06 mill arm departure ",player.position," deck=",ferry.position)
		if attempt==0:
			if not verify(await jump(1510,834),"leaving too early drops to the bridge under the arm"): return false
			if not await walk(1645): return false
		else:
			if not verify(ferry.carries_player() and ferry.position.y>550 and await jump(1407,497),"step off the rising arm with one jump and land on the roof road"): return false
	return true

func tower() -> bool:
	if not verify(await walk(2200) and await jump(2070,834),"return along the field lane and across the mill drain"): return false
	if not await ferry_crossing(): return false
	if not verify(await walk(1344) and await stand(497),"follow the upper road to the mill tower"): return false
	touch.jump(true)
	await ticks(22)
	touch.fire(Vector2.DOWN)
	var highest:=player.position.y
	for frame in 70:
		await physics_frame
		highest=minf(highest,player.position.y)
	touch.jump(false)
	if not verify(highest>145 and await stand(497) and not traversal.wall_enabled,"even a late recoil returns a first visitor to the tower foot"): return false
	if not verify(gain_on_return("W") and traversal.wall_enabled,"a returning G08 wall-climb save enables real wall kicks"): return false
	if not verify(await wall_climb(1347,-1,1343,82),"kick up the exterior wall and gain the roof shoulder"): return false
	if not await walk(1250): return false
	touch.jump(true)
	if not verify(await cross("P10","d014") and await stand(2927),"jump up through the roof opening into P10"): return false
	if not verify(await walk(840) and await cross("P06","d014") and await stand(82),"drop back through P10 onto the P06 crown"): return false
	if not await roof_without_hook():return false
	if not verify(await walk(1427) and await stand(497) and await wall_climb(1273,1,1275,145),"enter the pay chamber from below and climb onto its tray"): return false
	return verify(await collect("scatter22_P06",12),"actively claim and physically collect the separate twelve wages just once")

func roof_without_hook() -> bool:
	# Start at the highest accessible western edge, already carrying W.
	if not await walk(1192) or not await stand(82): return false
	touch.move(-1)
	for i in 60:
		if player.position.x<1174:break
		await physics_frame
	print("P06 roof takeoff ",player.position," room=",host.active.room.room_id)
	touch.fire(Vector2(1,.44))
	for frame in 220:
		await physics_frame
		if player.is_on_floor():break
	touch.move(0)
	touch.jump(false)
	print("P06 western crown recoil first landing ",player.position)
	if not verify(host.active.room.room_id=="P06" and not traversal.hook_enabled and player.position.x>410 and player.is_on_floor(), "W and initial-gun recoil from the roof fail to reach the F16 bank"):return false
	# Follow the supported landings back to the mill floor.
	var route := [[726,1086],[789,1012],[844,938],[893,858],[949,794],
			[1045,707],[1121,624],[1181,517],[1220,507],[1255,497]]
	for target: Array in route:
		if target[0] > player.position.x+4:
			if not verify(await jump(target[0],target[1]),"recover east from the blind flight on a real landing"):return false
	return true

func cast(anchor: Vector2) -> void:
	var aim := (anchor-player.position-Vector2.UP*6).normalized()
	var center: Vector2=touch.controls.hook_center
	touch.finger(7,center,true)
	touch.drag(7,center+aim*touch.controls.hook_radius)
	touch.lift(7)

func hanging_at(anchor: Vector2) -> bool:
	for frame in 80:
		await physics_frame
		if traversal.state==&"hook_hang" and player.position.distance_to(anchor)<48: return true
	return false

func hook_span(reverse: bool) -> bool:
	var side_dir:=1 if reverse else -1
	var first:=Vector2(545,634) if reverse else Vector2(715,634)
	var second:=Vector2(715,634) if reverse else Vector2(545,634)
	if not await walk(400 if reverse else 924): return false
	touch.move(side_dir)
	touch.jump(true)
	await ticks(9)
	cast(first)
	if not await hanging_at(first): return false
	touch.jump(false)
	touch.move(0)
	await ticks(5)
	cast(second)
	if not await hanging_at(second): return false
	await ticks(25)
	touch.move(side_dir)
	touch.jump(true)
	await ticks(10)
	touch.fire(Vector2(-side_dir, -.5 if reverse else .22))
	for frame in 140:
		await physics_frame
		if player.is_on_floor(): break
	touch.move(0)
	touch.jump(false)
	if not reverse: return player.position.x<418 and await stand(750)
	if player.position.x<861: return false
	await ticks(2)
	return await jump(952,794) if player.position.x<916 else await walk(952) and await stand(794)

func roots() -> bool:
	# Leave the one-way wages tray through its interior opening.
	touch.finger(touch.MOVE,touch.controls.left_center,true)
	touch.drag(touch.MOVE,touch.controls.left_center+Vector2.DOWN*touch.controls.radius)
	touch.jump(true)
	await ticks(8)
	touch.jump(false)
	touch.move(0)
	if not verify(await stand(497),"drop off the wages tray to the observation road"): return false
	if not verify(await walk(935) and await stand(794) and not traversal.hook_enabled,"reach the root gap without H"): return false
	var before:=host.active.controller.actor_resources.health.current
	touch.move(-1)
	touch.jump(true)
	await ticks(11)
	cast(Vector2(715,634))
	touch.fire(Vector2(1,.4))
	await walk(580)
	touch.jump(false)
	if not verify(await stand(1086) and host.active.controller.actor_resources.health.current==before,"attempting the span without H lands safely on the dry ditch floor"): return false
	if not verify(await walk(718) and await jump(790,1012) and await jump(843,938) and await jump(892,858) and await jump(938,794),"climb the three supported decks and reach the dry shoulder after missing the root"): return false
	if not verify(gain_on_return("H") and traversal.hook_enabled and await hook_span(false),"use two real root hangs to cross to the forest bank"): return false
	if not verify(await side("F16","d224",-1) and await stand(550),"walk into the matching F16 forest opening"): return false
	if not verify(await side("P06","d224",1) and await stand(750),"return from F16 onto the west grass bank"): return false
	return verify(await hook_span(true),"hook back across both roots and recover the mill-side road")

func windward_arrival() -> bool:
	# Entry fixture from a different route, still using the unmodified starter save.
	host.enter_room("P10","d014")
	await ticks(12)
	if not verify(await stand(2927) and await walk(840) and await cross("P06","d014") and await stand(82),
			"a visitor from P10 can drop onto the mill crown before acquiring W"): return false
	if not verify(await walk(1272),"stand above the pay tray on the mill crown"): return false
	await use_chest()
	var chest := host.active.room.physical_action("scatter22_P06") as WorldCoinChest
	if not verify(chest!=null and not chest.opened() and not traversal.wall_enabled and not host.active.state.value.receipts.has("income:scatter22_P06"),
			"pressing interact on the landing directly above the wages leaves the locked-in challenge unpaid"): return false
	return verify(await walk(1427) and await stand(497),"the first-time visitor can step off onto the observation road")

func run() -> void:
	await start_host()
	if verify(await preload("plains_start_input.gd").take_ground_gun(host),"obtain the initial gun at the P01 opening") and await windward_arrival():
		# The prior room's real d005 approach is the integration starting fixture.
		host.enter_room("P05","d005")
		await ticks(12)
		touch.jump(true)
		if verify(await cross("P06","d005") and await stand(1638),"jump from P05 into the ordinary mill room"):
			if verify(await grainyard(),"complete the mill and town circuit") and verify(await tower(),"complete the tower route"):
				verify(await roots(),"complete the forest circuit")
	await stop_host()
	for suffix in ["",".bak",".backup",".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+suffix))
	print("PLAINS P06 failures=",failures," checks=",checks)
	quit(1 if failures else 0)
