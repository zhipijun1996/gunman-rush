extends "res://tests/plains_route_driver.gd"
## Production touch routes. Fixtures supply approach rooms, W/H grants and the lethal damage request.
const GIFT := "income:P06/reunion"
const HOME := "P06/reunion"
var before_rescue: Dictionary
var gifts: Array[int] = []
var assembly:
	get: return host.active.get_node("Plains06")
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

func cast(anchor: Vector2) -> void:
	var aim := (anchor-player.position-Vector2.UP*6).normalized()
	var center: Vector2=touch.controls.hook_center
	touch.finger(7,center,true)
	touch.drag(7,center+aim*touch.controls.hook_radius)
	touch.lift(7)


# Each packet runs at 60 Hz. Boost names the intended travel vector.
# Pause on the lower ledge. Shoot down on the next jump to clear
# the horn, then gather for the last jump from the vacated bank.
const ROAD := [
		["right",6],["jump",1,4],["boost",1,0,1,24],["jump",1,4],["boost",1,0,1,22],
		["jump",1,14],["boost",1,-0.34,1,20],["land",1],["walk",1670],["jump",1,8],
		["boost",1,0,1,23],["wait",20],["jump",1,12],["boost",0,-1,1,12],
		["land",1],["wait",18],["jump",1,11],
		["boost",1,-0.46,1,20],["land",1],["right",3]
]
const BELLS := [
		["walk",2378],["jump",1,14],
		["boost",1,-0.9,1,20],["land",1],["wait",3],["jump",-1,23],["land",-1],
		["jump",0,10],["boost",0,-1,-1,17],["land",-1],["walk",2295],["right",2],
		["wait",25],["boost",-1,0,-1,24],["walk",2135],["jump",-1,18],["land",-1],
		["walk",1816],["wait",32],["jump",-1,9],["boost",-1,0.9,-1,16],["land",-1],
		["walk",1080],["wait",19],["walk",992],["land",0],["wait",14],
		["jump",-1,12],["boost",-0.38,-1,-1,15],["land",-1],["wait",8],["jump",-1,10],
		["boost",0,-1,-1,15],["land",-1],["jump",1,21],["land",1],["wait",4],
		["jump",-1,14],["boost",-0.5,-1,-1,18],["land",-1],["walk",470],["left",2],
		["wait",25],["boost",1,0,0,14],["wait",24],["walk",625],["land",0],
		["wait",12],["walk",778],["land",0],["wait",15],["walk",927],
		["land",0]
]
const WEST := [
		["walk",830],["jump",-1,11],["boost",-1,-0.3,-1,20],["land",-1],["right",7],
		["jump",-1,10],["boost",0,-1,-1,14],["land",-1],["walk",432],["jump",-1,11],
		["boost",-1,-0.6,-1,21],["land",-1],["walk",225],["jump",-1,20],["land",-1],
		["wait",6],["jump",1,13],["boost",0.35,-1,0,18],["land",0]
]

func play(steps: Array) -> bool:
	for step: Array in steps:
		var axis := 0.0
		var limit := int(step[-1])
		match step[0]:
			"land":
				axis = step[1]
				limit = 120
			"walk":
				axis = signf(step[1]-player.position.x)
				limit = 360
			"jump": axis = step[1]
			"boost": axis = step[3]
			"right": axis = 1
			"left": axis = -1
		touch.move(axis)
		if step[0]=="jump": touch.jump(true)
		if step[0]=="boost": touch.fire(-Vector2(step[1],step[2]).normalized())
		for i in limit:
			await physics_frame
			if host.crossing or host.active.room.room_id!="P06": return false
			if step[0]=="land" and player.is_on_floor(): break
			if step[0]=="walk" and (step[1]-player.position.x)*axis<=0: break
			if i==limit-1 and step[0] in ["land","walk"]: return verify(false,"timed out "+str(step))
		if step[0]=="jump": touch.jump(false)
	touch.move(0)
	return true

func drop() -> void:
	touch.finger(touch.MOVE,touch.controls.left_center,true)
	touch.drag(touch.MOVE,touch.controls.left_center+Vector2.DOWN*touch.controls.radius)
	touch.jump(true)
	await ticks(4)
	touch.jump(false)
	touch.move(0)

func enter_from_south() -> bool:
	host.enter_room("P05","d005")
	await ticks(12)
	touch.jump(true)
	return verify(await cross("P06","d005") and await stand(1638),"jump from P05 onto the ferry landing")

