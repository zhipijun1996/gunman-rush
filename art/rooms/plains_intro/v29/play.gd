extends SceneTree
## Physically drive the shipped host via the same viewport contacts as a phone.
## The P02 and P03 standalone takes open their real receiving entrance after
## the filmed character has picked up the real P01 weapon in the same session.
const Touch := preload("res://tests/plains_touch_driver.gd")
var touch := Touch.new()
var shell: WorldShell
var host: WorldGameHost
var failed := false

func _initialize() -> void:
	run.call_deferred()

func wait_ticks(count: int) -> void:
	for i in count: await physics_frame

func session_changed(_id: String) -> void:
	touch.attach(host.active)

func mark(id: String) -> void:
	print("V29_FRAME ",id," ",Engine.get_process_frames()," ",host.active.room.room_id," ",host.active.player.position)

func still(name: String) -> void:
	mark(name)
	var folder := OS.get_environment("ROOM_REVIEW_STILLS")
	if folder.is_empty(): return
	var path := folder.path_join(host.active.room.room_id+"-"+name+".png")
	RenderingServer.frame_post_draw.connect(func():
		if root.get_texture().get_image().save_png(path) != OK:
			check(false,"could not write the native camera frame "+name)
	,CONNECT_ONE_SHOT)

func check(condition: bool, message: String) -> bool:
	if not condition:
		failed = true
		printerr("V29_FAIL ",message," room=",host.active.room.room_id," player=",host.active.player.position)
	return condition

func walk_to(x: float, limit := 300) -> bool:
	var actor := host.active.player
	var direction := signf(x-actor.position.x)
	touch.move(direction)
	for i in limit:
		if not is_instance_valid(actor) or host.active.player != actor: break
		if direction*(x-actor.position.x) <= 1:
			touch.move(0)
			return true
		await physics_frame
	touch.move(0)
	return check(false,"walk to x=%.1f" % x)

func land(y: float, limit := 150) -> bool:
	for i in limit:
		if host.active.player.is_on_floor() and absf(host.active.player.position.y-y)<2.5: return true
		await physics_frame
	return check(false,"stand at y=%.1f" % y)

func interact() -> void:
	touch.tap(touch.controls.interact_center)
	await wait_ticks(5)

func vault(x: float, y: float, shoot := Vector2.ZERO, launch_ticks := 8) -> bool:
	touch.move(signf(x-host.active.player.position.x))
	touch.jump(true)
	await wait_ticks(launch_ticks)
	if not shoot.is_zero_approx(): touch.fire(shoot)
	var reached := await walk_to(x)
	touch.jump(false)
	return reached and await land(y)

func collect_weapon() -> bool:
	var session := host.active
	if not check(session.room.room_id=="P01" and not session.state.has("gun") and session.opening != null,"P01 needs a fresh unarmed opening"): return false
	mark("wake")
	for i in 180:
		if session.controller.active and session.player.is_on_floor(): break
		await physics_frame
	if not await walk_to(session.opening.global_position.x): return false
	await wait_ticks(12)
	await interact()
	if not check(session.state.has("gun") and session.controller.shoot_ability.enabled,"touch interaction picked up the gun"): return false
	mark("gun")
	await wait_ticks(28)
	return true

