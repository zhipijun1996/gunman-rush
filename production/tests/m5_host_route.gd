extends "res://tests/plains_p07.gd"
## Reuse the title, gun, two-wave fight, d007 return and Continue tests. The
## only approach fixture skips P01–P05 up to the southern side of d005.
var previous_room: WeakRef

func result_label() -> String:
	return "M5 HOST ROUTE"

func verify_visit(id: String) -> bool:
	var s := host.active
	if not check(s.room.room_id == id and host.game_hud.session == s and host.game_hud.visible and t.controls == s.touch_controls, id + " binds the ordinary HUD and touch controls"): return false
	if previous_room and not check(previous_room.get_ref() == null, "prior session released"): return false
	previous_room = weakref(s)
	var expected: Array = []
	if id == "P06": expected = ["Plains06","PlainsSound"]
	if id == "P07": expected = ["Plains07","PlainsSound","Carrier7","Flock7","Framing7","Slate7"]
	var count := 0
	for child: Node in s.get_children():
		if child.get_script() and child.get_script().resource_path.begins_with("res://rooms/plains/"):
			if child.name not in expected: return check(false, "unexpected room attachment " + child.name)
			count += 1
	return check(count == expected.size(), "one instance of each room attachment")

func cross(id: String, axis: float, door: String) -> bool:
	return await super.cross(id,axis,door) and verify_visit(id)

func enter_mill() -> bool:
	t.jump(true)
	return check(await cross("P06",0,"d005") and await land(1656), "jump north from P05")

func start_at_p06() -> bool:
	host.enter_room("P05","d005")
	await ticks(12)
	t.attach(host.active)
	if not check(await land(124) and verify_visit("P05"), "supported P05 departure"): return false
	if not await enter_mill(): return false
	if not check(await walk(845) and await land(1656), "line up on the grate"): return false
	t.finger(t.MOVE,t.controls.left_center,true)
	t.drag(t.MOVE,t.controls.left_center+Vector2.DOWN*t.controls.radius)
	t.jump(true)
	for i in 200:
		await physics_frame
		if host.active.room.room_id == "P05" and not host.crossing: break
	t.attach(host.active)
	if not check(not host.crossing and host.last_error.is_empty() and host.active.state.value.entry == "d005" and await land(124) and verify_visit("P05"), "drop south across d005"): return false
	if not check(await walk(898) and await enter_mill(), "return to the mill"): return false
	if not check(await through_mill(), "cross P06 with starter recoil"): return false
	if not await enter_vestibule(): return false
	if not check(await walk(140) and await cross("P06",-1,"d006") and await land(852), "back out of the vestibule"): return false
	return await enter_vestibule()

func arc(hold: int, aim: Vector2, duration: int) -> void:
	t.jump(true)
	await ticks(hold)
	t.jump(false)
	if aim != Vector2.ZERO: t.fire(aim)
	await ticks(duration)

func grounded() -> bool:
	for i in 120:
		await physics_frame
		if host.active.player.is_on_floor(): return true
	return false

func through_mill() -> bool:
	t.move(1)
	await ticks(6)
	await arc(4,Vector2.LEFT,24)
	await arc(4,Vector2.LEFT,22)
	await arc(14,Vector2(-1,.34),20)
	if not await grounded() or not await walk(1670): return false
	t.move(1)
	await arc(8,Vector2.LEFT,23)
	await arc(23,Vector2.ZERO,0)
	if not await grounded(): return false
	await ticks(2)
	await arc(11,Vector2(-1,.46),20)
	if not await grounded() or not await walk(2335): return false
	t.move(1)
	await arc(14,Vector2(-1,.90),20)
	if not await grounded(): return false
	await ticks(1)
	await arc(14,Vector2(-1,.89),17)
	if not await grounded(): return false
	await arc(3,Vector2.LEFT,5)
	return host.active.room.room_id == "P06" and host.active.player.position.x > 2480

func play() -> void:
	await super.play()
	if failures: return
	t.attach(host.active)
	check(verify_visit("P07") and host.active.state.value.entry == "d007","continue at the original eastern gate")
