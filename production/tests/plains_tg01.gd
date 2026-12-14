extends SceneTree
## Two native processes share one isolated gameplay slot: take the P04
## roadside gear with mobile controls, then restore the same reward ledger.
const GEAR := "TG01"
const REWARD := "wr_TG01"
var host := WorldGameHost.new()
var failures := 0
var airborne_use := Vector2.INF
var touch := preload("plains_touch_driver.gd").new()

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
	touch.move(direction)
	for frame in 220:
		if room!=host.active: return false
		if direction*(x-room.player.position.x)<=2: break
		await physics_frame
	touch.move(0)
	return absf(x-room.player.position.x)<9

func interact() -> void:
	touch.interact()
	await ticks(4)

func landed(y: float) -> bool:
	for frame in 100:
		if host.active.player.is_on_floor() and absf(host.active.player.position.y-y)<2: return true
		await physics_frame
	return false

# A left thumb steers; the right thumb leaves jump, drags the aiming pad, then fires.
# The destination controls horizontal steering, never the body position.
func jump_to(x: float, shot: Vector2 = Vector2.ZERO, fire_at := 18, use_at := Vector2.INF, hold_jump := false) -> float:
	var player:=host.active.player
	var side:=signf(x-player.position.x) if absf(x-player.position.x)>2 else 0.0
	touch.move(side)
	touch.jump(true)
	var top:=player.position.y
	var left_floor:=false
	for frame in 105:
		if shot!=Vector2.ZERO:
			if frame==fire_at-6 and not hold_jump: touch.jump(false)
			if frame==fire_at-4: touch.finger(touch.AIM,touch.controls.right_center,true)
			if frame==fire_at-3: touch.drag(touch.AIM,touch.controls.right_center+shot.normalized()*touch.controls.radius)
			if frame==fire_at: touch.lift(touch.AIM)
		elif use_at.is_finite() and frame==21:
			touch.jump(false)
		await physics_frame
		top=minf(top,player.position.y)
		if side*(x-player.position.x)<=2: touch.move(0)
		if not player.is_on_floor():
			left_floor=true
			if use_at.is_finite() and not airborne_use.is_finite() and player.position.distance_to(use_at)<WorldRoomDressing.REACH:
				airborne_use=player.position
				touch.interact()
		elif left_floor: break
	touch.jump(false)
	touch.move(0)
	await ticks(4)
	return top

# Keep jump held for the strongest possible straight boost. This reproduces
# the original platform skip, including keyboard / three-finger timing.
func vertical_shot(fire_at: int, test_underside := false) -> float:
	var player:=host.active.player
	touch.jump(true)
	await ticks(fire_at)
	touch.fire(Vector2.DOWN)
	var top:=player.position.y
	for frame in 90:
		await physics_frame
		top=minf(top,player.position.y)
		if test_underside and not player.is_on_floor() and player.get_real_velocity().y>=0.0:
			touch.interact()
			test_underside=false
		if player.is_on_floor(): break
	touch.jump(false)
	await ticks(4)
	return top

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
		# Counter recoil while clearing the road next to the room seam.
		touch.move(signf(aim.x))
		touch.fire(aim)
		await ticks(17)
		touch.move(0)
		await ticks(11)
		if host.active != room or not is_instance_valid(enemy): return false
	return enemy.health.terminal

