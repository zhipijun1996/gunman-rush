extends SceneTree
## Start with the ordinary P01 ground gun, then walk in from the real P06 border.
var media_path:=OS.get_environment("P07_REPLAY_OUTPUT")
var shell:WorldShell
var host:WorldGameHost
var t:=preload("res://tests/plains_touch_driver.gd").new()
var failures:=0
var frames:=0
var recording:=false
var events:Array[Dictionary]=[]
func _initialize()->void:run.call_deferred()
func ticks(n:int)->void:
	for i in n:await physics_frame
func time_step()->void:frames+=1
func check(value:bool,label:String)->bool:
	var s:=host.active
	print("P07 ",label," ",value," ",s.room.room_id," ",s.player.position," ",host.last_error)
	if not value:failures+=1
	return value
func mark(key:String)->void:
	var s:=host.active
	var hp:float=s.controller.actor_resources.health.current
	events.append({"key":key,"frame":frames,"movie_frame":Engine.get_process_frames(),"room":s.room.room_id,"position":[s.player.position.x,s.player.position.y],"hp":hp,"score":str((shell.get_node("WorldAudio") as PlayableWorldAudio).music.requested_track)})
	if recording:RenderingServer.frame_post_draw.connect(write_still.bind(key),CONNECT_ONE_SHOT)
func write_still(key:String)->void:
	root.get_texture().get_image().save_png(media_path+"/"+key+".png")
func walk(x:float)->bool:
	var s:=host.active
	var axis:=signf(x-s.player.position.x)
	t.move(axis)
	for i in 460:
		if not is_instance_valid(s) or s!=host.active:break
		if (x-s.player.position.x)*axis<=1:t.move(0);return true
		await physics_frame
	t.move(0);return false
func land(foot:float)->bool:
	for i in 140:
		await physics_frame
		if host.active.player.is_on_floor() and absf(host.active.player.position.y+18-foot)<2:return true
	return false
func cross(id:String,axis:float,door:String)->bool:
	t.move(axis)
	for i in 240:
		await physics_frame
		if host.active.room.room_id==id and not host.crossing:
			t.move(0)
			t.attach(host.active)
			return host.last_error.is_empty() and host.active.state.value.entry==door
	t.move(0);return false
func vault(x:float,foot:float,aim:=Vector2.ZERO,delay:=14)->bool:
	t.move(signf(x-host.active.player.position.x));t.jump(true)
	await ticks(delay)
	if aim!=Vector2.ZERO:t.fire(aim)
	var reached:=await walk(x);t.jump(false)
	return reached and await land(foot)
var fight:WorldRoomEncounter
var west:WorldElementGate
var east:WorldElementGate
var wave_gap:=0
var gap_leaks:=0

func record_damage(results:Array[DamageResult])->void:
	for result:DamageResult in results:
		if result.hp_lost>0:
			print("HIT ",result.request.source_id," -> ",result.request.target_id," hp_lost=",result.hp_lost," player=",host.active.player.position)
func clock_arena()->void:
	if not is_instance_valid(fight) or not is_instance_valid(west) or fight.next_wave!=1 or not fight.battle_active():return
	var session:=host.active
	for id:String in fight.waves[0]:
		if not session.room.enemies.has(id) or not session.room.enemies[id].health.terminal:return
	wave_gap+=1
	if not sealed():gap_leaks+=1

func sealed()->bool:
	return not west.active and not east.active and west.body.collision_layer!=0 and east.body.collision_layer!=0

func raised()->bool:
	return west.active and east.active and west.body.collision_layer==0 and east.body.collision_layer==0

func approach()->bool:
	shell=load("res://game/application/world_shell.tscn").instantiate()
	shell.storage=PlayableWorldSave.new()
	shell.storage.configure_world("user://p07_arena_%s.json"%Time.get_ticks_usec(),false)
	root.add_child(shell)
	await ticks(12)
	shell.request_new_game()
	await ticks(8)
	host=shell.world
	if host==null:
		printerr("P07 WorldShell failed to start the isolated save")
		failures+=1
		return false
	if not check(await preload("res://tests/plains_start_input.gd").take_ground_gun(host),"ordinary initial gun acquired on foot"):return false
	return await start_at_p06()

