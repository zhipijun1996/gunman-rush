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
	if not await jump(1304,914) or not await jump_onto_pan(1386,balance.carriers[0]): return false
	if try_direct_jump and not verify(await resting_pan_miss(0),"jump as soon as the high A pan catches the player; a downward recoil falls short of the bridge"): return false
	for frame in 250:
		if balance.progress>=0.76: break
		await physics_frame
	if not verify(balance.progress>=0.76 and balance.carriers[1].position.y<resting_height-180,"standing on A raises the opposite physical pan"): return false
	return await jump_onto_pan(1204,balance.carriers[1],Vector2(.27,1),14)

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

func grainyard() -> bool:
	if not verify(await walk(902) and await jump(950,864),"stand on the old road lip above the grainyard"): return false
	# Try the former shortcut around the sill from a genuinely reachable edge.
	if not await walk(969): return false
	touch.move(1)
	touch.jump(true)
	await ticks(30)
	touch.fire(Vector2(-.174,.985))
	if not await walk(1120): return false
	touch.move(-1)
	await ticks(25)
	touch.move(0)
	touch.jump(false)
	if not verify(await stand(956) and is_zero_approx(balance.progress),"a late reversing recoil from the old lip falls back to the yard with A untouched"): return false
	if not verify(await walk(1098) and await jump_onto_pan(1200,balance.carriers[1]),"reach B before loading A"): return false
	if not verify(await resting_pan_miss(1),"a full jump and repeated fire from the unloaded B miss both exits and land back on B"): return false
	if not verify(await loaded_transfer(true),"retry from B via A and recoil back onto the lifted west pan"): return false
	if not verify(await jump(1036,552,Vector2(.48,1),12) and await walk(990) and await stand(552),"turn under the solid canopy and stand by the purse"): return false
	if not verify(await collect("coin20_P06",35),"open the freight chest and collect exactly 35 physical coins once"): return false
	if not verify(await walk(1088) and await stand(956),"step out of the cargo hatch and return to the yard"): return false
	for frame in 810:
		if is_zero_approx(balance.progress): break
		await physics_frame
	if not verify(is_zero_approx(balance.progress),"unattended balance returns to its low loading position (%.4f, blocked=%s)"%[balance.progress,balance.blocked]): return false
	if not verify(await jump_onto_pan(1200,balance.carriers[1]),"reboard B from the freight floor"): return false
	if not verify(await loaded_transfer() and await walk(1243) and await jump(1360,497,Vector2(-.3,1),16),"transfer to B and recoil through the upper bridge"): return false
	if not verify(await side("P07","d006",1) and await stand(287),"enter town across the upper east road"): return false
	return verify(await side("P06","d006",-1) and await stand(497),"walk back from P07 on the matching bridge")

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

func tower() -> bool:
	if not verify(await walk(844) and await stand(497),"follow the upper road to the mill tower"): return false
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
	if not verify(await wall_climb(847,-1,843,82),"kick up the exterior wall and gain the roof shoulder"): return false
	if not await walk(750): return false
	touch.jump(true)
	if not verify(await cross("P10","d014") and await stand(1727),"jump up through the roof opening into P10"): return false
	if not verify(await walk(510) and await cross("P06","d014") and await stand(82),"drop back through P10 onto the P06 crown"): return false
	if not verify(await walk(927) and await stand(497) and await wall_climb(773,1,775,145),"enter the pay chamber from below and climb onto its tray"): return false
	return verify(await collect("scatter22_P06",12),"actively claim and physically collect the separate twelve wages just once")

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
	var first:=Vector2(295,356) if reverse else Vector2(465,356)
	var second:=Vector2(465,356) if reverse else Vector2(295,356)
	if not await walk(150 if reverse else 674): return false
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
	if not reverse: return player.position.x<168 and await stand(472)
	if player.position.x<611: return false
	await ticks(2)
	return await jump(750,497) if player.position.x<666 else await walk(750) and await stand(497)

func roots() -> bool:
	# Leave the one-way wages tray through its interior opening.
	touch.finger(touch.MOVE,touch.controls.left_center,true)
	touch.drag(touch.MOVE,touch.controls.left_center+Vector2.DOWN*touch.controls.radius)
	touch.jump(true)
	await ticks(8)
	touch.jump(false)
	touch.move(0)
	if not verify(await stand(497),"drop off the wages tray to the observation road"): return false
	if not verify(await walk(678) and not traversal.hook_enabled,"reach the root gap without H"): return false
	var before:=host.active.controller.actor_resources.health.current
	touch.move(-1)
	touch.jump(true)
	await ticks(11)
	cast(Vector2(465,356))
	touch.fire(Vector2(1,.4))
	await walk(330)
	touch.jump(false)
	if not verify(await stand(840) and host.active.controller.actor_resources.health.current==before,"attempting the span without H lands safely on the dry ditch floor"): return false
	if not verify(await walk(468) and await jump(540,760) and await jump(592,680) and await jump(640,598) and await jump(680,517),"climb the four solid return steps after missing the root"): return false
	if not verify(gain_on_return("H") and traversal.hook_enabled and await hook_span(false),"use two real root hangs to cross to the forest bank"): return false
	if not verify(await side("F16","d224",-1) and await stand(352),"walk into the matching F16 forest opening"): return false
	if not verify(await side("P06","d224",1) and await stand(472),"return from F16 onto the west grass bank"): return false
	return verify(await hook_span(true),"hook back across both roots and recover the mill-side road")

func run() -> void:
	await start_host()
	if verify(await preload("plains_start_input.gd").take_ground_gun(host),"obtain the initial gun at the P01 opening"):
		# The prior room's real d005 approach is the integration starting fixture.
		host.enter_room("P05","d005")
		await ticks(12)
		touch.jump(true)
		if verify(await cross("P06","d005") and await stand(958),"jump from P05 into the ordinary mill room"):
			if verify(await grainyard(),"complete the mill and town circuit") and verify(await tower(),"complete the tower route"):
				verify(await roots(),"complete the forest circuit")
	await stop_host()
	for suffix in ["",".bak",".backup",".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+suffix))
	print("PLAINS P06 failures=",failures," checks=",checks)
	quit(1 if failures else 0)
