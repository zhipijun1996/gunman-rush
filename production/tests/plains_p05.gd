extends SceneTree
## Choose the forest and town routes from the old-road fork using real touch input.
const Touch := preload("res://tests/plains_touch_driver.gd")
var host: WorldGameHost
var slot := "user://p05_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
var touch := Touch.new()
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func ticks(n: int) -> void:
	for i in n: await physics_frame

func verify(ok: bool, detail: String) -> bool:
	checks+=1
	if not ok:
		failures+=1
		var at:=host.active.player.position if host.active!=null else Vector2.ZERO
		printerr("FAIL P05 ",detail," at ",at," / ",host.last_error)
	return ok

func rebind(_id: String) -> void:
	touch.attach(host.active)

func walk(x: float) -> bool:
	var s:=host.active
	var side:=signf(x-s.player.position.x)
	touch.move(side)
	for frame in 330:
		if host.active!=s: return false
		if side*(x-s.player.position.x)<=1:
			touch.move(0)
			return true
		await physics_frame
	touch.move(0)
	return false

func stand(y: float) -> bool:
	for frame in 110:
		if host.active.player.is_on_floor() and absf(host.active.player.position.y-y)<2: return true
		await physics_frame
	return false

func cross(room_id: String, door: String) -> bool:
	for frame in 160:
		await physics_frame
		if host.active.room.room_id==room_id and not host.crossing:
			touch.move(0)
			touch.jump(false)
			return host.active.state.value.entry==door and host.last_error.is_empty()
	return false

func jump(x: float, y: float, shot:=Vector2.ZERO, delay:=11) -> bool:
	touch.move(signf(x-host.active.player.position.x))
	touch.jump(true)
	await ticks(delay)
	if not shot.is_zero_approx(): touch.fire(shot)
	var moved:=await walk(x)
	touch.jump(false)
	return moved and await stand(y)

func side(room_id: String, door: String, direction: int) -> bool:
	touch.move(direction)
	return await cross(room_id,door)

func use_chest() -> void:
	touch.tap(touch.controls.interact_center)
	await ticks(12)

func forecourt_framing() -> bool:
	await ticks(52)
	var session:=host.active
	var view:=session.get_viewport_rect().grow(-14.0)
	var canvas:=session.room.get_global_transform_with_canvas()
	for point: Vector2 in [session.player.position+Vector2.DOWN*18,Vector2(605,419),Vector2(660,419)]:
		if not view.has_point(canvas*point): return false
	return true

func visible_before_moving(points: Array[Vector2]) -> bool:
	await ticks(30)
	var room:=host.active.room
	var view:=room.get_viewport_rect().grow(-12)
	var transform:=room.get_global_transform_with_canvas()
	for point in points:
		if not view.has_point(transform*point): return false
	return true

func dodge_patrol() -> bool:
	var grub: EnemyActor=host.active.room.enemies.ditch_patrol
	var hp:=host.active.controller.actor_resources.health.current
	for i in 240:
		if grub.motor.position.x>=430 and grub.brain.direction>0: break
		await physics_frame
	return await jump(290,626) and not grub.health.terminal and host.active.controller.actor_resources.health.current==hp

func stop_patrol() -> bool:
	var grub: EnemyActor=host.active.room.enemies.ditch_patrol
	for i in 12:
		if grub.health.terminal: break
		touch.fire(host.active.player.position.direction_to(grub.motor.position))
		await ticks(24)
	return grub.health.terminal and host.active.state.value.receipts.has("income:enemy:P05/ditch_patrol:cycle:1")

func safe_retry() -> bool:
	var room:=host.active
	var health:=room.controller.actor_resources.health
	var starting_hp:=health.current
	touch.move(1)
	for i in 65:
		await physics_frame
		if health.current<starting_hp: break
	touch.move(0)
	for i in 120:
		await physics_frame
		if not host.crossing: break
	return not host.crossing and host.last_error.is_empty() and host.active==room and health.current==starting_hp-1 and room.player.is_on_floor() and room.player.position.distance_to(Vector2(772,669))<3

