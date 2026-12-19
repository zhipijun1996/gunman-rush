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

func approach_fork_guard() -> bool:
	if not verify(await walk(1514) and await stand(819),"arrive on the safe side above the forest and chest fork"):return false
	var grub: EnemyActor=host.active.room.enemies.ditch_patrol
	return verify(await visible_before_moving([host.active.player.position,grub.motor.position,Vector2(1241,837)]),"before contact the standing camera shows the moving guard and the far takeoff lip")

func dodge_patrol() -> bool:
	var grub: EnemyActor=host.active.room.enemies.ditch_patrol
	var health:=host.active.controller.actor_resources.health
	var hp:=health.current
	for frame in 285:
		if grub.motor.position.x>1400 and grub.brain.direction<0:break
		await physics_frame
	if not verify(grub.motor.position.x>1400 and grub.brain.direction<0,"see the guard turn back through the shared approach"):return false
	return verify(await jump(1251,819,Vector2(.95,.30),12) and health.current==hp and not grub.health.terminal,"jump and recoil past the live guard to choose the wooden board or the safe downhill path")

func clear_from_board() -> bool:
	if not await walk(1237) or not await jump(1144,702):return false
	var grub: EnemyActor=host.active.room.enemies.ditch_patrol
	for shot in 7:
		if grub.health.terminal:break
		if not await walk(1200) or not await stand(702):return false
		var source:=host.active.player.position
		var lead:=grub.motor.velocity * source.distance_to(grub.motor.position) / 1200.0
		touch.fire(source.direction_to(grub.motor.position+lead))
		await ticks(31)
	return verify(grub.health.terminal and host.active.state.value.receipts.has("income:enemy:P05/ditch_patrol:cycle:1"),"the braced timber provides a second, unobstructed firing position above the guard")

func draw_forest_forager() -> bool:
	var session:=host.active
	var grub:EnemyActor=session.room.enemies.forest_forager
	var charm:WorldSoundLure=session.room.element_runtime.nodes.forest_charm
	if not verify(await walk(1076) and await stand(993),"the forest shoulder provides a safe place to watch the second patrol"):return false
	if not verify(await visible_before_moving([session.player.position,charm.global_position,grub.motor.position]),"from the shoulder see the fruit and the animal before stepping onto the forest trail"):return false
	if not verify(charm.serial==0 and grub.investigation_owner==null,"passive observation leaves the animal on its home route"):return false
	touch.fire(session.player.position.direction_to(charm.global_position))
	for frame in 265:
		await physics_frame
		if grub.investigation_owner==charm and absf(grub.motor.position.x-charm.position.x)<3:break
	return verify(charm.serial==1 and grub.investigation_owner==charm and absf(grub.motor.position.x-charm.position.x)<4,"shoot the hanging rattle and draw the live forager east beyond its usual patrol")

func pass_forest_forager() -> bool:
	var session:=host.active
	var hp:=session.controller.actor_resources.health.current
	var grub:EnemyActor=session.room.enemies.forest_forager
	if not verify(await walk(1064) and await stand(993),"use the higher side of the drainage shoulder for takeoff"):return false
	return verify(await jump(844,1025) and not grub.health.terminal and session.controller.actor_resources.health.current==hp,"jump over the distracted animal and reach the open forest road unharmed")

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
		# P06's freight road now runs level behind the seam. Compare every
		# shared lip vertex, excluding the old post above the mouth in P05.
		var seam: Array = []
		for point: Array in bottom:
			var at := FixedWorldProvider.point(point) + offset
			if id=="east_lip" and at.x>1100 and at.y<=1656: continue
			seam.append(at)
		for point: Array in top:
			var at := FixedWorldProvider.point(point)
			if id=="east_lip" and at.x>1100 and at.y<=1656: continue
			if seam.is_empty() or seam.pop_front()!=at: return false
		if not seam.is_empty(): return false
	var grate := FixedWorldProvider.rect(upper.entities.landing_grate.properties.rect)
	if grate!=Rect2(768,1656,150,12) or upper.entities.landing_grate.definition_id!="platform.timber": return false
	var bearer:=FixedWorldProvider.rect(lower.entities.landing_bearer.properties.rect)
	bearer.position+=offset
	return bearer==FixedWorldProvider.rect(upper.entities.landing_bearer.properties.rect)

func reload_cache(expected_gold: int) -> bool:
	await stop_host()
	await start_host()
	if host.active==null or host.active.room.room_id!="P04" or host.active.state.value.entry!="d004": return false
	if not await side("P05","d004",-1) or not await stand(700): return false
	var room:=host.active
	var opened: Array[String]=[]
	for node in room.room.get_children():
		if node is WorldCoinChest and node.opened():opened.append(node.issue_id)
	return "scatter22_P05" in opened and "chest:P05/orchard_pocket_chest" in opened and room.services.ledger().gold==expected_gold and room.services.ledger().get("drops",{}).is_empty()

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

func reach_orchard() -> bool:
	if not verify(await walk(1237) and await jump(1144,702),"leave the downhill fork and land on the braced orchard board"): return false
	return verify(await walk(1072) and await jump(975,602),"cross west onto the orchard shelter bank")

