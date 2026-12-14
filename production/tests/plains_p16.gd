extends SceneTree
## Start at P02's west arrival. All discovery, descent, investigations and return
## use viewport touch contacts with an unarmed character and the ordinary host.
const Touch := preload("res://tests/plains_touch_driver.gd")
const SHARD := "wr_P16_primary"
const MONEY := "coin20_P16"
var host:=FieldTerracePilot.new()
var touch:=Touch.new()
var checks:=0
var failures:=0

func _initialize() -> void:
	run.call_deferred()

func ticks(count: int) -> void:
	for _frame in count: await physics_frame

func check(value: bool, label: String) -> bool:
	checks+=1
	if not value:
		failures+=1
		printerr("FAIL P16 ",label," room=",host.active.room.room_id," body=",host.active.player.position," error=",host.last_error)
	return value

func move_to(x: float) -> bool:
	var room:=host.active
	var dir:=signf(x-room.player.position.x)
	touch.move(dir)
	for _frame in 210:
		if room!=host.active: break
		if dir*(x-room.player.position.x)<=1.0:
			touch.move(0)
			await ticks(2)
			return true
		await physics_frame
	touch.move(0)
	return check(false,"walk to x="+str(x))

func stand(y: float) -> bool:
	for _frame in 120:
		if host.active.player.is_on_floor() and absf(host.active.player.position.y-y)<2.5: return true
		await physics_frame
	return check(false,"stand at y="+str(y))

func arrive(id: String) -> bool:
	for _frame in 200:
		await physics_frame
		if host.active.room.room_id==id and not host.crossing:
			touch.move(0)
			touch.jump(false)
			return check(host.active.state.value.entry=="d009" and host.active.player.is_on_floor() and host.last_error.is_empty(),"settled transfer to "+id)
	return check(false,"reach "+id)

func use() -> void:
	touch.tap(touch.controls.interact_center)
	await ticks(5)

func room_changed(_id: String) -> void:
	touch.attach(host.active)

func leave_bank() -> bool:
	if not await move_to(703): return false
	if host.active.player.position.y > 260:
		touch.jump(true)
		if not await stand(210): return false
		touch.jump(false)
		await ticks(3)
	touch.jump(true)
	await ticks(9)
	var gate:=FixedWorldProvider.point(host.active_doc.exits.d009.spawn)
	if not await move_to(gate.x) or not await stand(gate.y): return false
	touch.jump(false)
	await ticks(3)
	touch.jump(true)
	return await arrive("P02")