func ordinary_jump_stays(y: float) -> bool:
	touch.jump(true)
	await ticks(54)
	touch.jump(false)
	return host.active.room.room_id=="P05" and not host.crossing and host.last_error.is_empty() and await stand(y)

func banks_match_across_d005() -> bool:
	var lower: Dictionary=host.active_doc
	var upper:=WorldRoomDocument.read(host.catalog.room_document("P06").path)
	var offset:=FixedWorldProvider.point(upper.exits.d005.point)-FixedWorldProvider.point(lower.exits.d005.point)
	for id: String in ["west_lip","east_lip"]:
		var top: Array=upper.entities[id].properties.points
		var bottom: Array=lower.entities["upper_"+id].properties.points
		if top.size()!=bottom.size(): return false
		for i in top.size():
			if FixedWorldProvider.point(bottom[i])+offset!=FixedWorldProvider.point(top[i]): return false
	var bearer:=FixedWorldProvider.rect(lower.entities.landing_bearer.properties.rect)
	bearer.position+=offset
	return bearer==FixedWorldProvider.rect(upper.entities.landing_bearer.properties.rect)

func start_host() -> void:
	var store:=PlayableWorldSave.new()
	store.configure_world(slot,false)
	host=WorldGameHost.new()
	host.storage=store
	host.room_changed.connect(rebind)
	root.add_child(host)
	await ticks(8)

func stop_host() -> void:
	if host.active!=null: await host.active.audio_service.shutdown()
	host.free()
	await ticks(2)

func reload_cache(expected_gold: int) -> bool:
	await stop_host()
	await start_host()
	if host.active==null or host.active.room.room_id!="P04" or host.active.state.value.entry!="d004": return false
	if not await side("P05","d004",-1) or not await stand(420): return false
	var room:=host.active
	for node in room.room.get_children():
		if node is WorldCoinChest and node.cache_id=="scatter22_P05":
			return node.opened() and room.services.ledger().gold==expected_gold and room.services.ledger().get("drops",{}).is_empty()
	return false

func later_wall_visit() -> bool:
	# Model returning with W already earned in G08. Enter through the normal
	# ungated P05 crossing; only the controller's genuine wall kicks can climb.
	var state:=host.active.state
	var progress:=state.candidate()
	progress.flags.append("W")
	if not state.commit(progress,state.revision): return false
	if not await walk(681) or not await stand(516) or not await walk(496) or not await stand(626): return false
	if not await side("F01","d222",-1) or not await stand(746) or not await walk(726): return false
	var s:=host.active
	if not s.controller.traversal.wall_enabled: return false
	var kicks:=0
	touch.move(-1)
	touch.jump(true)
	for frame in 360:
		await physics_frame
		if s.player.position.x<692 and s.player.position.y<387: break
		if s.controller.traversal.state==&"wall_attach" and s.controller.traversal.wall_ready:
			touch.jump(true)
			await ticks(1)
			if s.controller.traversal.state==&"wall_kick": kicks+=1
	touch.jump(false)
	touch.move(0)
	return kicks>0 and await walk(628) and await stand(401)

