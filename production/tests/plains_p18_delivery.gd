extends "res://tests/plains_p18.gd"
## Replays the room from the native d401 checkpoint written by P21.
const PULSE := "intro_active_skill"

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or DirAccess.copy_absolute(args[0], ProjectSettings.globalize_path(slot)) != OK:
		quit(1)
		return
	await start_host()
	var ok := host.active != null and await arrival()
	if ok:
		match args[1]:
			"lock": ok = await check_roof_lock()
			"skip": ok = await claim_and_leave(false)
			"full": ok = await claim_and_leave(true)
			"reform": ok = await claim_pulse() and await practice_reform()
			_: ok = false
	if ok and args.size() >= 3:
		ok = DirAccess.copy_absolute(ProjectSettings.globalize_path(slot), args[2]) == OK
	await stop_host()
	remove_route_save()
	print("P18 DELIVERY ", args[1], " checks=", checks, " failures=", failures, " complete=", ok)
	quit(int(not ok or failures > 0))

func milestone(ok: bool, label: String) -> bool:
	print("P18_STAGE ", label, " frame=", Engine.get_process_frames())
	return check_position(ok, label)

func arrival() -> bool:
	if not milestone(host.active.room.room_id == "P18" and host.active.state.value.entry == "d401" and await stand(437), "authored d401 landing"): return false
	var state := host.active.state
	var sites := host.active.content_sites
	var diaphragm := sites.pulse_diaphragm
	if not verify(is_instance_valid(diaphragm) and diaphragm.visible, "the unclaimed diaphragm identifies the actual workbench"): return false
	if not verify(sites.hint.visible and sites.hint.text == "调律台 · 领取共鸣脉冲" and not sites.near(PULSE), "the approach identifies the workbench before the player reaches its interaction radius"): return false
	if not verify(state.has("gun") and state.has("encounter_P21_clear") and state.value.receipts.has("income:enc_P21") and not state.has(PULSE), "native reward and no unearned pulse"): return false
	return true

func check_roof_lock() -> bool:
	if not await walk(425) or not await stand(544) or not await climb_gallery(): return false
	var wallet: int = host.active.services.ledger().gold
	touch.jump(true)
	for frame in 180:
		await physics_frame
		if host.last_error == "passage_requirements_unmet": break
	touch.jump(false)
	for frame in 180:
		await physics_frame
		if not host.crossing: break
	return milestone(host.active.room.room_id == "P18" and host.last_error == "passage_requirements_unmet" and await stand(62) and not host.active.state.has(PULSE) and wallet == host.active.services.ledger().gold and "工作台领取共鸣脉冲" in host.notice.text, "the roof lock explains the missing pulse and returns to the roof")

func claim_and_leave(practice: bool) -> bool:
	if practice:
		if not milestone(await side("P21", "d401", -1) and await stand(687), "west return to cleared yard"): return false
		if not milestone(await side("P18", "d401", 1) and await stand(437), "second genuine d401 arrival"): return false
	if not await claim_pulse(): return false
	var receipt: Dictionary = host.active.state.value.receipts[PULSE].duplicate()
	if practice and not await practice_retry(): return false
	if not await climb_gallery(): return false
	if not milestone(await use_vertical_door("P09","d011") and await stand(1436), "reach P09 and stand on the entrance curb"): return false
	if not verify(host.active.state.has(PULSE) and host.active.state.value.receipts[PULSE] == receipt, "award survives the real door"): return false
	if practice:
		if not milestone(await use_vertical_door("P18","d011") and await stand(62), "reverse falls back onto the workshop roof"): return false
		return milestone(await use_vertical_door("P09","d011") and await stand(1436), "repeat the real exit for the next-room save")
	return true

func claim_pulse() -> bool:
	if not await walk(425) or not await stand(544): return false
	if not verify(not host.active.state.has(PULSE), "walking by leaves the pulse unclaimed"): return false
	if not milestone(await use_site(PULSE) and host.active.state.has(PULSE), "deliberately claim the pulse"): return false
	var acquisition := host.active.acquisition
	if not verify(acquisition.active and not host.active.content_sites.pulse_diaphragm.visible and "轻触「脉冲」" in acquisition.presentation.caption.text and "右下练习铃" in acquisition.presentation.caption.text, "the award points to the practice bell and actual touch control before movement returns"): return false
	await acquisition.finished
	if not milestone(host.active.controller.active, "movement returns after the award"): return false
	var state := host.active.state
	var receipt: Dictionary = state.value.receipts[PULSE].duplicate()
	return verify(await use_site(PULSE) and state.value.receipts[PULSE] == receipt, "workbench cannot pay or grant twice")

