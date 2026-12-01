extends SceneTree
## Physically drive the shipped host via the same viewport contacts as a phone.
## The P02 and P03 standalone takes open their real receiving entrance after
## the filmed character has picked up the real P01 weapon in the same session.
const Touch := preload("res://tests/plains_touch_driver.gd")
var touch := Touch.new()
var shell: WorldShell
var host: WorldGameHost
var failed := false

func _initialize() -> void:
	run.call_deferred()

func wait_ticks(count: int) -> void:
	for i in count: await physics_frame

func session_changed(_id: String) -> void:
	touch.attach(host.active)

func mark(id: String) -> void:
	print("V43_FRAME ",id," ",Engine.get_process_frames()," ",host.active.room.room_id," ",host.active.player.position)

func still(name: String) -> void:
	mark(name)
	var folder := OS.get_environment("ROOM_REVIEW_STILLS")
	if folder.is_empty(): return
	var path := folder.path_join(host.active.room.room_id+"-"+name+".png")
	RenderingServer.frame_post_draw.connect(func():
		if root.get_texture().get_image().save_png(path) != OK:
			check(false,"could not write the native camera frame "+name)
	,CONNECT_ONE_SHOT)

func check(condition: bool, message: String) -> bool:
	if not condition:
		failed = true
		printerr("V43_FAIL ",message," room=",host.active.room.room_id," player=",host.active.player.position)
	return condition

func walk_to(x: float, limit := 300) -> bool:
	var actor := host.active.player
	var direction := signf(x-actor.position.x)
	touch.move(direction)
	for i in limit:
		if not is_instance_valid(actor) or host.active.player != actor: break
		if direction*(x-actor.position.x) <= 1:
			touch.move(0)
			return true
		await physics_frame
	touch.move(0)
	return check(false,"walk to x=%.1f" % x)

func land(y: float, limit := 150) -> bool:
	for i in limit:
		if host.active.player.is_on_floor() and absf(host.active.player.position.y-y)<2.5: return true
		await physics_frame
	return check(false,"stand at y=%.1f" % y)

func interact() -> void:
	touch.tap(touch.controls.interact_center)
	await wait_ticks(5)

## Film a real opening, the airborne physical payout and the walking pickup.
func open_cash_box(id: String, amount: int) -> bool:
	var session := host.active
	var box := session.room.physical_action(id) as WorldCoinChest
	if not check(box != null and not box.opened(), "closed cash box "+id): return false
	var starting_gold: int = session.services.ledger().gold
	await wait_ticks(16)
	still("box_closed")
	await interact()
	if not check(box.opened() and starting_gold == session.services.ledger().gold, "opening does not pay directly"): return false
	await wait_ticks(9)
	var airborne := 0
	var source := "chest:%s/%s"%[session.room.room_id,id]
	for unit: Dictionary in session.room.loot.pickups:
		if unit.source == source and not unit.claimed and unit.kind == "coin" and unit.position.y < box.position.y:
			airborne += int(unit.amount)
	if not check(airborne == amount, "full "+str(amount)+"-coin payout is visibly airborne"): return false
	still("box_burst")
	await wait_ticks(72)
	# Follow settled coins with the same ground movement a player uses.
	for n in 12:
		if int(session.services.ledger().gold) >= starting_gold+amount: break
		var next: Dictionary = {}
		for unit: Dictionary in session.room.loot.pickups:
			if unit.source == source and not unit.claimed and unit.kind == "coin":
				next = unit
				break
		if next.is_empty(): break
		if not await walk_to(next.position.x): return false
		await wait_ticks(8)
	if not check(session.services.ledger().gold == starting_gold+amount, "collect the entire cash box payout on foot"): return false
	still("box_empty")
	await wait_ticks(12)
	return true

## Hold through the public gameplay presentation, then verify normal movement resumes.
func take_major_reward(kind: String, id: String) -> bool:
	var session := host.active
	var sequence := session.acquisition
	if not check(sequence != null and not sequence.active, "acquisition sequence available"): return false
	var starts: Array = []
	sequence.started.connect(func(k: StringName, item: String): starts.append([str(k),item]), CONNECT_ONE_SHOT)
	await interact()
	if not check(starts.size()==1 and starts[0]==[kind,id] and sequence.active,"acquire "+kind+" "+id): return false
	await wait_ticks(45)
	if not check(sequence.active and sequence.presentation.held_texture != null,"the acquired item has a visible held sprite"): return false
	still("item_raised")
	for i in 240:
		if not sequence.active: break
		await physics_frame
	if not check(not sequence.active and session.controller.active, "acquisition settles and returns control"): return false
	await wait_ticks(6)
	still("control_returned")
	await wait_ticks(12)
	return true