const POCKET_RECEIPT := "income:chest:P05/orchard_pocket_chest"

func pocket_frame(_key: String) -> void:
	pass

func orchard_pocket() -> bool:
	var s:=host.active
	var guard: EnemyActor=s.room.enemies.orchard_watchman
	var gold_before:=int(s.services.ledger().gold)
	var old_cache: bool=s.state.value.receipts.has("income:scatter22_P05")
	var health_before:=s.controller.actor_resources.health.current
	if not verify(not guard.health.terminal and not s.state.value.receipts.has(POCKET_RECEIPT),"the orchard route leaves the side pocket and its defender untouched"):return false
	if not verify(await walk(677) and await stand(602),"turn left from the shed and stop on the bank above the pocket"):return false
	if not verify(await visible_before_moving([s.player.position,guard.motor.position,Vector2(391,744)]),"the orchard rim frames the watchman and the four-coin chest on the lower floor"):return false
	var warned:=false
	for frame in 175:
		await physics_frame
		if guard.attack_behavior.state==&"telegraph":
			warned=true
			break
	if not verify(warned,"the local watchman signals its charge in the side pocket"):return false
	await pocket_frame("watchman")
	for frame in 65:
		await physics_frame
		if guard.attack_behavior.state==&"recovery":break
	if not verify(guard.attack_behavior.state==&"recovery" and guard.motor.position.distance_to(s.player.position)>30,"the raised lip catches the charge while leaving the player in range to counter"):return false
	for shot in 6:
		if guard.health.terminal:break
		if not await walk(677) or not await stand(602):return false
		touch.fire(s.player.position.direction_to(guard.motor.position))
		await ticks(27)
	if not verify(guard.health.terminal and s.state.value.receipts.has("income:enemy:P05/orchard_watchman:cycle:1"),"a real countershot defeats the regional charger and issues its own ordinary drop"):return false
	if not verify(await walk(392) and await stand(744),"descend the orchard's left pocket and reach the unopened small chest"):return false
	var enemy_coins:=int(s.content_enemy_gold.orchard_watchman)
	if not verify(s.services.ledger().gold==gold_before+enemy_coins and not s.state.value.receipts.has(POCKET_RECEIPT),"the watchman's coins enter the wallet before the pocket box is opened"):return false
	await pocket_frame("box")
	await use_chest()
	if not verify(s.state.value.receipts.has(POCKET_RECEIPT) and s.state.value.receipts.has("income:scatter22_P05")==old_cache,"open the pocket box without changing the map chest's ownership"):return false
	await pocket_frame("open")
	for x in [443,365,408]:
		if not await walk(x):return false
	await ticks(24)
	var expected:=gold_before+enemy_coins+4
	if not verify(s.services.ledger().gold==expected and s.services.ledger().drops.is_empty(),"collect exactly four physical coins from the new box"):return false
	await use_chest()
	if not verify(s.services.ledger().gold==expected and s.services.ledger().drops.is_empty(),"a second interaction pays nothing"):return false
	return verify(await jump(471,700) and await jump(565,647) and await jump(728,602) and s.controller.actor_resources.health.current==health_before,"return to the same orchard bank with ordinary jumps and no damage")

func reach_spring() -> bool:
	if not verify(await walk(974) and await stand(602),"regain firm footing on the orchard bank after shooting"):return false
	if not verify(await jump(1066,496),"turn east and take the inner shelf"): return false
	return verify(await walk(1148) and await jump(1270,441),"reach the wind-bell spring from the shelter")

func hillside_turn() -> bool:
	return await reach_orchard() and await reach_spring()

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

func launch_west() -> bool:
	var spring: WorldLauncher=host.active.room.element_runtime.nodes.orchard_kicker
	var previous:=spring.serial
	touch.move(-1)
	for frame in 100:
		await physics_frame
		if spring.serial>previous: break
	return verify(spring.serial>previous and host.active.player.velocity.y < -900,"the spring launches the player west")

func miss_and_recover() -> bool:
	var branch: WorldExtendingTerrain=host.active.room.element_runtime.nodes.orchard_root
	var hp:=host.active.controller.actor_resources.health.current
	if not verify(is_equal_approx(branch.length_now,branch.initial_length),"the resting bud has no length at the usual landing"):return false
	if not await launch_west():return false
	if not verify(await walk(984) and await stand(602),"the same spring jump misses the closed branch and falls back to the orchard"):return false
	return verify(host.active.controller.actor_resources.health.current==hp,"the orchard catches the miss without costing health")

func shoot_bud() -> bool:
	var branch: WorldExtendingTerrain=host.active.room.element_runtime.nodes.orchard_root
	var bud:=branch.hit_part.global_position
	if not verify(await walk(959) and await stand(602),"choose a sheltered firing spot with room for the recoil"):return false
	if not verify(await visible_before_moving([host.active.player.position,bud,Vector2(1214,459)]),"on the orchard bank see the target, the spring and your own footing together"):return false
	var receipts:=branch.shot_receipts.size()
	touch.fire(host.active.player.position.direction_to(bud))
	for frame in 90:
		await physics_frame
		if branch.length_now>=branch.max_length-.1:break
	return verify(branch.shot_receipts.size()==receipts+1 and is_equal_approx(branch.length_now,branch.max_length),"one real hit grows a continuous branch from 22 to 153 units")

