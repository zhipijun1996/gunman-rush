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
var retired_audio: Array[WeakRef]=[]

func _initialize() -> void:
	run.call_deferred()

func tick(frames := 1) -> void:
	for i in frames: await physics_frame

func check(ok: bool, detail: String) -> bool:
	checks+=1
	if not ok:
		failures+=1
		var where: String=("%s %s %s" % [host.active.room.room_id, host.active.player.position, host.last_error]) if is_instance_valid(host) and host.active!=null else "world closed"
		printerr("FAIL old road ",detail,"; ",where)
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

func grass_exposes(mark: Vector2) -> bool:
	var cover: WorldForegroundCover=host.active.room.element_runtime.nodes.grass_screen
	for tile: Dictionary in cover.chunks.values():
		var area: Rect2=tile.area
		if not area.has_point(mark): continue
		var size: Vector2i=tile.image.get_size()
		var pixel:=Vector2i((mark-area.position)/area.size*Vector2(size))
		return tile.levels[pixel.y*size.x+pixel.x]>.9
	return false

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

func turnback_scaffold() -> bool:
	var room:=host.active
	var r:=room.controller.router
	if not check(await move(1384) and await ground(507),"stand below the scaffold with no reward in reach"): return false
	await tick(72)
	var gear: WorldSpriteAnimation=room.room_dressing.objects["wr_TG01"].get_child(0)
	var view:=room.get_viewport_rect().grow(-16)
	if not check(view.encloses(gear.get_global_transform_with_canvas()*gear.get_rect()) and view.encloses(room.player.get_canvas_transform()*Rect2(room.player.position-Vector2(12,18),Vector2(24,36))),"from the road the normal player camera shows the glint and the grounded hero together"): return false
	await use()
	if not check(not room.state.value.gear_ids.carried.has("TG01") and await jump(1384,438),"an ordinary jump mounts the lower runway, leaving the gear up on the high beam"): return false
	r.request_action(&"jump")
	await tick(22)
	r.request_action(&"shoot_release",Vector2.DOWN)
	await tick(85)
	r.request_action(&"jump_release")
	await use()
	if not check(await ground(438) and not room.state.value.gear_ids.carried.has("TG01"),"even a late maximum-height vertical shot from directly underneath cannot take the high gear through the beam"): return false
	if not check(await move(1342),"approach the broken west end"): return false
	r.set_move_axis(-1)
	r.request_action(&"jump")
	if not check(await move(1178),"attempt the western catch with a plain jump"): return false
	r.request_action(&"jump_release")
	if not check(await ground(507) and not room.state.value.gear_ids.carried.has("TG01"),"an ordinary jump misses the catch and lands on the patrol road"): return false
	if not check(await move(1360) and await jump(1360,438),"recover from the miss and remount the same low beam"): return false
	if not check(await move(1342),"face the opposite broken beam from the run-up"): return false
	var fired_before:=shots
	r.set_move_axis(-1)
	r.request_action(&"jump")
	await tick(14)
	r.request_action(&"shoot_release",Vector2(.52,1).normalized())
	if not check(await move(1192) and await ground(227) and shots==fired_before+1,"the diagonal recoil crosses west and the player catches the intermediate beam"): return false
	r.request_action(&"jump_release")
	await tick(3)
	if not check(await move(1226) and await jump(1377,114),"reverse east and jump from the caught beam to the high gear perch"): return false
	var court:=KinematicCollision2D.new()
	if not check(room.player.test_move(room.player.global_transform,Vector2.RIGHT*450,court) and court.get_normal().dot(Vector2.LEFT)>.99 and absf(court.get_position().x-1470)<1,"the high relic beam meets the solid west face of the deep court"): return false
	await use()
	await use()
	return check(room.state.value.gear_ids.carried.count("TG01")==1 and not room.state.has(DISCOVERY),"the perch awards the gear once, independently of the low passage")