func road() -> bool:
	if not await enter_from_south(): return false
	if not verify(await walk(1320) and await collect("coin20_P06",35),"collect 35 loose coins once on the road"): return false
	if not verify(await walk(845) and await stand(1638),"stand above the shared grate"): return false
	await drop()
	if not verify(await cross("P05","d005") and await stand(106),"drop back through d005"): return false
	touch.jump(true)
	if not verify(await cross("P06","d005") and await stand(1638),"re-enter from below"): return false
	var hp := host.active.controller.actor_resources.health.current
	var beetle: EnemyActor = host.active.room.creatures.beetle
	var shell_hp := beetle.health.current
	if not verify(await play(ROAD) and await stand(1232) and host.active.controller.actor_resources.health.current == hp
			and beetle.health.current == shell_hp, "take the low road without hurting either traveler"): return false
	if not verify(assembly.mechanism.bell_count==0 and assembly.ferry.phase=="bound","neither bell needed"): return false
	if not verify(await play([["walk",2335],["jump",1,14],["boost",1,-0.9,1,20],["land",1],
			["right",1],["jump",1,14],["boost",1,-0.89,1,17],["land",1]]) and await stand(834),"climb to the east door"): return false
	if not verify(await side("P07","d006",1) and await stand(484),"enter the arena vestibule"): return false
	return verify(await side("P06","d006",-1) and await stand(834),"walk back on the same seam")

func tower() -> bool:
	if not verify(await play([["walk",2740],["jump",-1,15],["boost",-1,-1,-1,36],["walk",1420]]) and await stand(1152),"cross the intact bridge to the tower foot"): return false
	var launch := [["jump",-1,13],["boost",0,-1,1,12]]
	if not verify(not traversal.wall_enabled and await play(launch) and await stand(1152),"recoil alone falls back onto the tower step"): return false
	if not verify(gain_on_return("W") and traversal.wall_enabled,"return with W"): return false
	if not verify(await walk(1420) and await play(launch),"launch into the wall"): return false
	touch.move(1)
	var kicks := 0
	for frame in 240:
		await physics_frame
		if player.position.y<95: break
		if traversal.state==&"wall_attach" and traversal.wall_ready:
			touch.jump(true)
			kicks+=1
		else: touch.jump(false)
	touch.move(0)
	touch.jump(false)
	if not verify(kicks>1 and await stand(82),"wall kicks reach the upper shoulder under the P10 sill"): return false
	if not verify(await walk(1358) and await collect("scatter22_P06",12),"collect the 12 W coins exactly once"): return false
	if not verify(await walk(1210),"walk under the P10 shaft"): return false
	touch.jump(true)
	if not verify(await cross("P10","d014") and await stand(2927),"jump up through d014"): return false
	return verify(await walk(843) and await cross("P06","d014") and await stand(82),"return to the tower by d014")

func rescue() -> bool:
	if not await enter_from_south(): return false
	if not verify(await play(ROAD) and await play(BELLS),"cross to the right bell and return via the left bell"): return false
	var m = assembly.mechanism
	if not verify(m.bell_count==2 and m.bridge_state==m.OPEN and not assembly.ferry.saved,"ringing opens the bridge without delivering the bird"): return false
	await ticks(78)
	if not verify(m.shortcut_open and assembly.ferry.phase=="ready","both gusts unlock the basket"): return false
	before_rescue = host.active.state.candidate()
	if not await reach_nest(): return false
	if not verify(assembly.ferry.phase=="joining" and unpaid(),"landing starts the flight without granting the gift"): return false
	if not await wait_for_fan(): return false
	await ticks(110)
	if not verify(await sweep_gift(),"walk through the mother's remaining coins to collect all five"): return false
	if not verify(await walk(934) and await stand(1390),"the empty basket has returned"): return false
	await drop()
	if not verify(await stand(1638) and await walk(845),"drop through the basket and walk to the grate"): return false
	await drop()
	if not verify(await cross("P05","d005") and await stand(106),"leave with the reunion saved"): return false
	await stop_host()
	await start_host()
	if not verify(host.active.room.room_id=="P05","resume the disk slot from the other side"): return false
	touch.jump(true)
	if not verify(await cross("P06","d005") and await stand(1638),"return to the well after Continue"): return false
	return verify(assembly.ferry.saved and assembly.ferry.phase=="ready" and assembly.mechanism.shortcut_open
		and paid() and host.active.room.physical_action("coin20_P06").opened()
		and host.active.room.physical_action("scatter22_P06").opened(),"persist both bells, birds and receipts")

