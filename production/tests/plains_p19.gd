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
		touch.fire(host.active.player.position.direction_to(grub.motor.position))
		await ticks(28)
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
	var samples := [Vector2(360,78),Vector2(462,188),Vector2(607,292),Vector2(493,379),
		Vector2(674,474),Vector2(613,548),Vector2(499,583),Vector2(452,610),
		Vector2(394,664),Vector2(264,393),Vector2(184,497),Vector2(89,558),
		Vector2(194,650),Vector2(56,650),Vector2(355,595),Vector2(416,595)]
	var space := host.active.player.get_world_2d().direct_space_state
	for surface: Vector2 in samples:
		var query := PhysicsRayQueryParameters2D.create(surface+Vector2.UP*3, surface+Vector2.DOWN*3, 1, [host.active.player.get_rid()])
		var hit := space.intersect_ray(query)
		verify(not hit.is_empty() and hit.normal.is_equal_approx(Vector2.UP) and hit.position.distance_to(surface)<0.1,"flat physical foot contact at "+str(surface))

func route() -> void:
	if not verify(host.active!=null,"registered game starts"):return
	if not verify(await preload("plains_start_input.gd").take_ground_gun(host),"obtain the opening gun"):return
	host.enter_room("P02","d330")
	await ticks(8)
	if not verify(await stand(786.8593) and await walk(960) and await cross("P19","d330"),"fall down the physical P02 drain"):return
	if not verify(await stand(60) and not host.active.controller.traversal.wall_enabled,"ordinary upper sill before W"):return
	check_floor_normals()
	touch.jump(true)
	if not verify(await cross("P02","d330"),"an ordinary jump from the first sill returns immediately"):return
	if not verify(await walk(960) and await cross("P19","d330") and await stand(60),"re-enter after turning back"):return
	if not verify(await walk(462) and await stand(170),"turn east onto the inspection stoop"):return
	if not verify(await walk(607) and await stand(274),"the next broad shoulder interrupts the descent"):return
	if not verify(await walk(513) and await stand(361),"step off the bank-side stone shoulder onto dry mud"):return
	if not verify(await clear_patrol("dry_bank_grub"),"use the sidearm on the exposed bank patrol"):return
	var hp := host.active.controller.actor_resources.health.current
	if not verify(await walk(677) and await stand(456), "follow the broken deck east to the outlet stair"): return
	if not verify(await walk(610) and await stand(530), "descend onto the lower right bank beneath the gallery"): return
	if not verify(host.active.controller.actor_resources.health.current==hp and not host.active.room.enemies.silt_channel_scout.health.terminal,"the arrival is safe before engaging the lower scout"): return
	if not verify(await clear_patrol("silt_channel_scout"), "fight the fixed five-coin scout on the lower right dry bank"): return
	if not verify(host.active.state.value.receipts.has("income:enemy:P19/silt_channel_scout:cycle:1"), "the lower scout records its own world drop source"): return
	if not verify(await walk(499) and await stand(565), "follow the watercourse back west through the lower right quadrant"): return
	if not verify(await walk(451) and await stand(592), "reach the middle of the channel at the base of the headwall"): return
	touch.move(-1)
	touch.jump(true)
	await ticks(100)
	touch.jump(false)
	touch.move(0)
	if not verify(host.active.player.position.y>480 and host.active.player.position.x>305, "a full unassisted jump cannot reach the headwall"): return
	if not verify(await walk(397) and await stand(646), "the missed ascent settles in the central backwater"): return
	if not verify(host.active.controller.actor_resources.health.current==hp, "the recovery basin is safe"): return
	await ticks(115)
	if not verify(await jump(396,577), "jump onto the loose silt board"): return
	if not verify(await stand(646), "a long pause collapses the loose board back onto soft silt"): return
	touch.jump(true)
	await ticks(11)
	if not verify(await walk(448) and await stand(592), "vault the bank-side socket and return directly to the dry launch bank"): return
	touch.jump(false)
	await ticks(4)
	if not verify(await jump(264,375,Vector2(.62,1),12), "recoil from the central channel onto the broad weir"): return
	if not verify(await walk(180) and await stand(479), "drop along the west shoulder to its dry retry notch"): return
	if not verify(await walk(99) and await stand(540), "aim across the small gap onto the clean inside of the briar shelf"): return
	if not verify(host.active.controller.actor_resources.health.current==hp and await touch_outer_briar(), "running past the clean landing into the briar costs one point"): return
	await ticks(65)
	if not verify(await stand(479) and absf(host.active.player.position.x-181)<3, "the missed outlet approach resets at the western shoulder"): return
	if not verify(await walk(98) and await stand(540) and await walk(141) and await cross("P20","d331"), "the corrected descent enters the physical P20 drain"): return
	touch.jump(true)
	if not verify(await cross("P19","d331") and await stand(632), "jump back from P20 to its supported receiving sill"): return
	if not verify(await walk(174) and await jump(102,540), "return to the clear inside of the thorn shelf"): return
	if not verify(await touch_outer_briar(), "running into the briar also costs one point on the return"): return
	await ticks(65)
	if not verify(await stand(632) and absf(host.active.player.position.x-193)<3, "returning from P20 uses the nearest safe receiving sill"): return
	var return_health := host.active.controller.actor_resources.health.current
	if not verify(await walk(174) and await jump(102,540) and await jump(181,479), "step up both banks to regain the dry notch"): return
	if not verify(await walk(174) and await jump(257,375), "regain the top of the broad central weir"): return
	if not verify(await walk(452) and await stand(592), "drop east from the headwall and regain the central wet bank"): return
	touch.move(1)
	await ticks(22)
	touch.move(0)
	if not verify(await stand(592) and host.active.player.position.x<480, "holding forward against a vertical riser gains no height"): return
	if not verify(await jump(500,565) and await jump(606,530), "cross the lower right bed in the other direction"): return
	if not verify(await jump(681,456) and await jump(609,361), "scale the two eastern quays to the upper bank"): return
	if not verify(await walk(496) and await jump(619,274) and await jump(518,170) and await walk(449), "climb the high bank back to the daylight shaft"): return
	touch.jump(true)
	await ticks(16)
	if not verify(await walk(381) and await stand(60), "settle in the original intake sill"): return
	touch.jump(false)
	await ticks(4)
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
