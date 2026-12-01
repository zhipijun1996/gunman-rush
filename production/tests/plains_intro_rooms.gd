extends "res://tests/v43_early_plains.gd"
## One continuous fresh save leaves home via the upper route, crosses the
## terraces into P03, and backtracks over the two actual junctions to P01.
## The mountain room itself has independent shipping-controller route tests.
class Desktop extends "res://tests/plains_touch_driver.gd":
	var room:OrdinaryRoomSession
	var held:Key=KEY_NONE

	func attach(session: OrdinaryRoomSession) -> void:
		super(session)
		room=session
		held=KEY_NONE
		controls.set_enabled(false)

	func key(code:Key,down:bool) -> void:
		var event:=InputEventKey.new()
		event.keycode=code
		event.physical_keycode=code
		event.pressed=down
		viewport.push_input(event,true)

	func move(axis:float) -> void:
		var next:Key=KEY_D if axis>0 else (KEY_A if axis<0 else KEY_NONE)
		if next==held: return
		if held!=KEY_NONE: key(held,false)
		held=next
		if held!=KEY_NONE:key(held,true)

	func jump(down:bool) -> void:
		key(KEY_SPACE,down)

	func mouse(point:Vector2, down:bool) -> void:
		var event:=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.position=point
		event.global_position=point
		event.pressed=down
		viewport.push_input(event,true)

	func finger(index:int,point:Vector2,down:bool) -> void:
		mouse(point,down)
		if down: contacts[index]=point
		else: contacts.erase(index)

	func tap(_point:Vector2) -> void:
		key(KEY_W,true)
		key(KEY_W,false)

	func fire(direction:Vector2) -> void:
		var aim:=direction.normalized()
		var visual:=room.player.get_node("CourierVisual") as CourierVisual
		var target:=room.player.get_canvas_transform()*(visual.muzzle_position(aim)+aim*160)
		mouse(target,true)
		mouse(target,false)

func walk_back_over_fields() -> bool:
	var session:=host.active
	var axis:=-1
	touch.move(axis)
	for i in 380:
		await physics_frame
		if session.player.position.x<1755: break
		if session.player.is_on_wall() and session.player.is_on_floor():
			touch.jump(false)
			touch.jump(true)
	touch.move(0)
	touch.jump(false)
	if not await walk_to(1749) or not await land(635): return false
	var ferry:WorldMovingPlatform=session.room.element_runtime.nodes.gauge_walk
	# A fresh attempt returns the ferry to the far bank. The broad lower
	# terraces provide a visible route back without an edge-perfect jump.
	if not check(is_zero_approx(ferry.cart_distance),"re-entered handcar is moored on the west"): return false
	if not await walk_to(1720) or not await land(759): return false
	if not await walk_to(1665) or not await land(813): return false
	await wait_ticks(16)
	if not destination_in_view(Vector2(1406,917),"the opposite landing from the lower east bank"): return false
	if not await vault(1406,899,Vector2(1,.55),11): return false
	if not check(is_zero_approx(ferry.cart_distance) and not ferry.carries_player(),"land on the western channel steps while the ferry stays untouched"): return false
	for tread:Vector2 in [Vector2(1341,837),Vector2(1278,757)]:
		if not await bankside_jump(tread.x,tread.y): return false
	if not await walk_to(1262.5) or not await vault(1226,657) or not await walk_to(820): return false
	if not await vault(500,677.7655,Vector2(1,.55),11): return false
	if not await walk_to(48): return false
	return await side("P01","d001",-1) and await land(918)

func run() -> void:
	var mobile:bool="--touch" in OS.get_cmdline_user_args()
	if not mobile: touch=Desktop.new()
	if not await start_title(): quit(1);return
	if await collect_weapon():
		var first_cycle:=int(host.active.state.value.cycle)
		await first(true,false,mobile)
		if not failed: await field()
		if not failed:
			check(await walk_back_over_fields(),"physically return to the meadow from P03")
		if not failed:
			check(await walk_to(host.active.player.position.x-46),"move freely after the final room handoff")
			check(host.active.controller.router.current_device==(&"touch" if mobile else &"keyboard_mouse"),"traversal uses requested input adapter")
			check(host.active.room.room_id=="P01" and host.active.state.value.cycle==first_cycle and host.active.state.has("gun") and host.active.room.physical_action("p01_loft_coin_chest").opened(),"same living player, weapon and opened chest after both round trips")
	check(await preload("res://tests/world_audio_cleanup.gd").drain(shell),"retire room audio")
	shell.queue_free()
	await process_frame
	await process_frame
	print("PLAINS INTRO failures=",int(failed))
	quit(1 if failed else 0)
