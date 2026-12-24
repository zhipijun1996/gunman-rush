extends SceneTree
## Positioning probes. The stage, physical crossings, input, grants and slot
## are real. Use the continuous replay to assess the complete route.
const Stage = preload("res://game/room_play/stage/host.gd")
const Replay = preload("res://game/room_play/replay.gd")
const MONEY := "coin20_P16"
const SHARD := "wr_P16_primary"
const FOUND := "discover_p02_low_slope"
var host: Stage
var slots := {}
var failures := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool,label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label," ",host.active.room.room_id," ",host.active.player.position," ",host.last_error)
	return ok

func frames(n: int) -> void:
	for _i in n: await physics_frame

func close() -> void:
	if host:
		await host.active.audio_service.shutdown()
		host.free()
		await physics_frame

func open(name: String) -> void:
	await close()
	host = Stage.new()
	host.scripted = true
	host.start_room = "P16"
	if not slots.has(name): slots[name] = "well_%s_%d_%d"%[name,OS.get_process_id(),Time.get_ticks_usec()]
	host.slot = slots[name]
	root.add_child(host)
	if not host.active:
		push_error("Failed to open well: "+host.last_error)
		quit(1)
		return
	await frames(6)

func drive(commands: Array) -> void:
	var replay := Replay.new()
	replay.commands = commands
	while replay.segment < commands.size()-1 or replay.remaining:
		replay.drive(host.active.controller.router,host.active.controller.active and not paused)
		await physics_frame

func cross(up: bool,x: float) -> bool:
	var dest := "P02" if up else "P16"
	var s := host.active
	s.player.reset_at(Vector2(x,115 if up else 1248))
	if up:
		await drive([[4,""],[8,"J"],[1,"F"]])
	for _i in 130:
		await physics_frame
		if not host.crossing and (host.active.room.room_id == dest or host.last_error): break
	var trace := host.entry_trace
	var end := host.active.player.position
	print("d009 ",x," -> ",dest," ",trace.front() if trace else null," -> ",end," frames=",trace.size()," flags=",host.active.state.value.flags)
	return check(host.active.room.room_id == dest and not host.crossing and not host.last_error and
		host.active.player.grounded_contact() and host.active.state.value.entry == "d009" and
		trace.size()>2 and absf(trace.front().x-x-(-425 if up else 425))<.1 and
		trace.back().distance_to(end)<1 and absf(end.y-(1248 if up else 115))<1,"stable d009")

func seams() -> void:
	await open("seam")
	check(not host.active.state.has(FOUND),"no discovery on entry")
	await drive([[1,"E"],[2,""]])
	check(not host.active.state.value.receipts.has(SHARD) and not host.active.room.physical_action(MONEY).opened(),"mouth interaction")
	for x in [825,789.2,860.8]:
		if not await cross(true,x) or not await cross(false,x-425): return
	check(host.active.state.has(FOUND),"discovery on approach")
	for x in [766,886]:
		host.active.player.reset_at(Vector2(x,115))
		await drive([[4,""],[8,"J"],[48,"F"]])
		check(host.active.room.room_id=="P16" and host.active.player.grounded_contact(),"blocked by shoulder")

func orbit() -> void:
	await open("ride")
	var s := host.active
	var wheel: WorldOrbitDrive = s.room.element_runtime.nodes["wheel/drive"]
	var deck := wheel.carriers[0]
	s.player.reset_at(deck.position+Vector2.UP*28)
	await frames(8)
	var clock := wheel.motion_clock
	print("ride ",s.player.position," ",deck.position," clock=",clock)
	await frames(720)
	print("ride ",s.player.position," ",deck.position," clock=",wheel.motion_clock)
	check(absf(wheel.motion_clock-clock-12)<.02 and deck.carries_player(),"full orbit")