func start_at_p06()->bool:
	host.enter_room("P06","d006")
	await ticks(12)
	t.attach(host.active)
	if not check(host.active.room.room_id=="P06" and await land(852),"stand on the P06 road to the arena"):return false
	if not physics_frame.is_connected(time_step):physics_frame.connect(time_step)
	await mark("approach")
	return await enter_vestibule()

func enter_vestibule()->bool:
	if not check(await cross("P07",1,"d006") and await land(502),"enter the untouched west vestibule from P06"):return false
	var session:=host.active
	fight=session.encounters.front()
	var arena:Dictionary=host.active_doc.sites.enc_P07.arena
	west=session.room.element_runtime.nodes[arena.entry_gate]
	east=session.room.element_runtime.nodes[arena.exit_gate]
	return check(west.active and not east.active and not fight.battle_active() and session.room.enemies.is_empty(),"west approach is open and town end shut before crossing the trigger")

func begin_fight()->bool:
	if not check(await walk(512) and await land(576),"approach the sunken loading lane before either shutter closes"):return false
	if not check(await vault(625,516),"ordinary jump onto the safe forecourt overlooking the wagon road"):return false
	await mark("forecourt")
	if not await walk(825):return check(false,"walk fully inside the courtyard")
	await ticks(3)
	return check(sealed() and fight.battle_active(),"entry registers a first grounded commitment and closes both physical bodies")

func press_gate(gate:WorldElementGate,direction:float)->bool:
	var hit:=false
	var session:=host.active
	t.move(direction)
	for frame in 55:
		await physics_frame
		if not is_instance_valid(session) or host.active!=session:break
		for j in session.player.get_slide_collision_count():
			if session.player.get_slide_collision(j).get_collider()==gate.body:hit=true
		if hit:
			await ticks(8)
			break
	t.move(0)
	return hit and is_instance_valid(session) and session==host.active

func wait_wave(number:int)->bool:
	for i in 180:
		if not sealed():return false
		if fight.next_wave==number:
			for id:String in fight.waves[number-1]:
				if not host.active.room.enemies.has(id):return false
				var actor: EnemyActor = host.active.room.enemies[id]
				var expected := 14 if id == "ridge_lookout" else 9
				if not check(actor.health.capacity == expected, "wave health "+id+" "+str(actor.health.capacity)): return false
			return true
		await physics_frame
	return false

func fire_on(id:String)->bool:
	var s:=host.active
	var actor:EnemyActor=s.room.enemies[id]
	for i in 6:
		if actor.health.terminal:return true
		t.fire(s.player.position.direction_to(actor.motor.position))
		await ticks(22)
		if not is_instance_valid(s) or host.active != s or not is_instance_valid(actor): return false
		print("SHOT ",id," player=",s.player.position," enemy=",actor.motor.position," HP=",actor.health.current," hero=",s.controller.actor_resources.health.current)
	return actor.health.terminal

func take_wave_one()->bool:
	if not check(await walk(936) and await land(616),"move off the entry shoulder into the first firing lane"):return false
	if not check(await fire_on("coach_road_grub"),"shoot the first patrol through the low west lane"):return false
	if not check(await walk(1110) and await land(616),"walk across the former freight plinth at the same floor elevation"):return false
	await mark("middle")
	if not check(await walk(1162) and await land(616),"walk along the continuous yard floor to confront the east patrol"):return false
	var scout:EnemyActor=host.active.room.enemies.east_road_grub
	for i in 120:
		if scout.motor.position.x<=1198:break
		await physics_frame
	if not check(await fire_on("east_road_grub"),"shoot the first east patrol as it returns along the center"): return false
	return check(await walk(1147) and await land(616),"use the reinforcement warning to take the safe ground between the two arrival markers")

