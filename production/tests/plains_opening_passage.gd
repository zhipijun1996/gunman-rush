extends SceneTree
## Android-pack probe of mandatory pickup, low road and recoil route.
const Fingers := preload("plains_touch_driver.gd")
var fingers := Fingers.new()
var host := WorldGameHost.new()
var slot := PlayableWorldSave.new()
var outgoing: Array[WeakRef] = []
var failures := 0

func _initialize() -> void: run.call_deferred()

func check(result: bool, message: String) -> bool:
	if not result:
		failures += 1
		printerr("FAIL opening passage ",message)
	return result

func ticks(count: int) -> void:
	for frame in count: await physics_frame

func walk_to(x: float) -> bool:
	var room := host.active
	var side := signf(x-room.player.position.x)
	fingers.move(side)
	for frame in 400:
		await physics_frame
		if host.active != room: break
		if (x-room.player.position.x)*side<=1:
			fingers.move(0)
			return true
	fingers.move(0)
	return false

func ground_at(x: float) -> Vector2:
	if not await walk_to(x): return Vector2.INF
	for frame in 45:
		await physics_frame
		var body := host.active.player
		if not body.is_on_floor(): continue
		var ray := PhysicsRayQueryParameters2D.create(body.position,body.position+Vector2.DOWN*32,1,[body.get_rid()])
		var hit := body.get_world_2d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty(): return hit.position
	return Vector2.INF

func walk_through(side: float, destination: String) -> bool:
	fingers.move(side)
	for frame in 400:
		await physics_frame
		if not host.crossing and host.active.room.room_id==destination:
			fingers.move(0)
			return host.active.player.is_on_floor() and host.active.state.value.entry=="d001"
	fingers.move(0)
	return false

func follow_steps(x: float) -> bool:
	var room:=host.active
	var axis:=signf(x-room.player.position.x)
	fingers.move(axis)
	for frame in 900:
		await physics_frame
		if (x-room.player.position.x)*axis<=2:
			fingers.move(0)
			fingers.jump(false)
			return true
		if room.player.is_on_floor() and room.player.is_on_wall():
			fingers.jump(false)
			fingers.jump(true)
	fingers.move(0)
	fingers.jump(false)
	return false

