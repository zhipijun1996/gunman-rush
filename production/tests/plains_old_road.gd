extends SceneTree
## The existing intro suite reaches P03's upper road. Start at that receiving
## apron with a genuinely collected P01 sidearm, then cross every P04 door on foot.
const HOST := preload("res://tests/plains_test_host.tscn")
const DISCOVERY := "discover_p04_old_road_niche"
var host: WorldGameHost
var slot_path: String="user://old_road_%d_%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]
var checks := 0
var failures := 0
var shots := 0

func _initialize() -> void:
	run.call_deferred()

func tick(frames := 1) -> void:
	for i in frames: await physics_frame

func check(ok: bool, detail: String) -> bool:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL old road ",detail,"; ",host.active.room.room_id if host.active!=null else "unopened"," ",host.active.player.position if host.active!=null else Vector2.ZERO," ",host.last_error)
	return ok

func move(to: float) -> bool:
	var room:=host.active
	var side:=signf(to-room.player.position.x)
	room.controller.router.set_move_axis(side)
	for i in 360:
		if room!=host.active: return false
		if (to-room.player.position.x)*side<=1:
			room.controller.router.set_move_axis(0)
			return true
		await tick()
	room.controller.router.set_move_axis(0)
	return false

func ground(y: float) -> bool:
	for i in 95:
		if host.active.player.is_on_floor() and absf(host.active.player.position.y-y)<2: return true
		await tick()
	return false

func jump(to: float, y: float) -> bool:
	var r:=host.active.controller.router
	r.request_action(&"jump")
	var moved:=await move(to)
	var settled:=moved and await ground(y)
	r.request_action(&"jump_release")
	await tick(2)
	return settled

func through(id: String, side: float, edge: String) -> bool:
	var room:=host.active
	room.controller.router.set_move_axis(side)
	for i in 480:
		await tick()
		if host.active!=room and not host.crossing:
			host.active.controller.router.set_move_axis(0)
			await tick(3)
			return host.active.room.room_id==id and host.active.state.value.entry==edge and host.active.player.is_on_floor() and host.last_error.is_empty()
	room.controller.router.set_move_axis(0)
	return false

func use() -> void:
	host.active.controller.router.request_action(&"interact")
	await tick(5)

func cover_level(at: Vector2, id: String="awning_screen") -> float:
	var cover: WorldForegroundCover=host.active.room.element_runtime.nodes[id]
	for tile: Dictionary in cover.chunks.values():
		var area: Rect2=tile.area
		if not area.has_point(at): continue
		var size: Vector2i=tile.image.get_size()
		var pixel:=Vector2i((at-area.position)/area.size*Vector2(size))
		return tile.levels[pixel.y*size.x+pixel.x]
	return 0.0

func saved_host() -> WorldGameHost:
	var slot:=PlayableWorldSave.new()
	slot.configure_world(slot_path,false)
	var world:=WorldGameHost.new()
	world.storage=slot
	return world

func enter_from_valley(use_disk := false) -> bool:
	host=saved_host() if use_disk else HOST.instantiate()
	root.add_child(host)
	if not check(host.active!=null and await preload("res://tests/plains_start_input.gd").take_ground_gun(host),"collect the P01 sidearm before starting at the already tested P03 upper road"): return false
	host.enter_room("P03","d003")
	await tick(12)
	if not check(host.active.room.room_id=="P03" and host.active.state.has("gun") and not host.active.state.has("W"),"pre-wall-jump equipment on the upper valley apron"): return false
	if not check(await through("P04",-1,"d003"),"walk west across d003 from P03 to the real old road"): return false
	return check(not host.active_doc.has("reception") and not host.active.state.has(DISCOVERY),"the ordinary P04 road opens with the culvert undiscovered")

func clear_enemy(enemy: EnemyActor) -> bool:
	for attempt in 10:
		if enemy.health.terminal: return true
		host.active.controller.router.request_action(&"shoot_release",host.active.player.position.direction_to(enemy.motor.position))
		await tick(28)
	return enemy.health.terminal