func investigate() -> void:
	if not check(not host.active.state.has("gun") and not host.active.state.has("discover_p02_low_slope"),"fresh character enters from the undiscovered main road"): return
	if not await move_to(677) or not await stand(871) or not await move_to(477): return
	if not check(host.active.state.has("discover_p02_low_slope"),"reaching the grassy P02 lip discovers the way"): return
	if not await move_to(400) or not await arrive("P16"): return
	var room:=host.active
	var chest:=room.room.physical_action(MONEY)
	var box_position:=chest.position
	var shard:=FixedWorldProvider.point(host.active_doc.sites[SHARD].at)
	var ledger_gold:int=room.services.ledger().gold
	var pieces:=int(room.state.value.inventory.get("health_shard",0))
	var life:=room.controller.actor_resources.health.current
	var dressing:=room.room_dressing
	if not check(room.room.enemies.is_empty() and dressing.objects[SHARD].visible and not chest.opened(),"a quiet dry bank contains two distinct unclaimed objects"): return
	await use()
	if not check(not room.state.value.receipts.has(SHARD) and not room.state.value.receipts.has("income:"+MONEY),"interact at the mouth cannot claim either item"): return
	if not await move_to(394) or not await stand(shard.y): return
	if not await move_to(shard.x) or not await stand(shard.y): return
	if not check(room.services.ledger().gold==ledger_gold and int(room.state.value.inventory.get("health_shard",0))==pieces,"walking over both objects auto-collects neither"): return
	await use()
	if not check(room.acquisition.active and not room.controller.active and room.state.value.receipts.has(SHARD),"the committed life fragment plays the victory pose before returning control"): return
	await use()
	await room.acquisition.finished
	if not check(room.controller.active and not paused,"field controls return to the same bank after presenting HP01"): return
	if not check(int(room.state.value.inventory.health_shard)==pieces+1 and not dressing.objects[SHARD].visible and not chest.opened(),"two taps claim the life fragment once and leave the chest"): return
	if not await leave_bank(): return
	if not check(host.active.state.has("discover_p02_low_slope") and host.active.services.ledger().gold==ledger_gold,"the fragment and exploration can be carried back without the chest"): return
	if not await move_to(400) or not await arrive("P16"): return
	room=host.active
	dressing=room.room_dressing
	chest=room.room.physical_action(MONEY)
	if not check(not dressing.objects[SHARD].visible and not chest.opened() and not room.acquisition.active,"reentering restores each object's individual receipt"): return
	if not await move_to(box_position.x) or not await stand(box_position.y): return
	await use()
	if not check(chest.opened() and not room.acquisition.active and not room.services.ledger().drops.is_empty(),"the lid opens and coins enter the room before they reach the wallet"): return
	await ticks(58)
	if not await move_to(box_position.x+64) or not await move_to(box_position.x-64) or not await move_to(box_position.x): return
	await use()
	if not check(room.services.ledger().gold==ledger_gold+40 and int(room.state.value.inventory.health_shard)==pieces+1 and room.state.value.receipts.has("income:"+MONEY),"the opened chest pays exactly forty collected coins across both visits"): return
	if not await leave_bank(): return
	check(host.active.controller.actor_resources.health.current==life and host.active.state.has("discover_p02_low_slope"),"return to the P02 ledge unharmed")

func box_first() -> void:
	if not await move_to(677) or not await stand(871) or not await move_to(477): return
	if not await move_to(400) or not await arrive("P16"): return
	var room:=host.active
	var box:=room.room.physical_action(MONEY)
	var shard:=FixedWorldProvider.point(host.active_doc.sites[SHARD].at)
	var gold:int=room.services.ledger().gold
	if not await move_to(box.position.x) or not await stand(box.position.y): return
	await use()
	await ticks(58)
	if not await move_to(box.position.x+64) or not await move_to(box.position.x-64): return
	if not check(box.opened() and room.services.ledger().gold==gold+40 and not room.state.value.receipts.has(SHARD),"the box pays first and leaves the fragment below"): return
	if not await move_to(704) or not await stand(box.position.y): return
	touch.finger(touch.MOVE,touch.controls.left_center,true)
	touch.drag(touch.MOVE,touch.controls.left_center+Vector2.DOWN*touch.controls.radius)
	touch.jump(true)
	await ticks(8)
	touch.jump(false)
	touch.move(0)
	if not await stand(shard.y) or not await move_to(shard.x): return
	await use()
	if not check(room.acquisition.active and room.state.value.receipts.has(SHARD),"the timber shortcut reaches the fragment on the same visit"): return
	await room.acquisition.finished
	if not await leave_bank(): return
	check(not host.active.state.has("gun") and host.active.state.value.receipts.has(SHARD) and host.active.services.ledger().gold==gold+40,"both rewards return through the grass mouth unarmed")

func run() -> void:
	root.add_child(host)
	host.room_changed.connect(room_changed)
	host.enter_room("P02","d001")
	await ticks(8)
	touch.attach(host.active)
	await investigate()
	check(await host.active.audio_service.shutdown(),"release room sounds after the two round trips")
	host.free()
	if not failures:
		host=FieldTerracePilot.new()
		root.add_child(host)
		host.room_changed.connect(room_changed)
		host.enter_room("P02","d001")
		await ticks(8)
		touch.attach(host.active)
		await box_first()
		check(await host.active.audio_service.shutdown(),"release audio after box-first route")
		host.free()
	await process_frame
	print("PLAINS P16 failures=",failures," checks=",checks)
	quit(1 if failures else 0)