func unpaid() -> bool:
	var value := host.active.state.value
	return not value.story_hosts.has(HOME) and not value.receipts.has(GIFT) and value.services.gold==47 and gifts.is_empty()

func loose_gift() -> Dictionary:
	var result := {}
	for unit: Dictionary in host.active.services.ledger().drops.values():
		if unit.source == HOME: result[unit.id] = unit
	return result

func issued() -> bool:
	var value := host.active.state.value
	var coins := loose_gift()
	if coins.size() != 5 or value.services.gold != 47: return false
	var lanes := {}
	for coin: Dictionary in coins.values():
		if coin.room != "P06" or coin.amount != 1 or coin.kind != "coin": return false
		lanes[coin.velocity[0]] = true
	return lanes.size() == 5 and value.story_hosts.get(HOME) == "done" and value.receipts.has(GIFT)

func wait_for_fan() -> bool:
	for frame in 120:
		if not gifts.is_empty(): break
		await physics_frame
	return verify(assembly.ferry.saved and gifts==[5] and issued(),"one reunion issues five single coins without crediting the wallet")

func sweep_gift() -> bool:
	if not await walk(1235) or not await walk(1060): return false
	await ticks(14)
	return paid() and loose_gift().is_empty()

func paid() -> bool:
	var value := host.active.state.value
	return value.story_hosts.get(HOME)=="done" and value.receipts.get(GIFT,{}).get("source_hash")=="5".sha256_text() and value.services.gold==52

func reach_nest(already_issued := false) -> bool:
	var wallet := int(host.active.services.ledger().gold)
	gifts.clear()
	assembly.ferry.gift_granted.connect(func(amount: int): gifts.append(amount))
	if not verify(await play([["walk",972],["jump",0,12],["boost",0,-1,0,15],["land",0]]) and assembly.ferry.riding,"land on the basket"): return false
	await ticks(255)
	var unchanged: bool = host.active.state.value.receipts.has(GIFT)==already_issued and host.active.services.ledger().gold==wallet
	if not verify(assembly.ferry.phase=="high" and gifts.is_empty() and unchanged,"riding alone does not pay"): return false
	return verify(await play([["jump",1,22],["land",1],["walk",1138]]) and await stand(554),"jump onto the nest")

func reopen_fixture(legacy: bool) -> bool:
	var state := host.active.state
	var fixture := before_rescue.duplicate(true)
	if legacy: fixture.story_hosts[HOME] = "done"
	# The old player can still be standing on the nest. Freeze that scene
	# before loading the new ledger so audio shutdown cannot issue its gift.
	host.process_mode = Node.PROCESS_MODE_DISABLED
	if not verify(state.commit(fixture,state.revision),"write a two-bell test slot"): return false
	await stop_host()
	await start_host()
	return verify(host.active.room.room_id=="P06" and assembly.ferry.saved==legacy and await stand(1638),"restore at the south landing")

func gift_recovery() -> bool:
	if not await reopen_fixture(false) or not await reach_nest(): return false
	if not await die(): return false
	if not verify(unpaid(),"death during flight leaves the rescue available"): return false
	if not await enter_from_south() or not await reach_nest(): return false
	var state := host.active.state
	var revision := state.revision
	await drop()
	state.storage.blocked = true
	await ticks(115)
	state.storage.blocked = false
	if not verify(player.position.y>assembly.ferry.nest.end.y,"leave the nest during the flight"): return false
	if not verify(state.error=="write_blocked" and state.revision==revision and unpaid() and not assembly.ferry.saved,
		"failed write publishes neither a rescue nor money nor feedback"): return false
	await ticks(90)
	if not verify(issued() and gifts==[5] and state.revision==revision+1 and state.value.receipts[GIFT].revision==state.revision,
		"one retry commits the rescue and the loose coins together"): return false
	if not await reopen_fixture(true) or not await reach_nest(): return false
	if not await wait_for_fan(): return false
	await ticks(110)
	if not verify(await sweep_gift(),"a previously reunited family gives the missing gift on the nest"): return false
	await stop_host()
	await start_host()
	if not verify(paid() and assembly.ferry.saved and await stand(1638),"the legacy gift survives another Continue"): return false
	if not await reach_nest(true): return false
	await ticks(120)
	return verify(paid() and gifts.is_empty(),"returning to a paid nest never replays the gift")

