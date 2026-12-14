extends SceneTree
## Follow the drain from the P02 lip with the starting gun, then climb back.
const Touch := preload("res://tests/plains_touch_driver.gd")
var host: FieldTerracePilot = preload("res://tests/plains_test_host.tscn").instantiate()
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
		printerr("FAIL P19 ",detail," at ",at," / ",host.last_error)
	return ok

func rebind(_id: String) -> void:
	touch.attach(host.active)

func walk(x: float) -> bool:
	var s:=host.active
	var side:=signf(x-s.player.position.x)
	touch.move(side)
	for frame in 190:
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

func clear_patrol(id: String) -> bool:
	var grub: EnemyActor=host.active.room.enemies[id]
	for i in 8:
		if grub.health.terminal: return true
		touch.move(signf(grub.motor.position.x-host.active.player.position.x))
		touch.fire(host.active.player.position.direction_to(grub.motor.position))
		await ticks(25)
		touch.move(0)
		await ticks(3)
	return grub.health.terminal

func touch_outer_briar() -> bool:
	var health := host.active.controller.actor_resources.health
	var before := health.current
	touch.move(-1)
	for frame in 60:
		await physics_frame
		if health.current < before: break
	touch.move(0)
	return health.current == before - 1

func check_floor_normals() -> void:
	# These are live surfaces on both sides of the room and its two door pads.
	var samples := [Vector2(440,538),Vector2(542,648),Vector2(687,752),Vector2(573,839),
		Vector2(754,934),Vector2(693,1008),Vector2(579,1043),Vector2(532,1070),
		Vector2(474,1070),Vector2(344,853),Vector2(264,957),Vector2(169,1018),
		Vector2(274,1110),Vector2(136,1110),Vector2(410,1070),Vector2(496,1070)]
	var space := host.active.player.get_world_2d().direct_space_state
	for surface: Vector2 in samples:
		var query := PhysicsRayQueryParameters2D.create(surface+Vector2.UP*3, surface+Vector2.DOWN*3, 1, [host.active.player.get_rid()])
		var hit := space.intersect_ray(query)
		verify(not hit.is_empty() and hit.normal.is_equal_approx(Vector2.UP) and hit.position.distance_to(surface)<0.1,"flat physical foot contact at "+str(surface))

func check_channel_materials() -> void:
	var room := host.active.room
	var terrain := room.get_node("TerrainComposer") as TerrainComposer
	var turf := [Vector2(310,854),Vector2(358,884),Vector2(388,953),Vector2(256,973),Vector2(363,1044),
		Vector2(321,1135),Vector2(415,1072),Vector2(495,1072),Vector2(530,1072),Vector2(286,1124)]
	for point: Vector2 in turf:
		verify(terrain.material_at(point,"")=="windchime_plains","the weir and its entire launch bank use the native plains ground at "+str(point))
	for row: Dictionary in room.terrain_paint.get("regions",[])+room.terrain_paint.get("surfaces",[]):
		verify(row.get("material_id",room.terrain_material)=="windchime_plains","no other terrain material interrupts the banks")
	for lip: Vector2 in [Vector2(136,1118),Vector2(257,1118)]:
		verify(terrain.material_at(lip,"")=="windchime_plains","the P20 drain continues the same turf at "+str(lip))
	for node: Node in room.element_runtime.nodes.values():
		verify(not node is WorldCrumblePlatform,"the route from the lower patrol to the weir stays on permanent ground")

func descend_intake() -> bool:
	if not await walk(659) or not await stand(148): return false
	if not await walk(559) or not await stand(236): return false
	if not await walk(612) or not await stand(324): return false
	if not await walk(501) or not await stand(424): return false
	return await walk(444) and await stand(520)

func rim_jump(x: float, y: float) -> bool:
	touch.move(0)
	touch.jump(true)
	await ticks(12)
	var at := await walk(x)
	touch.jump(false)
	var landed := at and await stand(y)
	if not landed: printerr("intake step to ",Vector2(x,y)," from ",host.active.player.position)
	return landed

func ascend_intake() -> bool:
	if not await walk(458) or not await rim_jump(512,424): return false
	if not await walk(505) or not await rim_jump(552,324): return false
	if not await walk(610) or not await rim_jump(573,236): return false
	if not await walk(579) or not await rim_jump(620,148): return false
	if not await walk(650) or not await rim_jump(600,60): return false
	return true