func campaign() -> void:
	if not await enter_from_valley(true): return
	var room:=host.active
	var hp:=room.controller.actor_resources.health.current
	var grub: EnemyActor=room.room.enemies.road_grub
	var scout: EnemyActor=room.room.enemies.bridge_scout
	room.controller.shoot_ability.shot_fired.connect(func(_aim: Vector2,_packet:int): shots+=1)
	if not check(await ground(885) and await move(1960),"stand inside the lowered d003 east road"): return
	var ceiling:=KinematicCollision2D.new()
	if not check(room.player.test_move(room.player.global_transform,Vector2.UP*400,ceiling) and ceiling.get_normal().dot(Vector2.DOWN)>.99 and absf(ceiling.get_position().y-720)<1,"the full player body hits the continuous courtyard foundation above the lower d003 lane"): return
	if not check(await clear_enemy(grub) and shots>0,"real sidearm fire defeats the approaching patrol"): return
	if not check(await move(1810),"approach the first horizontal landing from the cleared road"): return
	for landing in [Vector2(1692,828),Vector2(1582,762),Vector2(1541,678),Vector2(1504,592),Vector2(1456,507)]:
		if not check(await jump(landing.x,landing.y),"jump from the lower court road to standing height "+str(landing.y)): return
	if not check(await move(1355) and await clear_enemy(scout),"shoot the charging scout from the upper retreating road"): return
	if not await turnback_scaffold(): return
	if room.acquisition.active: await room.acquisition.finished
	if not check(await move(1120) and await move(900) and await ground(407),"leave the high timber, climb the broad shoulder and walk onto its short bridge"): return
	if not check(await move(446) and await ground(407) and not room.state.has(DISCOVERY),"the main route crosses the turf over the hidden cave without discovering it"): return
	await tick(25)
	if not check(not grass_exposes(Vector2(475,478)),"the grass remains at full opacity while the player walks above the opening"): return
	if not check(await jump(302,381) and await move(290) and await jump(146,255),"jump the shallow cut and climb the western road"): return
	if not check(await through("P05",-1,"d004") and await through("P04",1,"d004"),"enter the P05 forest approach and return through the same d004 seam"): return
	room=host.active
	room.controller.router.set_move_axis(1)
	await tick(235)
	room.controller.router.set_move_axis(0)
	if not check(room.player.is_on_floor() and room.player.position.distance_to(Vector2(442,507))<5 and not room.state.has(DISCOVERY),"an uninterrupted eastward walk from P05 stops outside the cave, with the map still hidden"): return
	await tick(24)
	if not check(not grass_exposes(Vector2(475,478)),"standing against the vegetation does not expose its passage"): return
	if not check(await move(371) and await jump(493,407),"jump from the receiving gully back onto the main turf shoulder"): return
	room.controller.router.set_move_axis(-1)
	await tick(95)
	room.controller.router.set_move_axis(0)
	if not check(room.player.is_on_floor() and room.player.position.distance_to(Vector2(364,507))<5 and not room.state.has(DISCOVERY),"walking west off the upper bank also settles in the gully without finding the niche"): return
	if not check(await move(440) and await jump(458,479),"turn east and land at the outer edge of the grass sill"): return
	await tick(24)
	if not check(not grass_exposes(Vector2(475,478)) and not room.state.has(DISCOVERY),"grazing the leaf tips on the sill leaves both the turf and the map closed"): return
	if not check(await move(480) and await ground(479),"walk the player into the body of the clump on its ordinary solid tile"): return
	await tick(24)
	var lower_tread:=FixedWorldProvider.rect(host.active_doc.entities.niche_tread.properties.rect)
	var next_landing:=Vector2(lower_tread.get_center().x,lower_tread.position.y)
	var cover: WorldForegroundCover=room.room.element_runtime.nodes.grass_screen
	if not check(grass_exposes(Vector2(475,478)) and not cover.bounds.has_point(next_landing) and room.get_viewport_rect().has_point(room.player.get_canvas_transform()*next_landing),"the grass parts at entry and the next ordinary tile is visible at normal scale beyond the fading foliage"): return
	if not check(room.state.has(DISCOVERY) and not room.state.value.receipts.has("wr_P17_primary"),"the interior approach discovers the cellar before crossing or collecting equipment"): return
	if not check(await move(515) and await ground(next_landing.y-18),"land on the exposed ordinary tile beneath the grass"): return
	if not check(await move(544) and await ground(717),"step down from the ordinary tile to the low return sill"): return
	if not check(await move(602) and await through("P17",0,"d010"),"step through the lower opening and settle inside P17"): return
	if not check(not host.active.services.ledger().owned.has("G02"),"arriving in the full burrow does not automatically grant its distant equipment"): return
	if not check(await move(219),"move west on the burrow arrival shelf beneath the solid bridge shoulder"): return
	host.active.controller.router.request_action(&"jump")
	await tick(70)
	host.active.controller.router.request_action(&"jump_release")
	if not check(host.active.room.room_id=="P17" and host.active.player.is_on_floor(),"a vault beside the actual shaft catches an off-axis jump inside P17"): return
	for x: int in [310,267]:
		if not check(await move(x) and await ground(60),"stand inside the open cellar throat near its edge"): return
		host.active.controller.router.request_action(&"jump")
		if not check(await through("P04",0,"d010") and await ground(717),"the upward entry from either edge of the shaft settles on the actual return sill"): return
		await tick(20)
		var current:=host.active
		var viewport:=current.get_viewport_rect()
		var camera_transform:=current.player.get_canvas_transform()
		if not check(current.player.position.distance_to(Vector2(545,717))<5 and viewport.has_point(camera_transform*next_landing) and viewport.has_point(camera_transform*Vector2(545,735)),"returning from P17 shows both the standing sill and the next permanent tile at the normal camera scale"): return
		if x==310 and not check(await move(601) and await through("P17",0,"d010"),"step down again before testing the other edge of the throat"): return
	host.active.controller.router.request_action(&"jump")
	if not check(await move(512),"jump back from the narrow sill toward the internal tile step"): return
	await tick(60)
	host.active.controller.router.request_action(&"jump_release")
	if not check(host.active.player.is_on_floor() and host.active.player.position.y>574 and host.active.player.position.y<596,"land above the lower opening on the normal solid tile step"): return
	await tick(3)
	if not check(await jump(471,479) and await move(369) and await ground(507),"ordinary jumps take the player back through the clump to the meadow"): return
	await tick(30)
	if not check(not grass_exposes(Vector2(475,478)) and host.active.state.has(DISCOVERY),"leaving the clump closes the route in the scenery and preserves its discovery"): return
	if not check(await jump(478,407),"regain the turf bridge from below"): return
	if not check(await move(1040) and await through("P03",1,"d003"),"return east to the valley through the original door"): return
	check(host.active.state.value.gear_ids.carried.count("TG01")==1 and not host.active.services.ledger().owned.has("G02") and host.active.state.has(DISCOVERY) and host.active.controller.actor_resources.health.current==hp,"the round trip retains gear, discovery and original health while the burrow equipment stays unclaimed")

