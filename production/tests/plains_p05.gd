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
	var hp := host.active.controller.actor_resources.health.current
	var gold: int = host.active.services.ledger().gold
	if not verify(not host.active.controller.traversal.wall_enabled and host.active.room.enemies.is_empty(),"the pre-W fork is quiet"): return
	if not verify(await walk(870) and await stand(420),"stand directly over the post alcove on the main road"): return
	await use_chest()
	if not verify(not host.active.state.has("income:scatter22_P05") and not host.active.state.value.receipts.has("income:scatter22_P05"),"interacting on the upper path does not open the chest below"): return
	if not verify(await walk(681) and await stand(516),"walking past the first gap leads to the lower lookout"): return
	if not verify(await walk(578) and await stand(594) and await walk(496) and await stand(626),"follow the descent toward the forest"): return
	if not verify(await walk(356) and await side("F01","d222",-1) and await stand(746),"the low road enters the real F01 forecourt without W"): return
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
	if not verify(await walk(501) and await stand(626) and await jump(578,594) and await jump(679,516),"climb back from the low road to the fork"): return
	if not verify(await walk(741) and await stand(609),"turn back east under the old road to the takeoff shoulder"): return
	if not verify(await walk(793) and await stand(669),"stepping off the shoulder falls harmlessly into the bottom of the alcove"): return
	await use_chest()
	if not verify(not host.active.state.value.receipts.has("income:scatter22_P05"),"the bottom of the alcove is outside opening range"): return
	if not verify(await jump(743,609) and await jump(871,534),"return to the shoulder and jump across onto the post's actual shelf"): return
	await use_chest()
	if not verify(host.active.state.value.receipts.has("income:scatter22_P05"),"actively open the post chest on its shelf"): return
	if not verify(await walk(899) and await walk(847) and await walk(878),"collect the six physical coins in the alcove"):return
	await ticks(16)
	if not verify(host.active.services.ledger().gold==gold+6,"receive precisely the six fixed coins"): return
	await use_chest()
	if not verify(host.active.services.ledger().gold==gold+6 and host.active.services.ledger().get("drops",{}).is_empty(),"opening again cannot issue a second batch"): return
	if not verify(await walk(789) and await stand(669) and await jump(742,609) and await jump(669,516),"leave the cul-de-sac and return to the fork"): return
	if not verify(await jump(771,420) and await walk(737),"ordinary jump back onto the high road"): return
	if not verify(await jump(556,324) and await jump(383,221),"follow successive grass benches to the wind chime"): return
	if not verify(await walk(432) and await jump(558,137),"turn east from the chime onto the upper road"):return
	if not verify(await walk(611),"reach the east shoulder beneath the upper pass"): return
	touch.move(-1)
	touch.jump(true)
	if not verify(await cross("P06","d005") and await stand(958),"turn through the top opening and land on the P06 road"):return
	if not verify(await walk(548) and await cross("P05","d005") and await stand(60),"drop back into the same P05 upper pass"):return
	if not verify(await walk(602) and await stand(137) and await walk(469) and await stand(324),"descend from town back into the fork"):return
	if not verify(await walk(675) and await stand(516) and await jump(771,420) and await side("P04","d004",1),"walk back east to P04 through the registered seam"):return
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