func west() -> bool:
	if not verify(await play(WEST) and await stand(922),"reach the western outcrop"): return false
	if not verify(await play([["jump",0,12],["boost",0,-1,0,11],["left",30]]) and not assembly.latch_open and player.position.x>139,"the latch blocks a recoil without H"): return false
	if not verify(await stand(750) or await stand(922),"recover on a west ledge"): return false
	if not verify(gain_on_return("H") and traversal.hook_enabled,"return with H"): return false
	if not verify(await enter_from_south() and await play(WEST) and await play([["jump",0,12],["boost",0,-1,0,11]]),"retrace the same ledges"): return false
	touch.move(-1)
	cast(Vector2(134,666))
	if not verify(await cross("F16","d224") and await stand(550),"open the latch with a hook and cross into F16"): return false
	if not verify(await side("P06","d224",1) and await stand(750),"return through d224"): return false
	return verify(assembly.latch_open and await walk(166),"walk away from the open forest latch")

func die() -> bool:
	# Inject the lethal hit through the production damage policy.
	var s := host.active
	var rest: Dictionary = s.state.value.rest
	var cycle := int(s.state.value.cycle)
	var damage := DamageRequest.new()
	damage.token = s.lifetime.token()
	damage.health_epoch = s.controller.actor_resources.health.epoch
	damage.actor_epoch = s.lifetime.actor_epoch
	damage.source_id = &"test_fatal"
	damage.target_id = &"player"
	damage.event_id = &"ferry_retry"
	damage.amount = s.controller.actor_resources.health.current
	if not verify(s.policy.submit(damage),"admit a lethal damage fixture"): return false
	for frame in 400:
		await physics_frame
		if host.active!=s and not host.crossing: break
	if not verify(not host.crossing and host.active.room.room_id==rest.room and host.active.state.value.cycle==cycle+1,"return to the last rest station"): return false
	return true

func retry_after_open() -> bool:
	await ticks(90)
	if not await die(): return false
	host.enter_room("P06","d006")
	await ticks(12)
	if not verify(paid() and assembly.ferry.saved and assembly.mechanism.shortcut_open and host.active.room.creatures.beetle.attack_behavior.state==&"rest","reunited birds, settled beetle and bridge survive death"): return false
	if not verify(await play([["walk",2740],["jump",-1,15],["boost",-1,-1,-1,36],["walk",2000],["land",0]]) and await stand(986),"reach the open drawbridge"): return false
	if not verify(await play([["jump",-1,12],["boost",-1,0,-1,22],["land",-1],["walk",1420]]) and await stand(1152),"recoil over the open gap to the wall route"): return false
	return true

func route() -> void:
	if not verify(await preload("plains_start_input.gd").take_ground_gun(host),"take the P01 weapon"): return
	host.enter_room("P10","d014")
	await ticks(12)
	if not verify(await walk(843) and await cross("P06","d014") and await stand(82),"arrive before W from above"): return
	if not verify(await walk(1358),"stand beside the shoulder cache"): return
	await use_chest()
	if not verify(not traversal.wall_enabled and not host.active.room.physical_action("scatter22_P06").opened(),"the shoulder cache requires W"): return
	if not await road(): return
	if not await tower(): return
	if not verify(unpaid(),"the through route and both chests do not pay for a rescue"): return
	if not verify(await walk(1190),"stand over the nest on the tower grate"): return
	await drop()
	if not verify(await stand(554),"drop straight to the nest without the basket"): return
	await ticks(120)
	if not verify(unpaid() and assembly.ferry.phase=="bound","arriving from above cannot bypass the rescue"): return
	if not await rescue(): return
	if not verify(await west(),"complete the forest circuit"): return
	if not verify(await retry_after_open(),"retry and traverse the opened bridge"): return
	verify(await gift_recovery(),"recover interrupted and legacy rescues")

func test_label() -> String:
	return "PLAINS P06"

func run() -> void:
	await start_host()
	await route()
	await stop_host()
	for suffix in ["",".bak",".backup",".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+suffix))
	print(test_label()," failures=",failures," checks=",checks)
	quit(1 if failures else 0)