func run() -> void:
	await seams()
	await orbit()
	await rewards(true)
	await rewards(false)
	await close()
	for slot: String in slots.values():
		for suffix in ["",".backup",".tmp"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://plains_m13_%s.json%s"%[slot,suffix]))
	print("P16 checks=",checks," failures=",failures)
	quit(1 if failures else 0)

func balance() -> void:
	var ledger := host.active.services.ledger()
	var pending := 0
	for unit: Dictionary in ledger.drops.values():
		check(unit.source == "chest:P16/coin20_P16" and int(unit.amount) in [1,5],"coin identity and denomination")
		pending += int(unit.amount)
	print("P16 wallet=",ledger.gold," outstanding=",pending," units=",ledger.drops.size()," shard=",host.active.state.value.inventory.get("health_shard",0))
	check(ledger.gold+pending == 40,"all forty accounted for")

func stand(at: Vector2) -> void:
	host.active.player.reset_at(at)
	await frames(5)
	check(host.active.player.grounded_contact() and host.active.player.position.distance_to(at)<1,"stand at "+str(at))

func shard() -> void:
	var s := host.active
	await stand(Vector2(238,432))
	s.state.storage.blocked = true
	await drive([[3,"E"]])
	check(s.room_dressing.objects[SHARD].visible and not s.acquisition.active and not s.state.value.receipts.has(SHARD) and not s.state.value.inventory.get("health_shard",0),"shard refused")
	s.state.storage.blocked = false
	await drive([[3,"E"]])
	check(not s.room_dressing.objects[SHARD].visible and s.acquisition.active and s.state.value.receipts.has(SHARD) and s.state.value.inventory.health_shard==1,"shard committed before reveal")
	if s.acquisition.active: await s.acquisition.finished
	await drive([[3,"E"]])
	check(s.controller.active and not s.acquisition.active and s.state.value.inventory.health_shard==1,"one shard")

func chest() -> void:
	var s := host.active
	var box := s.room.physical_action(MONEY) as WorldCoinChest
	await stand(Vector2(1140,412))
	s.state.storage.blocked = true
	await drive([[3,"E"]])
	check(not box.opened() and not s.services.ledger().gold and s.services.ledger().drops.is_empty(),"chest refused")
	s.state.storage.blocked = false
	await drive([[3,"E"]])
	check(box.opened() and not s.services.ledger().gold and s.services.ledger().drops.size()==12,"chest issued")
	balance()
	s.state.storage.blocked = true
	await frames(115)
	var ready := false
	for id in s.services.ledger().drops:
		if s.room.loot.can_collect(id): ready = true
	check(ready and not s.services.ledger().gold and s.services.ledger().drops.size()==12,"pickup refused")
	s.state.storage.blocked = false
	await frames(4)
	balance()
	check(s.services.ledger().gold>0 and s.services.ledger().gold<40,"partial purse")

func gather() -> void:
	var s := host.active
	await stand(Vector2(1140,412))
	await drive([[15,"L"],[31,"R"],[16,"L"],[3,"E"]])
	balance()
	for unit in s.room.loot.pickups:
		if not unit.claimed: print("remaining ",unit.position)
	check(s.services.ledger().gold==40 and s.services.ledger().drops.is_empty(),"completed purse")

func rewards(first: bool) -> void:
	var slot := "shard" if first else "chest"
	await open(slot)
	if first: await shard()
	else: await chest()
	var units: Array = host.active.services.ledger().drops.keys()
	units.sort()
	if not await cross(true,825): return
	var original := WorldRoomDocument.read("res://rooms/world/P16.json")
	var stale := host.active.state.candidate()
	stale.visited_states.P16.content_version = WorldRoomDocument.save_identity(original,host.catalog.bundle_sha256)
	check(host._check_saved_rooms(stale)=="room_content_save_version_mismatch","stale cached variant")
	await open(slot)
	if not check(host.active.room.room_id=="P02","resume outside") or not await cross(false,400): return
	var restored: Array = host.active.services.ledger().drops.keys()
	restored.sort()
	check(units==restored and host.active.room.physical_action(MONEY).opened()!=first and host.active.room_dressing.objects[SHARD].visible!=first,"independent claims restored")
	if first: await chest()
	await gather()
	if not first: await shard()
	if not await cross(true,825) or not await cross(false,400): return
	await open(slot)
	var s := host.active
	check(s.room.room_id=="P16" and not s.room_dressing.objects[SHARD].visible and s.room.physical_action(MONEY).opened() and s.state.value.inventory.health_shard==1 and s.services.ledger().gold==40,"both restored")
	stale = s.state.candidate()
	stale.content_version = WorldRoomDocument.save_identity(original,host.catalog.bundle_sha256)
	check(host._check_saved_rooms(stale)=="room_content_save_version_mismatch","stale current variant")