func p01() -> void:
	if not await walk_to(668): return
	touch.jump(true)
	await wait_ticks(7)
	touch.fire(Vector2.DOWN)
	await wait_ticks(30)
	touch.jump(false)
	if not await land(342): return
	mark("loft")
	if not await walk_to(694): return
	var gold: int = host.active.services.ledger().gold
	await interact()
	await wait_ticks(20)
	if not await walk_to(739) or not await walk_to(597) or not await walk_to(692): return
	if not check(host.active.services.ledger().gold==gold+5,"the opened high chest paid five collected coins"): return
	mark("chest")
	var elements := host.active.room.element_runtime.nodes
	var wheel: WorldOrbitDrive = elements["field_wheel/drive"]
	var deck: WorldMovingPlatform = elements["field_wheel/carrier_0"]
	var bell: WorldElementSwitch = elements["field_wheel/bell"]
	var lamp: WorldLocalLight = elements.landing_lamp
	if not check(not wheel.motion_running and not lamp.active,"the unmanned wheel and the east lamp start at rest"): return
	if not await walk_to(732): return
	await wait_ticks(10)
	touch.fire(host.active.player.position.direction_to(bell.position))
	await wait_ticks(20)
	if not check(wheel.motion_running,"the aimed shot started the windmill"): return
	if not await walk_to(745): return
	touch.move(1)
	touch.jump(true)
	for i in 110:
		await physics_frame
		if i==11: touch.fire(Vector2(-1,.5))
		if deck.carries_player(): break
		if i>=35:
			var distance := deck.position.x-host.active.player.position.x
			touch.move(signf(distance) if absf(distance)>3 else 0)
	touch.move(0)
	touch.jump(false)
	if not check(deck.carries_player(),"recoil landed on the moving windmill board"): return
	var photographed := false
	for i in 420:
		await physics_frame
		if not photographed and deck.position.x>1102:
			still("wheel_ride")
			photographed = true
		if deck.carries_player() and deck.position.x>1186 and deck.position.y<=350: break
	if not check(deck.carries_player() and photographed,"rider travelled to the eastern side on the turning deck"): return
	if not await vault(1278,282): return
	if not check(not lamp.active,"the landing lamp is dark before the pressure plate"): return
	await wait_ticks(8)
	still("lookout_before")
	await wait_ticks(4)
	if not await walk_to(1334): return
	await wait_ticks(29)
	if not check(lamp.active,"the lookout pressure plate illuminated the eastern landing"): return
	still("lookout")
	await wait_ticks(21)
	var landing := FixedWorldProvider.point(host.active_doc.sites.east_landing.at)
	if not await walk_to(landing.x) or not await land(558): return
	if not check(lamp.active,"the landing signal remains lit for the descent"): return
	still("east_landing")
	await wait_ticks(16)
	mark("east_field")

func p02() -> void:
	mark("field")
	if not await walk_to(351) or not await land(413.8593): return
	await wait_ticks(27)
	still("west_bank")
	await wait_ticks(4)
	if not await vault(680,413.8593,Vector2(-1,.55),11): return
	if not check(host.lesson_progress.has("landed"),"backward shot and a real landing rang the bell"): return
	await wait_ticks(12)
	still("bell")
	await wait_ticks(22)
	for tread: Vector2 in [Vector2(805,478),Vector2(835,530),Vector2(865,582),Vector2(896,646)]:
		if not await walk_to(tread.x) or not await land(tread.y): return
	await wait_ticks(20)
	if not await walk_to(960): return
	for i in 140:
		if host.active.room.room_id=="P19" and not host.crossing: break
		await physics_frame
	if not check(host.active.room.room_id=="P19" and not host.crossing,"the drainage shaft reaches P19"): return
	if not await land(float(host.active_doc.exits.d330.spawn[1])): return
	touch.jump(true)
	for i in 150:
		if host.active.room.room_id=="P02" and not host.crossing: break
		await physics_frame
	touch.jump(false)
	if not check(host.active.room.room_id=="P02" and not host.crossing,"jump back through the well"): return
	if not await land(786.8593): return
	await wait_ticks(24)
	still("well_wall")
	await wait_ticks(22)
	mark("well_return")

func switchback(takeoff: float,x: float,surface: float) -> bool:
	if not await walk_to(takeoff): return false
	touch.jump(true)
	await wait_ticks(10)
	var reached := await walk_to(x)
	await wait_ticks(13)
	touch.jump(false)
	return reached and await land(surface-18)

func wait_for_hoist(haul: WorldMovingPlatform, dock: int) -> bool:
	for i in 240:
		await physics_frame
		if is_equal_approx(haul.dock_progress,float(dock)): return true
	return check(false,"carrier did not reach dock "+str(dock))

func wind_exit(x: float, surface: float, photograph := false) -> bool:
	var risen := false
	var saved := false
	for i in 240:
		await physics_frame
		var body := host.active.player
		if body.wind_velocity.y < -100.0 and body.velocity.y < -120.0: risen = true
		if photograph and risen and not saved and body.position.y<surface+100:
			still("updraft")
			saved = true
		if risen and body.position.y < surface-72.0: break
	if not check(risen,"wind accelerated the player upwards"): return false
	if not await walk_to(x): return false
	touch.jump(false)
	return await land(surface-18)