func reach_tread() -> bool:
	var branch: WorldExtendingTerrain=host.active.room.element_runtime.nodes.orchard_root
	if not await launch_west():return false
	if not verify(await walk(1006) and await stand(220),"steer west and land on the branch before it retracts"):return false
	var motor:=host.active.player
	var on_branch:=false
	for i in motor.get_slide_collision_count():
		if motor.get_slide_collision(i).get_collider()==branch.body:on_branch=true
	if not verify(on_branch,"the live branch actually carries the standing player"):return false
	return verify(await walk(960) and await jump(905,106),"jump west from the living branch to the summit tread")

func orchard_challenge() -> bool:
	if not await hillside_turn():return false
	var rise:=await try_unassisted(22)
	if not verify(rise<335 and rise>280 and await stand(441),"the initial gun cannot lift the player directly to the summit"):return false
	if not await miss_and_recover() or not await shoot_bud():return false
	var branch: WorldExtendingTerrain=host.active.room.element_runtime.nodes.orchard_root
	await ticks(252)
	if not verify(is_equal_approx(branch.length_now,branch.initial_length),"waiting at the shelter lets the green branch shrink fully, with the path still open below"):return false
	return await walk(974) and await shoot_bud() and await reach_spring() and await reach_tread()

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
	if not verify(not host.active.controller.traversal.wall_enabled and host.active.room.enemies.has("ditch_patrol") and host.active.room.enemies.has("forest_forager") and host.active.room.enemies.has("orchard_watchman") and host.active.room.enemies.size()==3,"the fork, forest and orchard pocket have separate enemies before W"): return
	if not await approach_fork_guard() or not await dodge_patrol() or not await clear_from_board():return
	if not verify(await walk(1366) and await stand(819) and await walk(1470) and await walk(1370),"drop back onto the road and collect the guard's own coins"):return
	var patrol_gold:=int(host.active.content_enemy_gold.ditch_patrol)
	if not verify(host.active.services.ledger().gold==gold+patrol_gold,"guard loot is separate from the unopened six-coin box directly below"):return
	gold+=patrol_gold
	if not verify(await walk(1370) and await stand(819),"stand directly over the post alcove on the main road"): return
	await use_chest()
	if not verify(not host.active.state.has("income:scatter22_P05") and not host.active.state.value.receipts.has("income:scatter22_P05"),"interacting on the upper path does not open the chest below"): return
	if not verify(await walk(1181) and await stand(915),"walking past the first gap leads to the lower lookout"): return
	if not await draw_forest_forager() or not await pass_forest_forager():return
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
	if not verify(await walk(1001) and await stand(1025) and await jump(1078,993) and await jump(1179,915),"climb back from the forest road to the cache fork"): return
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
	if not verify(await orchard_challenge(),"cross the shelf twice and finish the ridge return"):return
	if not verify(await visible_before_moving([host.active.player.position,Vector2(900,48)]),"the north door is visible from the windward tread"): return
	if not verify(await walk(932) and await ordinary_jump_stays(106),"the receiving board blocks the east side of the opening"): return
	if not await walk(898): return
	touch.jump(true)
	if not verify(await cross("P06","d005") and await stand(1638),"cross up onto the receiving board"): return
	if not verify(await walk(845) and await stand(1638),"stand on the grate above the d005 opening"): return
	touch.finger(touch.MOVE,touch.controls.left_center,true)
	touch.drag(touch.MOVE,touch.controls.left_center+Vector2.DOWN*touch.controls.radius)
	touch.jump(true)
	if not verify(await cross("P05","d005") and await stand(106),"drop through the grate back to the launch foot"): return
	if not verify(await walk(984) and await stand(602),"when returning from P06 the retracted root leaves a drop to the orchard shelter"): return
	if not await orchard_pocket():return
	gold+=int(host.active.content_enemy_gold.orchard_watchman)+4
	if not verify(await walk(984) and await walk(1021) and await stand(1025),"the open fold drops safely onto the low forest floor"): return
	if not verify(await jump(1078,993) and await jump(1179,915) and await jump(1271,819),"climb back onto the east road"): return
	if not verify(await walk(1800) and await side("P04","d004",1),"exit back to P04 after the summit circuit"): return
	if not verify(await reload_cache(gold+6),"reload the disk slot, return to both open chests and retain both independent amounts"): return
	verify(await later_wall_visit(),"with carried W, wall-kick over the actual F01 root and set both feet on its rear trail")

func run() -> void:
	await start_host()
	await route()
	await stop_host()
	for suffix in ["",".bak",".backup",".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+suffix))
	print("PLAINS P05 failures=",failures," checks=",checks)
	quit(1 if failures else 0)
