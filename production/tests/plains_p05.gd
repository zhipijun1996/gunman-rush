extends "res://tests/plains_route_driver.gd"
## Choose the forest and town routes from the old-road fork using real touch input.
func _initialize() -> void:
	run.call_deferred()

func verify(ok: bool, detail: String) -> bool:
	checks+=1
	if not ok:
		failures+=1
		var at:=host.active.player.position if host.active!=null else Vector2.ZERO
		printerr("FAIL P05 ",detail," at ",at," / ",host.last_error)
	return ok

func forecourt_framing() -> bool:
	await ticks(52)
	var session:=host.active
	var view:=session.get_viewport_rect().grow(-14.0)
	var canvas:=session.room.get_global_transform_with_canvas()
	for point: Vector2 in [session.player.position+Vector2.DOWN*18,Vector2(1405,898),Vector2(1460,898)]:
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
		if grub.motor.position.x>=930 and grub.brain.direction>0: break
		await physics_frame
	return await jump(790,1025) and not grub.health.terminal and host.active.controller.actor_resources.health.current==hp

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
	return not host.crossing and host.last_error.is_empty() and host.active==room and health.current==starting_hp-1 and room.player.is_on_floor() and room.player.position.distance_to(Vector2(1272,1068))<3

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

func reload_cache(expected_gold: int) -> bool:
	await stop_host()
	await start_host()
	if host.active==null or host.active.room.room_id!="P04" or host.active.state.value.entry!="d004": return false
	if not await side("P05","d004",-1) or not await stand(700): return false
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
	if not await walk(1181) or not await stand(915) or not await walk(996) or not await stand(1025): return false
	if not await walk(170) or not await side("F01","d222",-1) or not await stand(1225) or not await walk(1526): return false
	var s:=host.active
	if not s.controller.traversal.wall_enabled: return false
	var kicks:=0
	touch.move(-1)
	touch.jump(true)
	for frame in 360:
		await physics_frame
		if s.player.position.x<1492 and s.player.position.y<866: break
		if s.controller.traversal.state==&"wall_attach" and s.controller.traversal.wall_ready:
			touch.jump(true)
			await ticks(1)
			if s.controller.traversal.state==&"wall_kick": kicks+=1
	touch.jump(false)
	touch.move(0)
	return kicks>0 and await walk(1428) and await stand(880)

func hillside_turn() -> bool:
	if not verify(await walk(1237) and await jump(1144,702),"leave the downhill fork and land on the braced orchard board"): return false
	if not verify(await walk(1072) and await jump(975,602),"cross west onto the orchard shelter bank"): return false
	if not verify(await jump(1066,496),"turn east and take the exposed inner shelf"): return false
	return verify(await walk(1148) and await jump(1270,441),"follow the eastward shelf above the first crossing to the wind-bell spring")

func try_unassisted(delay: int) -> float:
	var player:=host.active.player
	var start:=player.position.y
	var apex:=start
	touch.jump(true)
	for frame in 112:
		if frame==delay:touch.fire(Vector2.DOWN)
		await physics_frame
		apex=minf(apex,player.position.y)
		if frame>4 and player.is_on_floor(): break
	touch.jump(false)
	return start-apex

func ride_kicker(check_recovery := false) -> bool:
	var spring: WorldLauncher=host.active.room.element_runtime.nodes.orchard_kicker
	if not verify(spring.serial==0,"the side of the road leaves the spring idle"): return false
	if check_recovery:
		var rise:=await try_unassisted(22)
		if not verify(rise<335 and rise>280 and await stand(441),"late downward recoil from the eastern shelf cannot reach the final summit tread"): return false
		var serial:=spring.serial
		touch.move(-1)
		for i in 100:
			await physics_frame
			if spring.serial>serial: break
		if not verify(spring.serial>serial and await walk(1271) and await stand(441),"drift east to miss the far bank and return to the same spring shelf"): return false
	var previous:=spring.serial
	touch.move(-1)
	for i in 100:
		await physics_frame
		if spring.serial>previous: break
	if not verify(spring.serial>previous and host.active.player.velocity.y < -900,"step on the flush spring and receive its real impulse"): return false
	if not verify(await walk(1006) and await stand(220),"steer west above the valley and land on the high windward cornice"): return false
	return verify(await walk(960) and await jump(905,106),"jump back west to the short plank below the only sky opening")

func western_boundary() -> bool:
	var space:=host.active.room.get_world_2d().direct_space_state
	var query:=PhysicsPointQueryParameters2D.new()
	query.collision_mask=1
	for y in range(8,1425,8):
		query.position=Vector2(8,y)
		var solid:=not space.intersect_point(query,1).is_empty()
		if y<937 and not solid or y>1044 and not solid or y>953 and y<1040 and solid: return false
	return true