func campaign() -> void:
	if not await enter_from_valley(true): return
	var room:=host.active
	var hp:=room.controller.actor_resources.health.current
	var grub: EnemyActor=room.room.enemies.road_grub
	var scout: EnemyActor=room.room.enemies.bridge_scout
	room.controller.shoot_ability.shot_fired.connect(func(_aim: Vector2,_packet:int): shots+=1)
	if not check(await move(1722) and await ground(507),"walk up from the east apron onto the patrol road"): return
	if not check(await clear_enemy(grub) and shots>0,"real sidearm fire defeats the approaching patrol"): return
	if not check(await move(1460) and await clear_enemy(scout),"shoot the charging scout from the broad retreating road"): return
	if not check(await move(1384) and await ground(507),"stand on the road directly below the rail glint"): return
	await use()
	if not check(not room.state.value.gear_ids.carried.has("TG01") and not room.state.has(DISCOVERY),"neither reward nor passage triggers beneath the rail"): return
	if not check(await jump(1384,419),"jump to the independent rail ledge"): return
	await use()
	await use()
	if not check(room.state.value.gear_ids.carried.count("TG01")==1 and not room.state.has(DISCOVERY),"the railing grants one gear without revealing the cellar"): return
	if not check(await move(1115) and await ground(507) and await jump(998,407),"head west and take the upper bridge at its eastern lip"): return
	if not check(await move(876) and await ground(407),"observe the awning from the bridge deck"): return
	await tick(24)
	if not check(cover_level(Vector2(876,445))<.05 and cover_level(Vector2(820,457),"stair_cutaway")<.05 and not room.state.has(DISCOVERY),"walking above leaves the cloth over the lower stone tread closed"): return
	if not check(await move(468) and await ground(407),"cross above the hidden awning without discovering it"): return
	if not check(not room.state.has(DISCOVERY) and await jump(365,332) and await move(293) and await jump(195,255),"the open western road climbs to the main exit before any secret"): return
	if not check(await through("P05",-1,"d004") and await through("P04",1,"d004"),"enter the P05 forest approach and return through the same d004 apron"): return
	room=host.active
	if not check(await move(1100) and await ground(507),"return over the bridge then step off its east end onto the low road"): return
	if not check(await move(980) and not room.state.has(DISCOVERY),"the shadowed road mouth alone keeps the niche off the map"): return
	if not check(await move(876) and await ground(507),"follow the awning marks inside the real lower corridor"): return
	await tick(24)
	if not check(cover_level(Vector2(876,510))>.9,"approaching the drag marks visibly opens the cloth over the stone tread"): return
	if not check(room.state.has(DISCOVERY) and not room.state.value.receipts.has("wr_P17_primary"),"the local approach discovers the cellar before crossing or collecting its equipment"): return
	if not check(await move(656) and await ground(717),"descend the continuous stone treads to the lower opening"): return
	if not check(await move(602) and await through("P17",0,"d010"),"step out of the lower opening and settle inside the P17 niche"): return
	if not check(await move(108) and await ground(111) and not host.active.services.ledger().owned.has("G02"),"follow the short cellar ramp to the independent equipment"): return
	await use()
	if not check(host.active.services.ledger().owned.has("G02"),"active interaction grants the real P17 equipment"): return
	host.active.content_sites.menu.close()
	if not check(await move(197),"return part way up the cellar slope under the vault"): return
	host.active.controller.router.request_action(&"jump")
	await tick(70)
	host.active.controller.router.request_action(&"jump_release")
	if not check(host.active.room.room_id=="P17" and host.active.player.is_on_floor(),"a vault beside the actual shaft catches an off-axis jump inside P17"): return
	for x: int in [310,267]:
		if not check(await move(x) and await ground(60),"stand inside the open cellar throat near its edge"): return
		host.active.controller.router.request_action(&"jump")
		if not check(await through("P04",0,"d010") and await ground(717),"the upward entry from either edge of the shaft settles on the actual return sill"): return
		await tick(20)
		if not check(cover_level(Vector2(662,735),"stair_cutaway")>.9,"the cutaway reveals solid footing after returning from below"): return
		if x==310 and not check(await move(601) and await through("P17",0,"d010"),"step down again before testing the other edge of the throat"): return
	if not check(await jump(714,643) and await jump(774,575) and await jump(850,507),"ordinary jumps climb all three stone treads out of the discovered passage"): return
	if not check(await through("P03",1,"d003"),"return east to the valley through the original door"): return
	check(host.active.state.value.gear_ids.carried.count("TG01")==1 and host.active.services.ledger().owned.has("G02") and host.active.state.has(DISCOVERY) and host.active.controller.actor_resources.health.current==hp,"the round trip retains the gear, equipment, discovery and original health")

