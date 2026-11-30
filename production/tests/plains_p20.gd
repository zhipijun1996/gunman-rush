extends SceneTree
## Live d331 crossing, an optional active pickup, an ordinary jump return and a
## new host reopening the actual disk save. No collision-free movement is used.
const REWARD := "wr_TG03"
var host: WorldGameHost
var touch := preload("res://tests/plains_touch_driver.gd").new()
var slot := "user://p20_%d_%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func ticks(count: int) -> void:
	for _i in count: await physics_frame

func check(ok: bool, message: String) -> bool:
	checks+=1
	if not ok:
		failures+=1
		var pos := str(host.active.player.position) if is_instance_valid(host) and host.active!=null else "unloaded"
		printerr("FAIL P20 ",message," at ",pos)
	return ok

func start() -> void:
	var store:=PlayableWorldSave.new()
	store.configure_world(slot,false)
	host=WorldGameHost.new()
	host.storage=store
	host.room_changed.connect(attach_input)
	root.add_child(host)
	await ticks(6)

func attach_input(_room: String) -> void:
	touch.attach(host.active)

func close() -> void:
	if is_instance_valid(host.active):
		check(await host.active.audio_service.shutdown(),"release the session soundtrack")
	host.free()
	await ticks(3)

func step_to(x: float) -> bool:
	var original:=host.active
	var direction:=signf(x-original.player.position.x)
	touch.move(direction)
	for _frame in 240:
		if original!=host.active: break
		if (x-original.player.position.x)*direction<=1:
			touch.move(0)
			return true
		await physics_frame
	touch.move(0)
	return check(false,"walk to x="+str(x))

func ground(y: float) -> bool:
	for _i in 135:
		if host.active.player.is_on_floor() and absf(host.active.player.position.y-y)<2.6: return true
		await physics_frame
	return check(false,"find the tread at y="+str(y))

func climb(x: float,y: float) -> bool:
	touch.move(signf(x-host.active.player.position.x))
	touch.jump(true)
	await ticks(8)
	var reached:=await step_to(x)
	touch.jump(false)
	return reached and await ground(y)

func arrive(room: String) -> bool:
	for _i in 260:
		await physics_frame
		if not host.crossing and host.active.room.room_id==room:
			touch.move(0)
			touch.jump(false)
			return check(host.active.state.value.entry=="d331" and host.last_error.is_empty(),"cross d331 into "+room) and await ground(float(host.active_doc.exits.d331.spawn[1]))
	return check(false,"arrive in "+room+": "+host.last_error)

func descend() -> bool:
	return await step_to(120) and await arrive("P20")

func leave() -> bool:
	if not await step_to(390): return false
	touch.jump(true)
	return await arrive("P19")

func use() -> void:
	touch.tap(touch.controls.interact_center)
	await ticks(5)

func visit() -> void:
	if not check(await preload("res://tests/plains_start_input.gd").take_ground_gun(host),"collect the ordinary P01 sidearm"): return
	host.enter_room("P19","d331")
	await ticks(12)
	if not check(host.active.room.room_id=="P19" and not host.active.state.has("W"),"reach the lower canal lip pre-W"): return
	if not await descend(): return
	await use()
	if not check(not host.active.state.value.receipts.has(REWARD),"using the landing cannot claim the gear"): return
	if not await leave() or not await descend(): return
	var room:=host.active
	if not check(room.room.enemies.is_empty() and room.room_dressing.objects[REWARD].visible,"an unclaimed, visible gear awaits the second descent"): return
	var coins: int=room.services.ledger().gold
	var health:=room.controller.actor_resources.health.current
	if not await step_to(506) or not await ground(162): return
	if not await step_to(394) or not await ground(269): return
	var target:=FixedWorldProvider.point(host.active_doc.sites[REWARD].at)
	if not await step_to(target.x) or not await ground(target.y): return
	if not check(not room.state.value.receipts.has(REWARD),"standing under the broken bellows does not collect the gear"): return
	await use()
	if not check(room.acquisition.active,"touch interaction starts the shared gear ceremony"): return
	await use()
	await room.acquisition.finished
	if not check(room.state.value.gear_ids.carried==["TG03"] and room.state.value.receipts.has(REWARD) and not room.room_dressing.objects[REWARD].visible,"repeated interaction grants one TG03 and hides its collectible"): return
	if not await step_to(325) or not await climb(396,269): return
	if not await step_to(415) or not await climb(502,162): return
	if not await step_to(532) or not await climb(449,60): return
	if not await leave(): return
	check(host.active.services.ledger().gold==coins and host.active.controller.actor_resources.health.current==health,"return through d331 without harm or additional loot")

func run() -> void:
	await start()
	await visit()
	await close()
	if failures==0:
		await start()
		if check(host.active!=null and host.active.room.room_id=="P19" and host.active.state.value.entry=="d331","new host resumes at the saved canal lip") and await descend():
			check(not host.active.room_dressing.objects[REWARD].visible and host.active.state.value.gear_ids.carried==["TG03"] and host.active.state.value.inventory.time_gear==1,"the single carried gear and the empty find survive a new host and return visit")
		await close()
	for suffix in ["",".bak",".backup",".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+suffix))
	print("PLAINS P20 failures=",failures," checks=",checks)
	quit(1 if failures else 0)