func route() -> void:
	if not verify(host.active!=null,"start the native game"): return
	if not verify(await preload("plains_start_input.gd").take_ground_gun(host),"take the opening gun before the fork"): return
	host.enter_room("P04","d004")
	await ticks(10)
	if not verify(await side("P05","d004",-1) and await stand(700),"cross from the actual P04 west road onto P05's eastern bank"): return
	if not verify(western_boundary(),"the west wall has a single body-height forest opening, with real terrain above and below"):return
	if not verify(banks_match_across_d005(),"both banks and the beam underside line up across the shared d005 seam"): return
	var hp := host.active.controller.actor_resources.health.current
	var gold: int = host.active.services.ledger().gold
	if not verify(not host.active.controller.traversal.wall_enabled and host.active.room.enemies.has("ditch_patrol") and host.active.room.enemies.size()==1,"one low-road patrol leaves the pre-W upper fork open"): return
	if not verify(await walk(1370) and await stand(819),"stand directly over the post alcove on the main road"): return
	await use_chest()
	if not verify(not host.active.state.has("income:scatter22_P05") and not host.active.state.value.receipts.has("income:scatter22_P05"),"interacting on the upper path does not open the chest below"): return
	if not verify(await walk(1181) and await stand(915),"walking past the first gap leads to the lower lookout"): return
	if not verify(await walk(1078) and await stand(993) and await walk(1020) and await stand(1025),"follow the descent toward the forest"): return
	var grub: EnemyActor=host.active.room.enemies.ditch_patrol
	if not verify(await visible_before_moving([host.active.player.position,grub.motor.position]),"both the forest-side patrol and the player are in view before contact"): return
	if not verify(await dodge_patrol(),"wait on the east side and jump across the live patrol unharmed"): return
	if not verify(await walk(200) and await side("F01","d222",-1) and await stand(1225),"the low road enters the real F01 forecourt without W"): return
	if not verify(await forecourt_framing(),"entry camera includes the player and a length of usable trail beyond the roots"): return
	if not verify(await walk(1526) and await stand(1225),"approach the root wall on level ground"): return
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
	if not verify(highest>890 and await stand(1225) and host.active.player.position.x>1508,"jump and downward recoil cannot crest the solid F01 root wall before W"): return
	if not verify(await side("P05","d222",1) and await stand(1025),"turn back through the same unrestricted forest opening"): return
	if not verify(not host.active.state.value.receipts.has("income:scatter22_P05"),"the forest detour preserves the unopened six-coin cache"): return
	if not verify(await walk(688) and await stand(1025) and await stop_patrol(),"return from the forest, shoot the ordinary patrol and record its own drop"): return
	if not verify(await walk(1001) and await stand(1025) and await jump(1078,993) and await jump(1179,915),"climb back from the low road to the fork"): return
	var patrol_gold:=int(host.active.content_enemy_gold.ditch_patrol)
	if not verify(host.active.services.ledger().gold==gold+patrol_gold,"collect the patrol's ordinary loot separately from the fixed cache"): return
	gold+=patrol_gold
	if not verify(await walk(1241) and await stand(1008),"turn back east under the old road to the takeoff shoulder"): return
	if not verify(await visible_before_moving([host.active.player.position,Vector2(1301,1062),Vector2(1372,933)]),"see the thorn tips and the cache from the takeoff shoulder"): return
	if not verify(await walk(1275) and await stand(1068),"the near side of the thorn bed has a safe standing strip"): return
	await use_chest()
	if not verify(not host.active.state.value.receipts.has("income:scatter22_P05"),"the bottom of the alcove is outside opening range"): return
	if not verify(await safe_retry(),"touching the visible bramble costs one heart and returns to the same shallow alcove"): return
	hp-=1
	await ticks(18)
	if not verify(await jump(1240,1008),"climb back to the takeoff shoulder from the local retry"): return
	if not verify(await walk(1245) and await jump(1358,933),"clear the thorn bed and land at the old post"): return
	await use_chest()
	if not verify(host.active.state.value.receipts.has("income:scatter22_P05"),"actively open the post chest on its shelf"): return
	if not verify(await walk(1399) and await walk(1347) and await walk(1378),"collect the six physical coins in the alcove"):return
	await ticks(16)
	if not verify(host.active.services.ledger().gold==gold+6,"receive precisely the six fixed coins"): return
	await use_chest()
	if not verify(host.active.services.ledger().gold==gold+6 and host.active.services.ledger().get("drops",{}).is_empty(),"opening again cannot issue a second batch"): return
	if not verify(await jump(1240,1008) and await jump(1169,915),"leave the cul-de-sac and return to the fork"): return
	if not verify(await jump(1271,819) and await walk(1237),"ordinary jump back onto the high road"): return
	if not verify(await hillside_turn() and await ride_kicker(true),"cross the shelf twice and finish the ridge return"):return
	if not verify(await visible_before_moving([host.active.player.position,Vector2(900,48)]),"the north door is visible from the windward tread"): return
	if not verify(await walk(932) and await ordinary_jump_stays(106),"the receiving board blocks the east side of the opening"): return
	if not await walk(898): return
	touch.jump(true)
	if not verify(await cross("P06","d005") and await stand(1638),"cross up onto the receiving board"): return
	if not verify(await walk(885) and await cross("P05","d005") and await stand(106),"drop back to the launch foot"): return
	if not verify(await walk(1006) and await stand(220) and await walk(1085) and await stand(496),"step down first to the cornice, then onto the east bank"): return
	if not verify(await walk(1021) and await stand(1025),"the open fold drops safely onto the low forest floor"): return
	if not verify(await jump(1078,993) and await jump(1179,915) and await jump(1271,819),"climb back onto the east road"): return
	if not verify(await walk(1800) and await side("P04","d004",1),"exit back to P04 after the summit circuit"): return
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