func cross_with_shuttle()->bool:
	var s:=host.active
	var actor:EnemyActor=s.room.enemies.ridge_lookout
	var reserve:EnemyActor=s.room.enemies.reserve_grub
	var hopper:EnemyActor=s.room.enemies.yard_hopper
	if not check(fight.waves[1].size()==3 and not hopper.health.terminal and hopper.motor.position.distance_to(s.player.position)>95,
			"third reinforcement announces its landing away from the current player"):return false
	print("RESERVE SPAWN reserve=",reserve.motor.position," player=",s.player.position," previous=",s.room.enemies.east_road_grub.motor.position)
	if not check(reserve.motor.position.distance_to(s.player.position)>65 and reserve.motor.position.distance_to(s.room.enemies.east_road_grub.motor.position)>35,"reinforcement arrives clear of the player and fallen first patrol"):return false
	if not check(await walk(1176) and await land(616),"take the near firing lane as the reinforcement approaches from the gunner's step"):return false
	await mark("decision")
	if not check(await vault(1335,453,Vector2(-.52,1),15),"recoil over the reinforcement to reach the lookout"):return false
	await mark("crossfire")
	t.fire(s.player.position.direction_to(actor.motor.position))
	await ticks(9)
	if not check(await walk(1221) and await land(616),"first high shot carries the player back into the shared low landing"):return false
	print("LOW PRESSURE player=",s.player.position," reserve=",reserve.motor.position," hero=",s.controller.actor_resources.health.current)
	if not check(reserve.motor.position.x>=1146 and reserve.motor.position.distance_to(s.player.position)<90 and not reserve.health.terminal,"the active ground reserve patrols the actual fallback landing"):return false
	await mark("contested_landing")
	if not check(await vault(1090,616),"jump west across the reserve on the unbroken low floor"):return false
	if not check(await fire_on("yard_hopper"),"aim across the opened center to stop the west jumper before boarding"):return false
	if not check(await walk(1100) and await land(616), "retreat across the open center while the lookout and reserve still cover the lane"):return false
	var shuttle: WorldShotRail = s.room.element_runtime.nodes.weighyard_shuttle
	t.jump(true)
	await ticks(15)
	t.fire(Vector2.DOWN)
	await ticks(14)
	var reached := await walk(1006)
	t.jump(false)
	if not check(reached and await land(445) and shuttle.carries_player(), "recoil vertically outside the endplate, then move across the cargo deck to board"):return false
	await mark("board")
	if not await ride(shuttle, 1, true): return false
	if not check(not reserve.health.terminal and not actor.health.terminal, "shuttle crosses the low patrol below the living gunner"): return false
	await mark("shuttle")
	return true

func take_wave_two() -> bool:
	if not await cross_with_shuttle(): return false
	var s := host.active
	var actor: EnemyActor = s.room.enemies.ridge_lookout
	var shuttle: WorldShotRail = s.room.element_runtime.nodes.weighyard_shuttle
	# The inclined delivery rail stops above the gunner. The right rim is
	# an unobstructed firing perch; each recoil still has the deck behind it.
	var health_before := s.controller.actor_resources.health.current
	for shot in 5:
		if actor.health.terminal: break
		if not check(await walk(1274) and shuttle.carries_player(), "take the eastern half of the delivery deck above the high guard"): return false
		t.jump(true)
		await ticks(8)
		t.fire(s.player.position.direction_to(actor.motor.position))
		t.jump(false)
		if not await land(389):return check(false,"land back on the shuttle after an aimed deck shot")
		print("PERCH SHOT ",s.player.position," target=",actor.motor.position," hp=",actor.health.current)
	if not check(actor.health.terminal and shuttle.carries_player(), "defeat the high lookout without landing on its bank or entering contact range"):return false
	await mark("gunner_bank")
	if not check(s.controller.actor_resources.health.current==health_before,"stay above contact and fan fire for the complete perched exchange"):return false
	if not check(await walk(1198) and shuttle.carries_player(),"cross the delivery deck to shoot the return plate"):return false
	if not await ride(shuttle, 0):return false
	if not check(await walk(1083) and await land(616),"dismount directly onto the continuous center floor"):return false
	if not check(await walk(1100) and await fire_on("reserve_grub"),"fire across the open yard to defeat the east reinforcement"):return false
	if not check(await walk(1199) and await land(616) and await vault(1281,547) and await vault(1351,453), "regain the short east return road"): return false
	return true

