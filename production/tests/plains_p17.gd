extends SceneTree
## P04's return sill is the known west approach. All subsequent motion, including
## both crossings and the missed high line, uses the ordinary player controller.
const EQUIPMENT := "wr_P17_primary"
const CASH := "scatter22_P17"
var host := FieldTerracePilot.new()
var failures := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func tick(count := 1) -> void:
	for _frame in count: await physics_frame

func check(ok: bool, message: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL P17 ",message," at ",host.active.room.room_id," ",host.active.player.position," ",host.last_error)
	return ok

func walk(x: float) -> bool:
	var session := host.active
	var side := signf(x-session.player.position.x)
	session.controller.router.set_move_axis(side)
	for _frame in 220:
		if host.active!=session: break
		if (x-session.player.position.x)*side<=1:
			session.controller.router.set_move_axis(0)
			return true
		await tick()
	session.controller.router.set_move_axis(0)
	return check(false,"walk to "+str(x))

func stand(y: float) -> bool:
	for _frame in 120:
		if host.active.player.is_on_floor() and absf(host.active.player.position.y-y)<2.5: return true
		await tick()
	return check(false,"stand at "+str(y))

func leap(x: float,y: float) -> bool:
	var input := host.active.controller.router
	input.request_action(&"jump")
	var reached := await walk(x)
	var landed := reached and await stand(y)
	input.request_action(&"jump_release")
	await tick(3)
	return landed

func arrive(id: String) -> bool:
	for _frame in 240:
		await tick()
		if host.active.room.room_id==id and not host.crossing:
			await tick(3)
			return check(host.active.player.is_on_floor() and host.active.state.value.entry=="d010" and host.last_error.is_empty(),"settle through d010 in "+id)
	return check(false,"cross into "+id)

func use() -> void:
	host.active.controller.router.request_action(&"interact")
	await tick(6)

func return_to_shaft() -> bool:
	if not await walk(1153) or not await leap(1006,298): return false
	if not await walk(881) or not await stand(373): return false
	if not await walk(855) or not await leap(805,257): return false
	if not await walk(743) or not await leap(693,195): return false
	if not await walk(654) or not await leap(592,128): return false
	if not await walk(559) or not await leap(497,60): return false
	host.active.controller.router.request_action(&"jump")
	return await arrive("P04")

func tour() -> void:
	host.enter_room("P04","d004")
	if not await walk(480) or not await walk(1140) or not await stand(774): return
	if not await walk(1070) or not await stand(858): return
	if not await walk(990) or not await stand(940): return
	if not await walk(907) or not await stand(1030): return
	if not await walk(920) or not await walk(980) or not await stand(1124): return
	if not await walk(898) or not await stand(1176) or not await walk(928) or not await stand(1247): return
	if not check(host.active.state.has("discover_p04_old_road_niche"),"observe the grass bank on the way to the passage"): return
	if not await stand(1247) or not await walk(1000) or not await arrive("P17"): return
	var room := host.active
	var gold: int = room.services.ledger().gold
	var hp := room.controller.actor_resources.health.current
	var mark: Node2D = room.content_sites.markers[EQUIPMENT]
	var chest := room.room.physical_action(CASH)
	await use()
	if not check(mark.visible and not chest.opened() and room.room.enemies.is_empty() and not room.state.has("W") and not room.services.ledger().owned.has("G02"),"fresh quiet entrance cannot collect either object through the ground"): return
	# Decline the shortcut over the old pier. Walk off the bank into the safe
	# scour, as a missed transfer would, and inspect the separate scattered coins.
	if not await walk(900) or not await stand(373): return
	if not check(hp==room.controller.actor_resources.health.current and room.services.ledger().gold==gold,"the exposed silt catches a missed crossing without damage or an automatic coin pickup"): return
	await use()
	if not check(chest.opened() and not room.services.ledger().drops.is_empty(),"opening releases physical coins onto the silt"): return
	await tick(60)
	if not await walk(931) or not await walk(845) or not await walk(900): return
	await use()
	if not check(room.services.ledger().gold==gold+7 and chest.opened() and room.state.value.receipts.has("income:"+CASH) and mark.visible,"two presses claim the seven coins once and leave the traveller's equipment"): return
	if not await walk(922) or not await stand(373) or not await leap(999,298): return
	if not await leap(1164,264) or not await walk(1200): return
	if not check(mark.visible and not room.state.value.receipts.has(EQUIPMENT),"reaching the settled shelf does not grant its equipment"): return
	await use()
	if not check(not mark.visible and room.state.value.receipts.has(EQUIPMENT) and room.services.ledger().owned.get("G02",0)==1,"voluntary interaction grants one formal G02"): return
	if not check(room.acquisition.active,"taking G02 starts the shared ceremony"): return
	await room.acquisition.finished
	if not await return_to_shaft(): return
	if not check(host.active.controller.actor_resources.health.current==hp and host.active.services.ledger().gold==gold+7 and host.active.services.ledger().owned.get("G02",0)==1,"carry both independent receipts to the P04 road with original health"): return
	if not await walk(1000) or not await arrive("P17"): return
	check(host.active.room.physical_action(CASH).opened() and not host.active.content_sites.markers[EQUIPMENT].visible,"the same doorway restores both claimed sites on a return visit")

func run() -> void:
	root.add_child(host)
	await tick(5)
	await tour()
	check(await host.active.audio_service.shutdown(),"release room sounds")
	host.free()
	await process_frame
	print("PLAINS P17 failures=",failures," checks=",checks)
	quit(1 if failures else 0)
