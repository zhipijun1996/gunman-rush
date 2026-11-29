extends SceneTree
## Two native processes share one isolated gameplay slot: take the P04
## roadside gear with the start weapon, then restore and revisit its real shelf.
const GEAR := "TG01"
const REWARD := "wr_TG01"
var host := WorldGameHost.new()
var failures := 0

class TestSlot extends PlayableWorldSave:
	var reject := false
	func commit(payload: Dictionary, revision: int) -> bool:
		return false if reject else super.commit(payload,revision)

func _initialize() -> void: run.call_deferred()

func check(ok: bool, note: String) -> bool:
	if not ok:
		failures+=1
		printerr("FAIL TG01 ",note," at ",host.active.player.position if host.active!=null else Vector2.ZERO)
	return ok

func ticks(count: int) -> void:
	for frame in count: await physics_frame

func walk(x: float) -> bool:
	var room:=host.active
	var direction:=signf(x-room.player.position.x)
	room.controller.router.set_move_axis(direction)
	for frame in 220:
		if room!=host.active: return false
		if direction*(x-room.player.position.x)<=2: break
		await physics_frame
	room.controller.router.set_move_axis(0)
	return absf(x-room.player.position.x)<9

func interact() -> void:
	for down: bool in [true,false]:
		var key:=InputEventKey.new()
		key.physical_keycode=KEY_UP
		key.keycode=KEY_UP
		key.pressed=down
		root.push_input(key,true)
		await ticks(2)

func identity(payload: Dictionary) -> bool:
	var receipt: Dictionary=payload.receipts.get(REWARD,{})
	return (payload.gear_ids.carried==[GEAR] and payload.gear_ids.delivered.is_empty()
		and payload.inventory.get("time_gear",0)==1 and receipt.get("source")==REWARD
		and receipt.get("source_hash")==MetaSaveService.canonical_json(host.active.room_dressing.offers[REWARD]).sha256_text())

func defeat(enemy: EnemyActor) -> bool:
	var room:=host.active
	for shot in 10:
		if enemy.health.terminal: return true
		var aim:=room.player.position.direction_to(enemy.motor.position)
		room.controller.router.request_action(&"shoot_release",aim)
		await ticks(28)
	return enemy.health.terminal

func at_shelf() -> bool:
	var room:=host.active
	var site:=room.room_dressing as WorldRoomDressing
	if not check(site!=null and site.points.has(REWARD),"the bound P04 places the catalog gear"):return false
	var at: Vector2=site.points[REWARD]
	if not check(await walk(1722),"walk up the short slope onto the patrol road"):return false
	if not check(await defeat(room.room.enemies.road_grub),"clear the east patrol with the collected sidearm"):return false
	if not check(await walk(1460) and await defeat(room.room.enemies.bridge_scout),"approach the rail along the normal road"):return false
	if not check(await walk(at.x),"walk underneath the raised gear"):return false
	await ticks(12)
	if not check(room.player.is_on_floor() and room.player.position.y-at.y>WorldRoomDressing.REACH,"standing beneath the raised rail is out of reach"):return false
	await interact()
	check(not room.state.value.receipts.has(REWARD),"interacting from the road cannot award the gear")
	room.controller.router.request_action(&"jump")
	await ticks(16)
	room.controller.router.request_action(&"jump_release")
	await ticks(50)
	return check(room.player.is_on_floor() and site.in_reach(REWARD),"ordinary jump lands within reach behind the rail")

func collect(slot: TestSlot) -> void:
	if not check(await preload("plains_start_input.gd").take_ground_gun(host),"begin with the normal P01 acquisition"):return
	# Start on P03's upper door apron, then cross west into P04 normally.
	# Other room regressions cover the ascent to this apron.
	host.enter_room("P03","d003")
	await ticks(6)
	host.active.controller.router.set_move_axis(-1)
	for frame in 160:
		await physics_frame
		if host.active.room.room_id=="P04" and not host.crossing: break
	var room:=host.active
	room.controller.router.set_move_axis(0)
	if not check(room.room.room_id=="P04" and not host.crossing and room.player.is_on_floor(),"arrive from the actual P03 western gate"):return
	if not await at_shelf():return
	var site:=room.room_dressing as WorldRoomDressing
	check(site.objects[REWARD].visible and not room.state.value.receipts.has(REWARD) and not room.state.has("discover_p04_old_road_niche"),"gear is visible and independent of the P17 discovery")
	var before:=room.state.revision
	slot.reject=true
	await interact()
	slot.reject=false
	check(room.state.revision==before and site.objects[REWARD].visible and not room.state.value.receipts.has(REWARD),"rejected disk transaction keeps the gear available")
	await interact()
	check(identity(room.state.value) and not site.objects[REWARD].visible,"physical pickup commits one carried identity and removes its scene object")
	var revision:=room.state.revision
	await interact()
	check(not site.claim(REWARD,before) and room.state.revision==revision,"repeat input and a stale claim cannot duplicate the transaction")

func restore(slot: TestSlot) -> void:
	var room:=host.active
	if not check(room.room.room_id=="P04" and identity(room.state.value),"the second process reopens P04 with the same carried identity"):return
	var saved:=slot.load_profile()
	check(saved.accepted and identity(saved.payload),"native save independently agrees with the room inventory")
	var site:=room.room_dressing as WorldRoomDressing
	check(site.objects.has(REWARD) and not site.objects[REWARD].visible,"restored scenery suppresses the claimed gear")
	check(not room.state.has("discover_p04_old_road_niche"),"the gear leaves the separate unvisited P17 discovery untouched")
	print("TG01 receipt=",REWARD," carried=",saved.payload.gear_ids.carried," delivered=",saved.payload.gear_ids.delivered," time_gear=",saved.payload.inventory.time_gear)

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=2 or args[0] not in ["collect","restore"] or not args[1].get_file().begins_with("gunman-plains-gear-") or not OS.get_user_data_dir().begins_with(args[1]+"/"):
		printerr("FAIL TG01 needs an isolated native slot")
		quit(1)
		return
	var slot:=TestSlot.new()
	slot.configure_world()
	host.storage=slot
	root.add_child(host)
	await ticks(4)
	if check(host.active!=null,"launch the official registry with a gameplay slot"):
		if args[0]=="collect": await collect(slot)
		else: await restore(slot)
		await host.active.audio_service.shutdown()
	host.free()
	print("PLAINS TG01 ",args[0]," failures=",failures)
	quit(1 if failures else 0)