func ride(shuttle: WorldShotRail, stop: int, steer := false) -> bool:
	var direction := 1 if stop == 1 else -1
	t.fire(Vector2(direction,0))
	t.move(direction)
	await ticks(8)
	t.move(0)
	for frame in 130:
		await physics_frame
		if shuttle.station == stop:
			break
		if steer:
			var offset := host.active.player.position.x-shuttle.position.x
			t.move(1 if offset < -18 else (-1 if offset > 18 else 0))
	t.move(0)
	print("SHUTTLE station=",shuttle.station," destination=",shuttle.destination," player=",host.active.player.position," carrier=",shuttle.position," hits=",shuttle.hit_packets.size())
	return check(shuttle.station == stop and shuttle.carries_player(), "shoot endplate and ride moving cargo deck to stop %d" % stop)

func play()->void:
	if not await approach():return
	physics_frame.connect(clock_arena)
	host.active.policy.batch_resolved.connect(record_damage)
	if not await begin_fight():return
	await mark("lock")
	if not check(await press_gate(west,-1),"actually push west against the entry gate while both exits remain sealed"):return
	await mark("west_blocked")
	if not check(await wait_wave(1),"bell warning followed by the first live group"):return
	await mark("first_wave")
	if not await take_wave_one():return
	if not check(await wait_wave(2) and wave_gap>0 and gap_leaks==0,"both gates stay closed throughout the between-wave interval"):return
	await mark("second_wave")
	if not await take_wave_two():return
	await ticks(12)
	var s:=host.active
	if not check(raised() and not s.state.has("encounter_P07_clear") and s.services.ledger().gold==0,"arena opens before the separate victory confirmation and payment"):return
	await mark("arena_open")
	if not check(await walk(1864) and await land(578),"walk through the raised east shutter toward the signal bell"):return
	await mark("confirm");await ticks(18)
	t.interact();await ticks(18)
	if not check(s.state.has("encounter_P07_clear") and s.services.ledger().gold==35,"confirm the fixed 35-coin encounter purse"):return
	t.interact();await ticks(10)
	if not check(s.services.ledger().gold==35,"repeated interaction issues no second purse"):return
	await mark("cleared")
	if not check(await walk(1930) and await vault(2017,550) and await vault(2124,518),"climb the two short station benches toward P08"):return
	if not check(await cross("P08",1,"d007") and await land(868) and await walk(135),"enter the quiet P08 station"):return
	await mark("station");await ticks(16)
	if not check(await cross("P07",-1,"d007") and await land(518),"return over the town seam"):return
	fight=host.active.encounters.front() if not host.active.encounters.is_empty() else null
	west=host.active.room.element_runtime.nodes[host.active_doc.sites.enc_P07.arena.entry_gate]
	east=host.active.room.element_runtime.nodes[host.active_doc.sites.enc_P07.arena.exit_gate]
	if not check(raised() and host.active.room.enemies.is_empty() and host.active.services.ledger().gold==35,"returning to the cleared yard preserves both open gates, empty formation and purse"):return
	await mark("returned");await ticks(20)
	shell.continue_game()
	await ticks(12)
	host=shell.world
	var resumed:=host.active
	if not check(resumed!=s and resumed.state.has("encounter_P07_clear") and resumed.services.ledger().gold==35,
			"continue from disk preserves the cleared encounter and its 35 coins"):return
	if resumed.room.room_id!="P07":
		host.enter_room("P07","d007")
		await ticks(8)
	var gates:=host.active.room.element_runtime.nodes
	if not check(gates.west_shutter.active and gates.east_shutter.active and host.active.room.enemies.is_empty(),
			"continued save keeps both gates open and none of the five enemies respawn"):return
func result_label() -> String:
	return "PLAINS P07"

func run()->void:
	recording="--pictures" in OS.get_cmdline_user_args()
	if recording and media_path.is_empty(): media_path=OS.get_user_data_dir().path_join("p07-replay")
	if not media_path.is_empty():
		media_path=ProjectSettings.globalize_path(media_path)
		DirAccess.make_dir_recursive_absolute(media_path)
	await play()
	if recording:
		var out:=FileAccess.open(media_path.path_join("p07-events.json"),FileAccess.WRITE)
		out.store_string(JSON.stringify(events,"  "))
		out.close()
	if is_instance_valid(shell):
		await preload("res://tests/world_audio_cleanup.gd").drain(shell)
		shell.queue_free()
	await ticks(3);print(result_label()," failures=",failures);quit(int(failures>0))