func vault(x: float, y: float, shoot := Vector2.ZERO, launch_ticks := 8) -> bool:
	touch.move(signf(x-host.active.player.position.x))
	touch.jump(true)
	await wait_ticks(launch_ticks)
	if not shoot.is_zero_approx(): touch.fire(shoot)
	var reached := await walk_to(x)
	touch.jump(false)
	return reached and await land(y)

func collect_weapon() -> bool:
	var session := host.active
	if not check(session.room.room_id=="P01" and not session.state.has("gun") and session.opening != null,"P01 needs a fresh unarmed opening"): return false
	mark("wake")
	for i in 180:
		if session.controller.active and session.player.is_on_floor(): break
		await physics_frame
	if not await walk_to(session.opening.global_position.x): return false
	await wait_ticks(12)
	await interact()
	if not check(session.state.has("gun") and session.controller.shoot_ability.enabled,"touch interaction picked up the gun"): return false
	mark("gun")
	for i in 180:
		if not session.acquisition.active: break
		await physics_frame
	if not check(not session.acquisition.active and session.controller.active,"restore control after taking the sidearm"): return false
	await wait_ticks(28)
	return true

func start_title() -> bool:
	var scene: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	shell = scene.instantiate()
	var slot:=PlayableWorldSave.new()
	slot.configure_world("user://v43_early_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()],false,"v43_early")
	shell.storage=slot
	root.add_child(shell)
	for i in 10: await process_frame
	var begin := shell.page_host.find_child("BeginAdventure",true,false) as Button
	if begin==null:
		printerr("Title has no New Game button")
		shell.queue_free()
		await process_frame
		await process_frame
		return false
	var pos := begin.get_global_rect().get_center()
	touch.viewport = root
	touch.finger(Touch.USE,pos,true)
	await wait_ticks(3)
	touch.lift(Touch.USE)
	for i in 4: await process_frame
	host = shell.world
	if host==null or host.active==null:
		printerr("Could not start through the title: ",shell.page," ",shell.notice.text if shell.notice else "")
		shell.queue_free()
		await process_frame
		await process_frame
		return false
	host.room_changed.connect(session_changed)
	session_changed("P01")
	return true

func wait_cross(id: String, door: String) -> bool:
	for i in 210:
		await physics_frame
		if host.active.room.room_id==id and not host.crossing: break
	touch.move(0)
	touch.jump(false)
	return check(host.active.room.room_id==id and host.active.state.value.entry==door and host.last_error.is_empty(),"cross "+door+" into "+id+": "+host.last_error)

func side(id: String, door: String, axis: float) -> bool:
	touch.move(axis)
	return await wait_cross(id,door)

func down(id: String,door: String,x: float) -> bool:
	if not await walk_to(x): return false
	return await wait_cross(id,door)

func up(id: String,door: String) -> bool:
	await wait_ticks(10)
	touch.jump(true)
	return await wait_cross(id,door)

func fight(id: String) -> bool:
	var actor: EnemyActor = host.active.room.enemies[id]
	for i in 9:
		if actor.health.terminal: break
		touch.fire(host.active.player.position.direction_to(actor.motor.position+Vector2.DOWN*2))
		await wait_ticks(30)
	return check(actor.health.terminal,"defeat "+id+" from the actual field")

func first(high: bool, return_home := true, via_well := false) -> void:
	var wallet: int=host.active.services.ledger().gold
	if high:
		if not await walk_to(912): return
		await interact()
		var box=host.active.room.physical_action("p01_loft_coin_chest")
		if not check(not box.opened(),"cannot take the five coins underneath the loft"): return
		touch.jump(true)
		await wait_ticks(7)
		touch.fire(Vector2.DOWN)
		await wait_ticks(30)
		touch.jump(false)
		if not await land(693) or not await walk_to(919): return
		if not await open_cash_box("p01_loft_coin_chest",5): return
		if via_well:
			if not await walk_to(1001) or not await vault(1240,719): return
			if not await take_ditch(): return
		elif not await cross_eastern_cut(): return
	else:
		if not await walk_to(1070) or not await land(928): return
		if not await vault(1164,820) or not await vault(1254,719): return
		if not await take_ditch(): return
	var expected: int=wallet+(5 if high else 0)
	if via_well or not high: expected+=int(host.active.content_enemy_gold.well_grub)
	if not check(int(host.active.services.ledger().gold)==expected,"the wallet matches only the reward sources actually visited"): return
	if not high and not check(not host.active.room.physical_action("p01_loft_coin_chest").opened(),"exploring the culvert does not spend the loft reward"): return
	if not await walk_to(2555): return
	if not await side("P02","d001",1) or not await land(677.7655): return
	mark("d001")
	if not return_home: return
	if not await side("P01","d001",-1) or not await land(918): return
	if high:
		if not check(host.active.room.physical_action("p01_loft_coin_chest").opened(),"re-entered chest stays empty"): return
	if high and not via_well:
		if not check(host.active.room.element_runtime.nodes.culvert_seal.hp[0]==1 and not host.active.room.enemies.well_grub.health.terminal,"the high route bypasses both the sealed chamber and the live patrol"): return
	else:
		var plug:BreakableTerrain=host.active.room.element_runtime.nodes.culvert_seal
		if not check(plug.hp[0]==0 and plug.pieces[0].collision_layer==0 and host.active.room.enemies.well_grub.health.terminal,"the discovered culvert stays open, with the surviving encounter state, on the way back"): return
	mark("finished")

func bell() -> bool:
	if not await walk_to(510) or not await land(677.7655): return false
	await wait_ticks(15)
	still("launch")
	if not await vault(834,657,Vector2(-1,.55),11): return false
	await wait_ticks(4)
	still("bell")
	return check(host.lesson_progress.has("landed"),"real recoil and landing rang the bell")

func read_route_notice(expected: String) -> bool:
	var reader:=host.active.sign_reader
	await wait_ticks(4)
	if not check(reader.hint.visible and reader.hint.text==host.active.controller.router.interact_prompt("阅读告示"),"touch reading cue appears at "+expected): return false
	await interact()
	if not check(reader.reading and expected in reader.message.text,"real sign explains "+expected): return false
	var button:=reader.panel.find_children("*","Button",true,false)[0] as Button
	var spot:=button.get_global_rect().get_center()
	touch.finger(Touch.USE,spot,true)
	await wait_ticks(2)
	touch.lift(Touch.USE)
	await wait_ticks(3)
	return check(not reader.reading and not paused,"close the route note with touch")

func destination_in_view(target: Vector2, label: String) -> bool:
	var projected:=root.canvas_transform*target
	return check(root.get_visible_rect().grow(-6).has_point(projected),"normal camera previews "+label)

func cross_eastern_cut() -> bool:
	if not await walk_to(1001) or not await vault(1240,719): return false
	if not await walk_to(1518) or not await land(719): return false
	await wait_ticks(15)
	if not destination_in_view(Vector2(1850,719),"drying loft across the irrigation cut"): return false
	if not destination_in_view(Vector2(1573,865),"the first safe catch shelf below the same jump"): return false
	still("field_choice")
	if not await vault(1870,701,Vector2(-1,.52),14): return false
	still("high_cut")
	if not await walk_to(2049) or not await vault(2263,780): return false
	still("shed")
	return await walk_to(2445) and await land(918)

func take_ditch() -> bool:
	if not await walk_to(1513): return false
	touch.move(1)
	touch.jump(true)
	await wait_ticks(18)
	if not await walk_to(1710): return false
	touch.jump(false)
	if not await land(934): return false
	still("cut_floor")
	var seal:BreakableTerrain=host.active.room.element_runtime.nodes.culvert_seal
	var health:=host.active.controller.actor_resources.health
	if not check(seal.intact_art != null and seal.hp[0]==1 and seal.pieces[0].collision_layer==1,"the grass bank contains a sealed chamber"): return false
	touch.move(1)
	await wait_ticks(20)
	touch.move(0)
	if not check(host.active.player.position.x<1744 and health.current==health.capacity,"the intact lip blocks entry and the patrol cannot hit through the shore"): return false
	var cover:WorldForegroundCover=host.active.room.element_runtime.nodes.culvert_face
	if not check(not cover.chunks.values().any(func(tile:Dictionary)->bool: return tile.open),"standing against the unbroken seam keeps the chamber face closed"): return false
	still("cracked_silt")
	await wait_ticks(20)
	touch.fire(Vector2.RIGHT)
	await wait_ticks(24)
	if not check(seal.hp[0]==0 and seal.pieces[0].collision_layer==0,"a shot opens the side chamber"): return false
	if not await walk_to(1813) or not await land(934): return false
	await wait_ticks(8)
	if not check(cover.chunks.values().any(func(tile:Dictionary)->bool: return tile.open),"passing the actual break reveals the interior masonry"): return false
	still("open_watercourse")
	await wait_ticks(12)
	var coins_before: int=host.active.services.ledger().gold
	if not await fight("well_grub"): return false
	var source_key:="enemy:P01/well_grub:cycle:"+str(host.active.state.value.cycle)
	if not check(host.active.state.value.receipts.has("income:"+source_key),"the ordinary patrol issues its own loot receipt"): return false
	for i in 6:
		var pickup: Dictionary={}
		for coin: Dictionary in host.active.room.loot.pickups:
			if coin.source==source_key and not coin.claimed:
				pickup=coin
				break
		if pickup.is_empty(): break
		if not await walk_to(pickup.position.x): return false
		await wait_ticks(10)
	if not check(host.active.services.ledger().gold==coins_before+host.active.content_enemy_gold.well_grub,"walk through the real patrol payout independently of the loft chest"): return false
	if not await walk_to(1996) or not await land(934): return false
	still("well_foot")
	touch.jump(true)
	await wait_ticks(16)
	touch.fire(Vector2.DOWN)
	await wait_ticks(45)
	touch.jump(false)
	if not await land(701): return false
	still("rejoin")
	if not await walk_to(2049) or not await vault(2263,780): return false
	return await walk_to(2445) and await land(918)

func cross_gauge() -> bool:
	if not await walk_to(1200) or not await read_route_notice("量水渡架"): return false
	if not await walk_to(1228) or not await vault(1339,636,Vector2.ZERO,8): return false
	var cart:WorldMovingPlatform=host.active.room.element_runtime.nodes.gauge_walk
	if not check(cart.carries_player() and is_zero_approx(cart.cart_distance),"board the measuring ferry at its west mooring"): return false
	if not destination_in_view(Vector2(1744,653),"landward receiving edge before driving"): return false
	await interact()
	if not check(host.active.controller.driven_cart==cart,"interaction takes the crank"): return false
	touch.move(1)
	for frame in 190:
		await physics_frame
		if cart.cart_distance>cart.path.length-1: break
	touch.move(0)
	await wait_ticks(8)
	if not check(cart.cart_distance>cart.path.length-1 and cart.carries_player(),"crank the ferry across the lower drainage fork"): return false
	still("gauge")
	await interact()
	if not check(host.active.controller.driven_cart==null,"release the ferry controls at the eastern landing"): return false
	return await vault(1770,635,Vector2.ZERO,10)

func field() -> void:
	if not await bell(): return
	if not await cross_gauge(): return
	# The east field is an open, dry furrow. Both lips share this line of sight.
	if not await walk_to(2172) or not await land(769): return
	still("furrow")
	if not await vault(2310,719.7655): return
	if not await fight("east_road_grub"): return
	if not await walk_to(2718) or not await side("P03","d002",1): return
	if not await land(float(host.active_doc.exits.d002.spawn[1])): return
	mark("d002")
	if not await side("P02","d002",-1) or not await land(719.7655): return
	if not check(host.active.room.enemies.east_road_grub.health.terminal,"defeated guard remains down after d002 round-trip"): return
	if not await walk_to(2237) or not await land(719.7655): return
	if not await vault(2054,720): return
	if not await vault(2243,719.7655): return
	if not check(host.active.player.is_on_floor(),"both directions can clear the dry furrow in a plain jump above the bed"): return
	mark("finished")

func bankside_jump(x:float,foot:float) -> bool:
	touch.jump(true)
	await wait_ticks(6)
	var reached:=await walk_to(x)
	await wait_ticks(10)
	touch.jump(false)
	return reached and await land(foot-18)

func drainage() -> void:
	if not await bell() or not await walk_to(1228) or not await vault(1339,636): return
	var cart:WorldMovingPlatform=host.active.room.element_runtime.nodes.gauge_walk
	await interact()
	touch.move(1)
	for frame in 180:
		await physics_frame
		if cart.cart_distance>=162: break
	touch.move(0)
	await wait_ticks(36)
	if not check(cart.carries_player() and cart.position.x>1500 and cart.position.x<1560 and absf(cart.cart_speed)<.01,"release the crank above the real drain and stop between the docks"): return
	await interact()
	if not await walk_to(cart.position.x+79): return
	await wait_ticks(13)
	still("drain")
	if not await down("P19","d330",1600) or not await land(60): return
	if not await up("P02","d330") or not await land(1348): return
	for step:Vector2 in [Vector2(1531,1264),Vector2(1668,1167),Vector2(1530,1082),Vector2(1471,1001),Vector2(1406,917),Vector2(1341,837),Vector2(1278,757)]:
		if not await bankside_jump(step.x,step.y): return
	if not await walk_to(1262.5) or not await vault(1226,657): return
	mark("finished")

func grass() -> void:
	if not await walk_to(508): return
	touch.move(1)
	touch.jump(true)
	await wait_ticks(18)
	if not await walk_to(730): return
	touch.jump(false)
	if not await land(871): return
	if not check(not host.active.state.has("discover_p02_low_slope"),"ordinary jump falls short; remote grass stays closed"): return
	var mask := preload("p02_grass_mask.gd")
	var mouth := Vector2(414,896)
	for recess: Vector2 in [Vector2(300,822),Vector2(417,833),Vector2(515,850),Vector2(562,867)]:
		if not check(mask.opacity(host.active,recess)>.95,"covered lateral root room has no exposed back wall or daylight"): return
	for depth: float in [896,970,1066,1169,1272,1360]:
		if not check(mask.opacity(host.active,Vector2(406,depth))>.95,"whole hidden channel is clad through depth %.0f"%depth): return
	if not await fight("grass_verge_grub"): return
	if not await walk_to(584) or not await land(871): return
	await wait_ticks(32)
	still("covered")
	await wait_ticks(6)
	if not check(mask.opacity(host.active,mouth)>.95 and not host.active.state.has("discover_p02_low_slope"),"grass and map stay closed at the lower combat shoulder"): return
	if not await walk_to(477) or not await land(871): return
	await wait_ticks(18)
	still("grass")
	await wait_ticks(6)
	if not check(mask.opacity(host.active,mouth)<.1 and host.active.state.has("discover_p02_low_slope") and not host.active.state.value.explored.has("P16"),"close inspection reveals physical entrance before the map reports a visit"): return
	if not await walk_to(584) or not await land(871): return
	await wait_ticks(42)
	still("reclosed")
	await wait_ticks(6)
	if not check(mask.opacity(host.active,mouth)>.95 and host.active.state.has("discover_p02_low_slope"),"same lower shoulder restores the grass and preserves discovery"): return
	if not await walk_to(477) or not await land(871): return
	await wait_ticks(16)
	if not check(mask.opacity(host.active,mouth)<.1,"second approach reopens the same mouth"): return
	if not await down("P16","d009",400): return
	if not await land(float(host.active_doc.exits.d009.spawn[1])): return
	if not await up("P02","d009") or not await land(1248): return
	await wait_ticks(22)
	if not check(host.active.state.value.explored.has("P16") and host.active.state.has("discover_p02_low_slope") and mask.opacity(host.active,Vector2(440,1240))<.1,"upward return reveals its own tread and keeps discovery"): return
	still("root_return")
	await wait_ticks(6)
	for step: Vector2 in [Vector2(350,1164),Vector2(468,1101),Vector2(350,979),Vector2(465,889)]:
		if not await walk_to(445 if step.x<400 else 370): return
		mark("grass_tread")
		if not await vault(step.x,step.y-18,Vector2.ZERO,6): return
	mark("finished")

func death() -> void:
	if not await walk_to(677) or not await land(871): return
	var original:=host.active
	var patrol:EnemyActor=original.room.enemies.grass_verge_grub
	for i in 3000:
		await physics_frame
		if host.active!=original or not original.controller.active: break
		touch.move(clampf((patrol.motor.position.x-original.player.position.x)/12.0,-1.0,1.0))
	touch.move(0)
	if not check(not original.controller.active and original.controller.actor_resources.health.terminal,"actual patrol contact depleted health"): return
	for i in 300:
		await physics_frame
		if host.active.room.room_id=="P01" and not host.crossing: break
	if not check(host.active.room.room_id=="P01" and host.active.state.has("gun"),"real rest retained gun on death"): return
	var rest:=FixedWorldProvider.point(host.active.state.value.rest.point)
	if not await land(rest.y): return
	if not check(host.active.player.position.distance_to(rest)<3 and host.active.controller.actor_resources.health.current==host.active.controller.actor_resources.health.capacity,"full health at supported rest point"): return
	mark("finished")

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	var mode: String=args[0] if args.size()==1 else "P01"
	if not await start_title(): quit(1);return
	if await collect_weapon():
		if mode not in ["P01","low","culvert"]:
			host.enter_room("P02","d001")
			await wait_ticks(10)
			if not check(host.active.room.room_id=="P02","P02 western receiving point"): pass
			mark("field")
		if not failed:
			match mode:
				"P01": await first(true)
				"low": await first(false)
				"culvert": await first(true,true,true)
				"P02": await field()
				"grass": await grass()
				"drain": await drainage()
				"death": await death()
				_: check(false,"unknown mode "+mode)
	check(await preload("res://tests/world_audio_cleanup.gd").drain(shell),"audio drained")
	shell.queue_free()
	await process_frame
	await process_frame
	print("V43 EARLY ",mode," failures=",int(failed))
	quit(1 if failed else 0)