func at_shelf() -> bool:
	var room:=host.active
	var site:=room.room_dressing as WorldRoomDressing
	if not check(site!=null and site.points.has(REWARD),"the bound P04 places the catalog gear"):return false
	var at: Vector2=site.points[REWARD]
	var rail:=FixedWorldProvider.rect(host.active_doc.entities.rail_runup.properties.rect)
	var board:=FixedWorldProvider.rect(host.active_doc.entities.turnback_bent.properties.rect)
	var rail_y:=rail.position.y-18
	var board_y:=board.position.y-18

	if not check(await landed(925) and await walk(3280) and await defeat(room.room.enemies.road_grub),"clear the cart road on the east field"):return false
	for leg in [[2880,2782,808],[2516,2420,692]]:
		if not await walk(leg[0]):return false
		await jump_to(leg[1])
		if not check(await landed(leg[2]) and await walk(leg[1]),"normal jump reaches the next field terrace"):return false
	if not check(await walk(2130) and await defeat(room.room.enemies.bridge_scout),"approach the gear on the separate upper road"):return false
	if not check(await walk(at.x),"walk underneath the raised gear"):return false
	if not check(await landed(692),"stand on the through road under the item"):return false
	await interact()
	if not check(not room.state.value.receipts.has(REWARD),"interaction from underneath leaves the gear in place"):return false
	var hp:=room.controller.actor_resources.health.current
	await jump_to(at.x)
	if not check(await landed(rail_y),"the former one-jump pickup now reaches only the launch rail"):return false
	await interact()
	if not check(not site.in_reach(REWARD) and not room.state.value.receipts.has(REWARD),"one jump and interaction from the original rail cannot collect"):return false
	# The landing test, rather than proximity alone, protects the collection. Include
	# both overhanging toes, the axis under the gear, and the clearest vertical air.
	var vertical_apex:=INF
	for foot: int in [1991,2050,2156]:
		if not check(await walk(foot) and await landed(rail_y),"stand on the launch rail at x%d"%foot):return false
		for fire_at: int in [12,17,20,23,27,31]:
			vertical_apex=minf(vertical_apex,await vertical_shot(fire_at,true))
			if not check(await landed(rail_y) and not site.in_reach(REWARD) and not room.state.value.receipts.has(REWARD),"held jump and straight-down recoil at x%d, frame %d cannot skip the relay"%[foot,fire_at]):return false
	if not check(vertical_apex>at.y,"a rail-only full-height recoil cannot reach the top deck landing height"):return false
	if not check(await walk(2003),"approach the western lip of the launch rail"):return false
	var normal_apex:=await jump_to(1866)
	if not check(await landed(692) and normal_apex>board_y,"ordinary cross-gap jump misses the high board and lands on the road"):return false
	if not check(room.controller.actor_resources.health.current==hp and not room.state.value.receipts.has(REWARD),"the miss preserves health and the unclaimed gear"):return false
	var field_apex:=INF
	for foot: int in [1740,1876,1921]:
		if not check(await walk(foot) and await landed(692),"test the field below each open side and underside of the relay"):return false
		for fire_at: int in [15,20,25]:
			field_apex=minf(field_apex,await vertical_shot(fire_at))
			if not check(await landed(692) and not site.in_reach(REWARD),"straight-down road-floor recoil at x%d on frame %d misses the relay"%[foot,fire_at]):return false
		var aim:=Vector2(signf(foot-1866)*.28,1.0)
		field_apex=minf(field_apex,await jump_to(1866,aim,20,Vector2.INF,true))
		if not check(await landed(692) and not room.state.value.receipts.has(REWARD),"diagonal full-height field attempt cannot catch the relay from x%d"%foot):return false
	if not check(field_apex>board_y,"the actual field recoil envelope lies below the relay from either side"):return false
	if not check(await walk(at.x),"walk back to the rail after missing"):return false
	for attempt: Dictionary in [{"takeoff_x":2030,"fire_at":19},{"takeoff_x":2050,"fire_at":24}]:
		var fire_at: int=attempt.fire_at
		await jump_to(at.x)
		if not check(await landed(rail_y) and await walk(attempt.takeoff_x),"use the launch rail again after a miss or a retreat"):return false
		await jump_to(1866,Vector2(.35,1),fire_at)
		if not check(await landed(board_y),"touch recoil at takeoff frame %d reaches the high western board"%fire_at):return false
		var foot:=room.player.position
		await ticks(30)
		if not check(room.player.is_on_floor() and room.player.position.distance_to(foot)<2,"the relay lets both thumbs rest for half a second before turning"):return false
		if not check(await walk(1891),"move to the eastern side of the relay"):return false
		await jump_to(at.x,Vector2.ZERO,0,at)
		if not check(await landed(at.y) and await walk(at.x) and site.in_reach(REWARD),"reverse direction and land a normal jump on the reward platform"):return false
		if not check(airborne_use.is_finite() and not room.state.value.receipts.has(REWARD),"interacting inside gear reach in the air did not collect or queue a landing pickup"):return false
		if fire_at==19:
			if not check(await walk(1926) and await landed(692) and await walk(at.x),"leave the accessible prize untouched and recover to repeat the route"):return false
	print("TG01 touch: ordinary apex=",normal_apex," vertical recoil apex=",vertical_apex," field recoil apex=",field_apex," airborne use=",airborne_use," reached shelf with release frames 19 and 24")
	return check(room.controller.router.current_device==&"touch","the successful course used the actual touch overlay")

func collect(slot: TestSlot) -> void:
	if not check(await preload("plains_start_input.gd").take_ground_gun(host),"begin with the normal P01 acquisition"):return
	# Start on P03's upper door apron, then cross west into P04 normally.
	# Other room regressions cover the ascent to this apron.
	host.enter_room("P03","d003")
	await ticks(6)
	touch.attach(host.active)
	touch.move(-1)
	for frame in 160:
		await physics_frame
		if host.active.room.room_id=="P04" and not host.crossing: break
	var room:=host.active
	touch.attach(room)
	await ticks(2)
	touch.move(0)
	if not check(room.room.room_id=="P04" and not host.crossing and room.player.is_on_floor(),"arrive from the actual P03 western gate"):return
	if not check(room.state.has("gun") and not room.controller.traversal.wall_enabled and not room.controller.traversal.double_enabled and not room.controller.traversal.hook_enabled and not room.recoil_guard.owned,"use only the first-visit sidearm and starting movement"):return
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