func try_paths() -> void:
	for frame in 180:
		await physics_frame
		if host.active.controller.active and host.active.player.is_on_floor(): break
	if not check(host.active.room.room_id=="P01" and not host.active.state.has("gun"),"new player wakes unarmed"): return
	var props: Dictionary=host.active_doc.entities
	var deck:=FixedWorldProvider.rect(props.practice_loft.properties.rect)
	var crest:=FixedWorldProvider.rect(props.east_crest.properties.rect)
	var verge:=FixedWorldProvider.point(host.active_doc.sites.east_gate_approach.at)
	var gun_x:=host.active.opening.position.x
	fingers.move(1)
	await ticks(75)
	fingers.move(0)
	if not check(host.active.opening.can_reach() and not host.active.state.has("gun"),"holding right waits for pickup"): return
	fingers.interact()
	await ticks(8)
	if not check(host.active.state.has("gun") and host.active.controller.shoot_ability.enabled,"pick up before proceeding"): return
	if host.active.acquisition.active: await host.active.acquisition.finished
	var low:=await ground_at(1065)
	if not check(low.is_finite() and absf(low.y-946)<1,"the low road starts in the furrow"): return
	if not check(await follow_steps(2077),"reach the grassy overlook above the field patrol"): return
	if not check(absf((await ground_at(2079)).y-864)<1,"set up an ordinary jump from the east grass shoulder"): return
	fingers.move(1)
	fingers.jump(true)
	var first_eave:=await ground_at(2210)
	fingers.jump(false)
	if not check(first_eave.is_finite() and absf(first_eave.y-798)<1,"the shed is reachable from the shoulder without recoil"): return
	if not check(await walk_to(verge.x) and host.active.controller.actor_resources.health.current==host.active.controller.actor_resources.health.capacity and not host.active.room.enemies.well_grub.health.terminal,"cross above the visible field patrol with full health"): return
	if not check(await walk_through(1,"P02") and host.active.state.has("gun"),"armed low road enters P02"): return
	if not check(await walk_through(-1,"P01"),"re-enter P01 from its east side"): return
	if not check((await ground_at(2420)).is_finite(),"return to the open east edge of the pasture"): return
	fingers.move(-1)
	fingers.jump(true)
	var back_eave:=await ground_at(2362)
	fingers.jump(false)
	if not check(back_eave.is_finite() and absf(back_eave.y-798)<1,"an ordinary jump from the east also reaches the shelter roof"): return
	if not check(await walk_to(2200),"walk west over the patrol before leaving the roof"): return
	fingers.move(-1)
	fingers.jump(true)
	var upper_back:=await ground_at(2055)
	fingers.jump(false)
	if not check(upper_back.is_finite() and absf(upper_back.y-crest.position.y)<1 and host.active.controller.actor_resources.health.current==host.active.controller.actor_resources.health.capacity,"jump west onto the upper drying frame at full health (landed %s, health %s)"%[upper_back,host.active.controller.actor_resources.health.current]): return
	if not check(host.active.opening==null and await follow_steps(gun_x),"armed backtrack to the starting field"): return
	if not check(await walk_to(deck.get_center().x),"stand under the practice loft"): return
	fingers.jump(true)
	await ticks(7)
	fingers.fire(Vector2.DOWN)
	await ticks(40)
	fingers.jump(false)
	var launch:=await ground_at(deck.end.x-18)
	if not check(launch.is_finite() and absf(launch.y-deck.position.y)<1,"a downward shot reaches the practice loft"): return
	fingers.move(1)
	fingers.jump(true)
	var shoulder:=await ground_at(1242)
	fingers.jump(false)
	if not check(shoulder.is_finite() and absf(shoulder.y-737)<1,"normal jump reaches the west takeoff from the loft"): return
	if not check(await walk_to(1518),"stand on the windmarked lip"): return
	fingers.move(1)
	fingers.jump(true)
	await ticks(14)
	fingers.fire(Vector2(-1,.52))
	var landing:=await ground_at(crest.position.x+25)
	fingers.jump(false)
	if not check(landing.is_finite() and absf(landing.y-crest.position.y)<1,"recoil clears the drainage cut onto the elevated road"): return
	if not check(await walk_to(2049),"walk to the next shed view"): return
	fingers.move(1)
	fingers.jump(true)
	var eave:=await ground_at(2263)
	fingers.jump(false)
	if not check(eave.is_finite() and absf(eave.y-798)<1,"ordinary descent lands on the second shed above the open pasture"): return
	check(await walk_through(1,"P02") and host.active.state.has("gun"),"armed high road re-enters P02")

func run() -> void:
	node_removed.connect(func(node: Node):
		if node is GameAudio or node is GameAmbience: outgoing.append_array(node._playbacks))
	slot.configure_world("user://opening_paths_%d.json"%OS.get_process_id(),false,"opening_paths")
	host.storage = slot
	host.room_changed.connect(func(_id: String): fingers.attach(host.active))
	root.add_child(host)
	if check(host.active!=null,"open the registered world"): await try_paths()
	if host.active!=null: check(await host.active.audio_service.shutdown(),"active audio releases")
	host.free()
	var deadline := Time.get_ticks_msec()+2000
	while outgoing.any(func(voice: WeakRef) -> bool: return voice.get_ref()!=null) and Time.get_ticks_msec()<deadline:
		await process_frame
	check(not outgoing.any(func(voice: WeakRef) -> bool: return voice.get_ref()!=null),"previous room audio releases")
	for suffix: String in ["",".backup",".tmp",".corrupt"]: DirAccess.remove_absolute(slot.path+suffix)
	print("PLAINS OPENING PASSAGE failures=",failures)
	quit(1 if failures else 0)