func p03() -> void:
	mark("ravine")
	if not await switchback(148,239,1272): return
	var gold: int = host.active.services.ledger().gold
	await interact()
	if not check(host.active.services.ledger().gold==gold+5,"collected the actual ravine coins"): return
	still("loading_bank")
	await wait_ticks(4)
	var haul: WorldMovingPlatform = host.active.room.element_runtime.nodes.field_haul
	if not check(haul.dock_progress==1 and not haul.carries_player(),"start with the hoist across the gorge"): return
	if not await walk_to(305) or not await land(1254): return
	await interact()
	if not await wait_for_hoist(haul,0): return
	if not await walk_to(407) or not await land(1254): return
	if not check(haul.carries_player(),"both feet aboard the waiting hay cart"): return
	await interact()
	for i in 210:
		await physics_frame
		if haul.dock_progress>0.43: break
	if not check(haul.dock_progress>0.43 and haul.dock_progress<0.8 and haul.carries_player(),"riding the moving hoist"): return
	still("hoist")
	if not await wait_for_hoist(haul,1) or not await land(926): return
	if not await walk_to(241) or not await land(926): return
	var guard: EnemyActor = host.active.room.enemies.ridge_watch_sentry
	touch.fire(host.active.player.position.direction_to(guard.motor.position+Vector2(0,4)))
	await wait_ticks(31)
	if not check(guard.health.terminal,"cleared the guard on the unloading quay"): return
	if not await walk_to(267) or not await land(926): return
	await wait_ticks(36)
	still("unloading_quay")
	await wait_ticks(3)
	if not await switchback(281,213,820): return
	if not await walk_to(235): return
	touch.move(1)
	touch.jump(true)
	await wait_ticks(10)
	touch.fire(Vector2(-1,.12))
	if not await walk_to(433): return
	if not await wind_exit(326,504,true): return
	still("windbreak")
	await wait_ticks(21)
	if not await walk_to(347): return
	touch.move(1)
	touch.jump(true)
	if not await walk_to(426): return
	if not await wind_exit(330,283): return
	if not await switchback(258,191,168): return
	if not await walk_to(52) or not await land(150): return
	if not check(not host.active.controller.traversal.wall_enabled,"first-visit hoist and wind route without W"): return
	await wait_ticks(40)
	still("west_road")
	await wait_ticks(16)
	mark("old_road")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=1 or args[0] not in ["P01","P02","P03"]:
		printerr("Expected P01, P02 or P03")
		quit(1)
		return
	var id := args[0]
	var scene: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	shell = scene.instantiate()
	root.add_child(shell)
	for i in 10: await process_frame
	var begin := shell.page_host.find_child("BeginAdventure",true,false) as Button
	if begin==null:
		printerr("Title has no New Game button")
		shell.queue_free()
		await process_frame
		await process_frame
		quit(1)
		return
	var pos := begin.get_global_rect().get_center()
	touch.viewport = root
	touch.finger(Touch.USE,pos,true)
	await wait_ticks(3)
	touch.lift(Touch.USE)
	for i in 4: await process_frame
	host = shell.world
	if host==null or host.active==null:
		printerr("Could not start through the title: ",shell.page," ",shell.notice.text if shell.notice else "")
		shell.queue_free()
		await process_frame
		await process_frame
		quit(1)
		return
	host.room_changed.connect(session_changed)
	session_changed("P01")
	if await collect_weapon():
		if id!="P01":
			host.enter_room(id,"d001" if id=="P02" else "d002")
			await wait_ticks(6)
		if check(host.active.room.room_id==id and host.last_error.is_empty(),"take starts at the receiving entrance"):
			if id=="P01": await p01()
			elif id=="P02": await p02()
			else: await p03()
	await wait_ticks(16)
	check(await preload("res://tests/world_audio_cleanup.gd").drain(shell),"closed room, music and ambience playback")
	if not failed: print("V29_PLAY ",id," failures=0")
	shell.queue_free()
	await process_frame
	await process_frame
	quit(1 if failed else 0)