func reload_journey() -> void:
	host.free()
	await tick(4)
	host=saved_host()
	root.add_child(host)
	await tick(15)
	if not check(host.active!=null and host.active.room.room_id=="P03" and host.active.state.has(DISCOVERY) and host.active.state.value.gear_ids.carried==["TG01"] and host.active.services.ledger().owned.has("G02"),"a new shipping host reloads the recorded discovery and both independent pickups from disk"): return
	if not check(await through("P04",-1,"d003"),"the resumed return passage to P04 is still traversable"): return
	check(host.active.state.has(DISCOVERY) and cover_level(Vector2(876,510))<.05,"from the far road the fabric closes again while the recorded map discovery remains")

func armed_detour() -> void:
	if not await enter_from_valley(): return
	var room:=host.active
	var grub: EnemyActor=room.room.enemies.road_grub
	var scout: EnemyActor=room.room.enemies.bridge_scout
	var hp:=room.controller.actor_resources.health.current
	var router:=room.controller.router
	router.set_move_axis(-1)
	for i in 180:
		await tick()
		if room.player.is_on_floor() and room.player.position.x-grub.motor.position.x<=135: break
	var start:=room.player.position
	if not check(start.x>grub.motor.position.x and room.player.is_on_floor(),"start the alternate approach east of a living patrol"): return
	router.request_action(&"jump")
	await tick(7)
	var fired: Array[Vector2]=[]
	room.controller.shoot_ability.shot_fired.connect(func(aim: Vector2,_packet: int): fired.append(aim))
	router.request_action(&"shoot_release",Vector2(1,.5).normalized())
	var crossed_over:=false
	var min_previous:=room.player.position.x-grub.motor.position.x
	for frame in 110:
		await tick()
		var separation:=room.player.position.x-grub.motor.position.x
		if min_previous>0 and separation<=0 and room.player.position.y<grub.motor.position.y-44:
			crossed_over=true
		min_previous=separation
		if frame>5 and room.player.is_on_floor(): break
	router.request_action(&"jump_release")
	router.set_move_axis(0)
	if not check(crossed_over and fired.size()==1 and room.player.is_on_floor() and not grub.health.terminal and room.controller.actor_resources.health.current==hp,"a backward shot clears the living patrol overhead, then lands unharmed on the western stretch"): return
	if not check(not scout.health.terminal and not room.state.has(DISCOVERY) and not room.state.value.gear_ids.carried.has("TG01"),"the eastern encounter requires neither kill receipts nor a collectible to advance"): return

func run() -> void:
	await campaign()
	if failures==0: await reload_journey()
	if failures==0:
		host.free()
		await tick(4)
		await armed_detour()
	if host!=null:
		host.free()
		await tick(3)
	for suffix in ["",".bak",".backup",".tmp"]:
		if FileAccess.file_exists(slot_path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(slot_path+suffix))
	print("PLAINS OLD ROAD failures=",failures," checks=",checks)
	quit(1 if failures else 0)