func remember_audio(node: Node) -> void:
	# A preceding room can be removed while AudioServer still owns its last mix.
	if node is GameAudio or node is GameAmbience:
		retired_audio.append_array(node._playbacks)

func mixer_released() -> bool:
	return retired_audio.all(func(playback: WeakRef) -> bool: return playback.get_ref()==null)

func close_world() -> void:
	if is_instance_valid(host.active):
		check(await host.active.audio_service.shutdown(),"the active room releases its final sound and ambience")
	host.free()
	host=null
	await tick(3)

func reload_journey() -> void:
	await close_world()
	host=saved_host()
	root.add_child(host)
	await tick(15)
	if not check(host.active!=null and host.active.room.room_id=="P03" and host.active.state.has(DISCOVERY) and host.active.state.value.gear_ids.carried==["TG01"] and not host.active.services.ledger().owned.has("G02"),"a new shipping host reloads the discovery and carried gear independently of unclaimed burrow equipment"): return
	if not check(await through("P04",-1,"d003"),"the resumed return passage to P04 is still traversable"): return
	check(host.active.state.has(DISCOVERY) and not host.active.state.value.receipts.has("wr_P17_primary"),"returning to the old road retains the discovered side mouth without claiming the burrow reward")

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
	node_removed.connect(remember_audio)
	await campaign()
	if failures==0: await reload_journey()
	if failures==0:
		await close_world()
		await armed_detour()
	if host!=null:
		await close_world()
	node_removed.disconnect(remember_audio)
	var deadline:=Time.get_ticks_msec()+2000
	while not mixer_released() and Time.get_ticks_msec()<deadline:
		await process_frame
	# Retired hosts no longer exist when this assertion runs.
	check(mixer_released(),"the mixer releases every playback from rooms which have already left the tree")
	for suffix in ["",".bak",".backup",".tmp"]:
		if FileAccess.file_exists(slot_path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(slot_path+suffix))
	print("PLAINS OLD ROAD failures=",failures," checks=",checks)
	quit(1 if failures else 0)