func route() -> void:
	if not verify(host.active!=null,"registered game starts"):return
	if not verify(await preload("plains_start_input.gd").take_ground_gun(host),"obtain the opening gun"):return
	host.enter_room("P02","d330")
	await ticks(8)
	if not verify(await stand(1348) and await walk(1600) and await cross("P19","d330"),"fall down the physical P02 drain"):return
	if not verify(await stand(60) and not host.active.controller.traversal.wall_enabled,"ordinary upper sill before W"):return
	check_floor_normals()
	check_channel_materials()
	touch.jump(true)
	if not verify(await cross("P02","d330"),"an ordinary jump from the first sill returns immediately"):return
	if not verify(await walk(1600) and await cross("P19","d330") and await stand(60),"re-enter after turning back"):return
	if not verify(await descend_intake(), "follow the four upper ledges down into the original canal"):return
	if not verify(await walk(542) and await stand(630),"turn east onto the inspection stoop"):return
	if not verify(await walk(687) and await stand(734),"the next broad shoulder interrupts the descent"):return
	if not verify(await walk(593) and await stand(821),"step off the bank-side stone shoulder onto dry mud"):return
	if not verify(await clear_patrol("dry_bank_grub"),"use the sidearm on the exposed bank patrol"):return
	var hp := host.active.controller.actor_resources.health.current
	if not verify(await walk(757) and await stand(916), "follow the broken deck east to the outlet stair"): return
	# Multi-hit fights change the patrol phase. Watch the bank before dropping.
	var scout: EnemyActor = host.active.room.enemies.silt_channel_scout
	for frame in 180:
		if scout.motor.position.x > 730: break
		await physics_frame
	if not verify(await walk(690) and await stand(990), "descend onto the lower right bank beneath the gallery"): return
	if not verify(host.active.controller.actor_resources.health.current==hp and not host.active.room.enemies.silt_channel_scout.health.terminal,"the arrival is safe before engaging the lower scout"): return
	if not verify(await clear_patrol("silt_channel_scout"), "fight the fixed five-coin scout on the lower right dry bank"): return
	if not verify(host.active.state.value.receipts.has("income:enemy:P19/silt_channel_scout:cycle:1"), "the lower scout records its own world drop source"): return
	if not verify(await walk(579) and await stand(1025), "follow the watercourse back west through the lower right quadrant"): return
	if not verify(await walk(531) and await stand(1052), "reach the middle of the channel at the base of the headwall"): return
	touch.move(-1)
	touch.jump(true)
	await ticks(64)
	touch.jump(false)
	touch.move(0)
	if not verify(await stand(1052) and absf(host.active.player.position.x - 404)<4, "an ordinary jump fails against the uphill face and settles on the same flat bank"): return
	if not verify(host.active.controller.actor_resources.health.current==hp, "missing the ascent causes no damage"): return
	if not verify(await jump(344,835,Vector2(.62,1),12), "retry immediately from the foot of the weir and recoil onto its crown"): return
	if not verify(await walk(260) and await stand(939), "drop along the west shoulder to its dry retry notch"): return
	if not verify(await walk(179) and await stand(1000), "aim across the small gap onto the clean inside of the briar shelf"): return
	if not verify(host.active.controller.actor_resources.health.current==hp and await touch_outer_briar(), "running past the clean landing into the briar costs one point"): return
	await ticks(65)
	if not verify(await stand(939) and absf(host.active.player.position.x-261)<3, "the missed outlet approach resets at the western shoulder"): return
	if not verify(await walk(178) and await stand(1000) and await walk(221) and await cross("P20","d331"), "the corrected descent enters the physical P20 drain"): return
	touch.jump(true)
	if not verify(await cross("P19","d331") and await stand(1092), "jump back from P20 to its supported receiving sill"): return
	if not verify(await walk(254) and await jump(182,1000), "return to the clear inside of the thorn shelf"): return
	if not verify(await touch_outer_briar(), "running into the briar also costs one point on the return"): return
	await ticks(65)
	if not verify(await stand(1092) and absf(host.active.player.position.x-273)<3, "returning from P20 uses the nearest safe receiving sill"): return
	var return_health := host.active.controller.actor_resources.health.current
	if not verify(await walk(254) and await jump(182,1000) and await jump(261,939), "step up both banks to regain the dry notch"): return
	if not verify(await walk(254) and await jump(337,835), "regain the top of the broad central weir"): return
	if not verify(await walk(532) and await stand(1052), "drop east from the headwall and regain the central wet bank"): return
	touch.move(1)
	await ticks(22)
	touch.move(0)
	if not verify(await stand(1052) and host.active.player.position.x<560, "holding forward against a vertical riser gains no height"): return
	if not verify(await jump(580,1025) and await jump(686,990), "cross the lower right bed in the other direction"): return
	if not verify(await jump(761,916) and await jump(689,821), "scale the two eastern quays to the upper bank"): return
	if not verify(await walk(576) and await jump(699,734) and await jump(598,630) and await walk(529), "climb the high bank back to the daylight shaft"): return
	touch.jump(true)
	await ticks(16)
	if not verify(await walk(461) and await stand(520), "settle in the original intake sill"): return
	touch.jump(false)
	await ticks(4)
	if not verify(await ascend_intake(), "regain daylight along the inspection shelves"):return
	touch.jump(true)
	if not verify(await cross("P02","d330"), "the optional branch returns to its original well"): return
	verify(host.active.controller.actor_resources.health.current==return_health, "the corrected return reaches P02 without another hit")

func run() -> void:
	root.add_child(host)
	await ticks(8)
	host.room_changed.connect(rebind)
	if host.active!=null: rebind("")
	await route()
	if host.active!=null: await host.active.audio_service.shutdown()
	host.free()
	await ticks(3)
	print("PLAINS P19 failures=",failures," checks=",checks)
	quit(1 if failures else 0)
