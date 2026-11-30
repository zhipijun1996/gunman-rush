extends SceneTree
## Follow the drain from the P02 lip with the starting gun, then climb back.
const Touch := preload("res://tests/plains_touch_driver.gd")
var host: FieldTerracePilot = preload("res://tests/plains_test_host.tscn").instantiate()
var touch := Touch.new()
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func ticks(n: int) -> void:
	for i in n: await physics_frame

func verify(ok: bool, detail: String) -> bool:
	checks+=1
	if not ok:
		failures+=1
		var at:=host.active.player.position if host.active!=null else Vector2.ZERO
		printerr("FAIL P19 ",detail," at ",at," / ",host.last_error)
	return ok

func rebind(_id: String) -> void:
	touch.attach(host.active)

func walk(x: float) -> bool:
	var s:=host.active
	var side:=signf(x-s.player.position.x)
	touch.move(side)
	for frame in 190:
		if host.active!=s: return false
		if side*(x-s.player.position.x)<=1:
			touch.move(0)
			return true
		await physics_frame
	touch.move(0)
	return false

func stand(y: float) -> bool:
	for frame in 110:
		if host.active.player.is_on_floor() and absf(host.active.player.position.y-y)<2: return true
		await physics_frame
	return false

func cross(room_id: String, door: String) -> bool:
	for frame in 160:
		await physics_frame
		if host.active.room.room_id==room_id and not host.crossing:
			touch.move(0)
			touch.jump(false)
			return host.active.state.value.entry==door and host.last_error.is_empty()
	return false

func jump(x: float, y: float, shot:=Vector2.ZERO, delay:=11) -> bool:
	touch.move(signf(x-host.active.player.position.x))
	touch.jump(true)
	await ticks(delay)
	if not shot.is_zero_approx(): touch.fire(shot)
	var moved:=await walk(x)
	touch.jump(false)
	return moved and await stand(y)

func clear_bank() -> bool:
	var grub: EnemyActor=host.active.room.enemies.dry_bank_grub
	for i in 8:
		if grub.health.terminal: return true
		touch.fire(host.active.player.position.direction_to(grub.motor.position))
		await ticks(28)
	return grub.health.terminal

func return_along_briar() -> bool:
	if not await walk(68): return false
	touch.jump(true)
	await ticks(11)
	var crossed := await walk(110)
	touch.jump(false)
	return crossed and await stand(484)

func touch_outer_briar() -> bool:
	var health := host.active.controller.actor_resources.health
	var before := health.current
	touch.move(-1)
	for frame in 60:
		await physics_frame
		if health.current < before: break
	touch.move(0)
	return health.current == before - 1