func route() -> void:
	if not verify(host.active!=null,"start the native game"): return
	if not verify(await preload("plains_start_input.gd").take_ground_gun(host),"take the opening gun before the fork"): return
	host.enter_room("P04","d004")
	await ticks(10)
	if not verify(await side("P05","d004",-1) and await stand(420),"cross from the actual P04 west road onto P05's eastern bank"): return
	if not verify(banks_match_across_d005(),"both banks and the beam underside line up across the shared d005 seam"): return
	var hp := host.active.controller.actor_resources.health.current
	var gold: int = host.active.services.ledger().gold
	if not verify(not host.active.controller.traversal.wall_enabled and host.active.room.enemies.has("ditch_patrol") and host.active.room.enemies.size()==1,"one low-road patrol leaves the pre-W upper fork open"): return
	if not verify(await walk(870) and await stand(420),"stand directly over the post alcove on the main road"): return
	await use_chest()
	if not verify(not host.active.state.has("income:scatter22_P05") and not host.active.state.value.receipts.has("income:scatter22_P05"),"interacting on the upper path does not open the chest below"): return
	if not verify(await walk(681) and await stand(516),"walking past the first gap leads to the lower lookout"): return
	if not verify(await walk(578) and await stand(594) and await walk(520) and await stand(626),"follow the descent toward the forest"): return
	var grub: EnemyActor=host.active.room.enemies.ditch_patrol
	if not verify(await visible_before_moving([host.active.player.position,grub.motor.position]),"both the forest-side patrol and the player are in view before contact"): return
	if not verify(await dodge_patrol(),"wait on the east side and jump across the live patrol unharmed"): return
	if not verify(await walk(205) and await side("F01","d222",-1) and await stand(746),"the low road enters the real F01 forecourt without W"): return
	if not verify(await forecourt_framing(),"entry camera includes the player and a length of usable trail beyond the roots"): return
	if not verify(await walk(726) and await stand(746),"approach the root wall on level ground"): return
	if not verify(await forecourt_framing(),"the root foot and the upper trail share the standing view"): return
	touch.move(-1)
	touch.jump(true)
	await ticks(12)
	touch.fire(Vector2(.1,1))
	var highest := host.active.player.position.y
	for frame in 105:
		await physics_frame
		highest=minf(highest,host.active.player.position.y)
	touch.jump(false)
	touch.move(0)
	if not verify(highest>411 and await stand(746) and host.active.player.position.x>708,"jump and downward recoil cannot crest the solid F01 root wall before W"): return
	if not verify(await side("P05","d222",1) and await stand(626),"turn back through the same unrestricted forest opening"): return
	if not verify(not host.active.state.value.receipts.has("income:scatter22_P05"),"the forest detour preserves the unopened six-coin cache"): return
	if not verify(await walk(188) and await stand(626) and await stop_patrol(),"return from the forest, shoot the ordinary patrol and record its own drop"): return
	if not verify(await walk(501) and await stand(626) and await jump(578,594) and await jump(679,516),"climb back from the low road to the fork"): return
	var patrol_gold:=int(host.active.content_enemy_gold.ditch_patrol)
	if not verify(host.active.services.ledger().gold==gold+patrol_gold,"collect the patrol's ordinary loot separately from the fixed cache"): return
	gold+=patrol_gold
	if not verify(await walk(741) and await stand(609),"turn back east under the old road to the takeoff shoulder"): return
	if not verify(await visible_before_moving([host.active.player.position,Vector2(801,663),Vector2(872,534)]),"see the thorn tips and the cache from the takeoff shoulder"): return
	if not verify(await walk(775) and await stand(669),"the near side of the thorn bed has a safe standing strip"): return
	await use_chest()
	if not verify(not host.active.state.value.receipts.has("income:scatter22_P05"),"the bottom of the alcove is outside opening range"): return
	if not verify(await safe_retry(),"touching the visible bramble costs one heart and returns to the same shallow alcove"): return
	hp-=1
	await ticks(18)
	if not verify(await jump(740,609),"climb back to the takeoff shoulder from the local retry"): return
	if not verify(await walk(745) and await jump(858,534),"clear the thorn bed and land at the old post"): return
	await use_chest()
	if not verify(host.active.state.value.receipts.has("income:scatter22_P05"),"actively open the post chest on its shelf"): return
	if not verify(await walk(899) and await walk(847) and await walk(878),"collect the six physical coins in the alcove"):return
	await ticks(16)
	if not verify(host.active.services.ledger().gold==gold+6,"receive precisely the six fixed coins"): return
	await use_chest()
	if not verify(host.active.services.ledger().gold==gold+6 and host.active.services.ledger().get("drops",{}).is_empty(),"opening again cannot issue a second batch"): return
	if not verify(await jump(740,609) and await jump(669,516),"leave the cul-de-sac and return to the fork"): return
	if not verify(await jump(771,420) and await walk(737),"ordinary jump back onto the high road"): return
	if not verify(await jump(648,320),"jump west from the fork to the first grass shoulder"): return
	if not verify(await jump(600,214),"continue west to the chime on the second shoulder"): return
	if not verify(await ordinary_jump_stays(214),"a normal jump from the lower shoulder returns to the hill"): return
	if not verify(await jump(540,106),"continue uphill onto the final timber tread"): return
	if not verify(await visible_before_moving([host.active.player.position,Vector2(540,48)]),"the approach to the north is open sky above the tread"): return
	if not verify(await walk(573) and await ordinary_jump_stays(106),"jumping into the visible receiving beam hits its underside and stays in P05"): return
	if not verify(await walk(538),"line up below the clear opening beside the beam"): return
	touch.jump(true)
	if not verify(await cross("P06","d005") and await stand(958),"jump straight up from the final tread and land on the P06 bank"): return
	if not verify(await walk(525) and await cross("P05","d005") and await stand(106),"walk west off the P06 bank and drop onto the same outdoor tread"): return
	if not verify(await walk(488) and await stand(106),"reach the western part of the summit"): return
	touch.move(-1)
	touch.jump(true)
	if not verify(await cross("P06","d005") and await stand(958) and host.last_error.is_empty(),"a westward jumping entry lands on the P06 bank without a second transfer or rollback"): return
	if not verify(await walk(525) and await cross("P05","d005") and await stand(106),"return to the summit after the off-centre entry"): return
	if not verify(await walk(429) and await stand(217) and await walk(360) and await stand(311) and await walk(271) and await stand(398),"descend three horizontal grass shoulders from the summit"): return
	if not verify(await walk(200) and await stand(512),"the upper west descent ends on the interior shelf"): return
	touch.move(-1)
	await ticks(50)
	touch.move(0)
	if not verify(host.active.room.room_id=="P05" and host.active.player.is_on_wall() and await stand(512),"the visible cliff physically closes the high approach to the west edge"): return
	if not verify(await walk(276) and await stand(626) and await side("F01","d222",-1) and await stand(746),"turn inland and drop to the sole traversable forest mouth"): return
	if not verify(await side("P05","d222",1) and await stand(626),"return on the low forest path after the western descent"): return
	if not verify(await walk(323) and await jump(212,512),"turn back over the rock lip from the forest floor"): return
	var beam: WorldRotatingBeam=host.active.room.element_runtime.nodes.return_beam
	if not verify(beam.pose==0 and await walk(134),"take the firing stance beside the stowed return beam"): return
	touch.fire(host.active.player.position.direction_to(beam.position))
	await ticks(66)
	if not verify(beam.pose==1 and not beam.blocked,"a touch-aimed shot opens the native return beam"): return
	if not verify(await jump(194,408) and await jump(273,398),"land on the extended beam and cross to the spur"): return
	if not verify(await jump(362,311) and await jump(438,217) and await jump(485,106),"climb the shaded side of the hill back to the summit"): return
	if not verify(await walk(601) and await stand(214) and await walk(659) and await stand(320) and await jump(771,420) and await side("P04","d004",1),"return by the eastern route to P04"): return
	verify(host.active.controller.actor_resources.health.current==hp and host.active.services.ledger().gold==gold+6,"all three doors and the optional visit preserve health and a single payout")

	if not verify(await reload_cache(gold+6),"reopen the disk slot at P04 and visit the empty open chest with the original six coins"): return
	verify(await later_wall_visit(),"with carried W, wall-kick over the actual F01 root and set both feet on its rear trail")

func run() -> void:
	await start_host()
	await route()
	await stop_host()
	for suffix in ["",".bak",".backup",".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+suffix))
	print("PLAINS P05 failures=",failures," checks=",checks)
	quit(1 if failures else 0)