func practice_reform() -> bool:
	var session := host.active
	var bell: EnemyActor = session.room.enemies.test_bell
	var defeated := [-1]
	var reformed := [-1]
	bell.defeated.connect(func(_actor: EnemyActor) -> void:
		defeated[0] = Engine.get_physics_frames()
		print("P18 TARGET defeated frame=", Engine.get_process_frames()), CONNECT_ONE_SHOT)
	bell.health.changed.connect(func(result: ActorResourceResult) -> void:
		if result.operation == &"initialize": reformed[0] = Engine.get_physics_frames())
	var wallet: int = session.services.ledger().gold
	var hp := session.controller.actor_resources.health.current
	for shot in 5:
		if not await walk(710) or not await stand(647): return false
		if not await pulse(bell.motor.global_position-session.player.global_position): return false
		if defeated[0] >= 0: break
		await ticks(150)
	if not milestone(defeated[0] >= 0 and bell.health.terminal, "real shots dissolve the target"): return false
	for frame in 140:
		await physics_frame
		if not bell.health.terminal: break
	var elapsed := int(reformed[0]) - int(defeated[0])
	var expected := roundi(bell.definition.recovery_duration * Engine.physics_ticks_per_second)
	print("P18 TARGET reformed physics ticks=", elapsed, " frame=", Engine.get_process_frames())
	if not milestone(absi(elapsed-expected) <= 1 and bell.health.current == bell.health.capacity, "the target reforms at full health on its timer"): return false
	if not await walk(710) or not await stand(647): return false
	await ticks(30)
	if not await pulse(bell.motor.global_position-session.player.global_position): return false
	if not milestone(bell.health.current < bell.health.capacity, "a real shot hits the reformed target"): return false
	return verify(session.services.ledger().gold == wallet and session.controller.actor_resources.health.current == hp, "the loop changes neither wallet nor courier health")

func climb_gallery() -> bool:
	for step: Vector2 in [Vector2(476,423), Vector2(484,309), Vector2(464,193), Vector2(451,62)]:
		if not milestone(await leap(step.x,step.y), "ordinary jump to supported board"): return false
	return true

func pulse(direction: Vector2) -> bool:
	var center: Vector2 = touch.controls.right_center
	touch.finger(touch.AIM,center,true)
	touch.drag(touch.AIM,center+direction.normalized()*touch.controls.radius)
	await ticks(2)
	touch.tap(touch.controls.skill_center)
	await ticks(4)
	var charged := host.active.controller.shoot_ability.behavior().phase == &"intro_pulse"
	await ticks(53)
	touch.drag(touch.AIM,center)
	touch.lift(touch.AIM)
	return charged

func practice_retry() -> bool:
	if not milestone(await walk(710) and await stand(647), "stand in the practice lane"): return false
	var bell: EnemyActor = host.active.room.enemies.test_bell
	var damage: Array = []
	bell.health.changed.connect(func(res: ActorResourceResult):
		if res.operation == &"damage" and res.amount_applied < 0: damage.append(res.amount_applied))
	var hp := host.active.controller.actor_resources.health.current
	var wallet: int = host.active.services.ledger().gold
	if not milestone(await pulse(Vector2.UP) and damage.is_empty(), "miss in a harmless direction"): return false
	await ticks(150)
	if not await walk(710) or not await stand(647): return false
	if not milestone(await pulse(bell.motor.global_position-host.active.player.global_position) and not damage.is_empty(), "retry and hit the practice bell"): return false
	if not verify(host.active.controller.actor_resources.health.current == hp and host.active.services.ledger().gold == wallet, "practice causes no wounds or income"): return false
	await ticks(22)
	if not await walk(663) or not milestone(await leap(607,595), "climb out of the practice lane"): return false
	return await walk(552) and milestone(await leap(500,544), "return to the workshop and choose the roof route")