func route() -> void:
	if not verify(host.active!=null,"registered game starts"):return
	if not verify(await preload("plains_start_input.gd").take_ground_gun(host),"obtain the opening gun"):return
	host.enter_room("P02","d330")
	await ticks(8)
	if not verify(await stand(786.8593) and await walk(960) and await cross("P19","d330"),"fall down the physical P02 drain"):return
	if not verify(await stand(60) and not host.active.controller.traversal.wall_enabled,"ordinary upper sill before W"):return
	touch.jump(true)
	if not verify(await cross("P02","d330"),"an ordinary jump from the first sill returns immediately"):return
	if not verify(await walk(960) and await cross("P19","d330") and await stand(60),"re-enter after turning back"):return
	if not verify(await walk(462) and await stand(170),"turn east onto the inspection stoop"):return
	if not verify(await walk(607) and await stand(274),"the next broad shoulder interrupts the descent"):return
	if not verify(await walk(513) and await stand(361),"step off the bank-side stone shoulder onto dry mud"):return
	if not verify(await clear_bank(),"use the sidearm on the exposed bank patrol"):return
	if not verify(await walk(407) and await stand(379),"follow the graded mud bank to the spillway edge"):return
	var hp:=host.active.controller.actor_resources.health.current
	touch.move(-1)
	touch.jump(true)
	await ticks(66)
	touch.jump(false)
	touch.move(0)
	if not verify(host.active.player.position.x>179 and host.active.player.position.y>400,"full-length ordinary jump falls below the spillwall"):return
	if not verify(await walk(268),"walk from the foot of the coping to the loose maintenance slat"):return
	await ticks(145)
	if not verify(await stand(602) and host.active.controller.actor_resources.health.current==hp,"a normal jump misses the coping and lands on the safe silt bed"):return
	await ticks(120)
	if not verify(await jump(299,530),"the loose maintenance slat catches the retry jump"):return
	if not verify(await stand(602),"waiting on the slat lets it collapse back onto safe mud"):return
	await ticks(110)
	if not verify(await jump(299,530) and await jump(355,458) and await jump(419,379),"climb the reformed slat and the masonry heel to retry"):return
	if not verify(await walk(405) and await jump(147,318,Vector2(.95,.55)),"recoil across the dry flume to the west coping"):return
	if not verify(await walk(39) and await stand(423) and await walk(104) and await stand(484),"take the back of the spillwall into the lower channel"):return
	if not verify(host.active.recovery.selected.get("id") == "tailrace_perch", "the dry inner stair becomes the local retry perch"): return
	if not verify(await walk(73) and await stand(540), "aim the first descent at the clear part of the briar-covered shelf"): return
	if not verify(host.active.controller.actor_resources.health.current == hp, "the eastern edge of the shelf is safe"): return
	if not verify(await touch_outer_briar(), "continuing west into the rooted briar costs one health"): return
	await ticks(65)
	if not verify(await stand(484) and absf(host.active.player.position.x - 113) < 3, "the thorn returns the player to the nearby dry stair"): return
	if not verify(await walk(73) and await stand(540) and await walk(101), "correct the descent and pass the briar with health remaining"): return
	if not verify(await walk(141) and await cross("P20","d331"),"physically drop into P20 at its own settled mouth"):return
	touch.jump(true)
	if not verify(await cross("P19","d331") and await stand(632),"the return jump settles on the P19 receiving sill"):return
	if not verify(await walk(174) and await jump(103,540), "climb out of the mouth onto the clear inside of the shelf"): return
	if not verify(host.active.recovery.selected.get("id") == "outlet_refuge", "on the return trip the nearby receiving sill is active"): return
	if not verify(await touch_outer_briar(), "overshooting the clear toe also damages the returning player"): return
	await ticks(65)
	if not verify(await stand(632) and absf(host.active.player.position.x - 196) < 3, "the return attempt restarts beside the outlet"): return
	var return_health := host.active.controller.actor_resources.health.current
	if not verify(await walk(174) and await jump(103,540), "re-attempt the return from the outlet"): return
	if not verify(await return_along_briar(), "rise beside the briar into the unblocked gap before steering east"): return
	if not verify(await walk(106) and await jump(40,423), "cross back to the dry west shoulder"): return
	if not verify(await walk(23) and await jump(120,318), "regain the top of the weir"): return
	if not verify(await walk(166) and await jump(428,379,Vector2(-.95,.55)),"reverse recoil crosses the flume from the coping"):return
	if not verify(await walk(498) and await jump(619,274) and await jump(518,170) and await walk(449),"climb the high bank back to the daylight shaft"):return
	touch.jump(true)
	await ticks(16)
	if not verify(await walk(381) and await stand(60),"rise through the narrow shaft and settle on the intake sill"):return
	touch.jump(false)
	await ticks(4)
	touch.jump(true)
	if not verify(await cross("P02","d330"),"the optional branch returns to its original well"):return
	verify(host.active.controller.actor_resources.health.current == return_health, "the whole corrected return reaches P02 without another hit")

func run() -> void:
	root.add_child(host)
	await ticks(8)
	host.room_changed.connect(rebind)
	if host.active!=null: rebind("")
	await route()
	if host.active!=null: await host.active.audio_service.shutdown()
	host.free()
	await ticks(3)
	print("PLAINS P19 failures=",failures," checks=",checks)
	quit(1 if failures else 0)
