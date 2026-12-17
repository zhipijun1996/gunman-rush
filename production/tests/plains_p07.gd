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

const WON := "encounter_P07_clear"
# Each row holds [physics ticks, direction, jump, horizontal shot, repeat ticks].
# Horizontal shots are literal aim directions, independent of enemy positions.
const APPROACH := [
	[23, 1],
	[38, 1, true],
	[12, 1],
	[8, 1, true],
	[125, 1],
]
const FIRST := [
	[135],
	[12, -1],
	[37],
	[12, 1],
	[44],
	[20, 0, true],
	[24],
	[19, 0, false, -1],
	[20, 0, false, -1],
	[34, 1],
	[42, 0, false, -1, 21],
	[22, 1, true],
	[22, 1],
]
const SECOND := [
	[13],
	[19, -1],
	[16],
	[42, 0, false, 1, 22],
	[42],
	[13, -1],
	[16],
	[42, 0, false, -1, 22],
	[23],
	[20, 1, true],
	[15, 1],
	[40, 0, false, 1, 20],
	[35],
]
const STATION := [
	[65, 1],
	[21, 1, true],
	[52, 1],
	[37],
]
var seen_waves := 0
var warnings := [0, 0]
var compressed := false
var enemy_load := false
var pressed_west := false
var pressed_east := false
var jumping := false
var fixed_frames := 0
var baseline := 0

func observe() -> void:
	var s := host.active
	var plate: WorldDandelionPlatform = s.room.element_runtime.nodes.middle
	if fight.battle_active():
		if not sealed(): gap_leaks += 1
		if fight.arena.remaining > 0.0: warnings[fight.next_wave] += 1
		if s.camera.get_screen_center_position().distance_to(Vector2(1150,515)) < 1 and is_equal_approx(s.camera.zoom.x,1.6):
			fixed_frames += 1
		for j in s.player.get_slide_collision_count():
			var wall := s.player.get_slide_collision(j).get_collider()
			if wall == west.body: pressed_west = true
			if wall == east.body: pressed_east = true
		if plate.carries_player() and plate.sink > 40: compressed = true
		if not plate.carries_player() and s.get_node("Carrier7").loaded.middle: enemy_load = true
	if seen_waves != fight.next_wave:
		seen_waves = fight.next_wave
		mark("first_wave" if seen_waves == 1 else "second_wave")
		var ids: Array = fight.waves[seen_waves - 1]
		check(ids.size() == seen_waves + 1 and sealed(), "live formation under both gates")
		for id: String in ids:
			var actor: EnemyActor = s.room.enemies[id]
			check(actor.health.current == actor.health.capacity and actor.health.capacity == 9 and actor.motor.position.distance_to(s.player.position) >= 57, "fresh, announced spawn " + id)
		if seen_waves == 2:
			check(wave_gap > 0 and gap_leaks == 0, "gates held through the wave gap")
			check(s.get_node("Flock7").arrival.is_finite(), "second plunge has a committed target")

func drive(steps: Array) -> bool:
	var s := host.active
	for step: Array in steps:
		var axis: int = step[1] if step.size() > 1 else 0
		var jump: bool = step.size() > 2 and step[2]
		for age in step[0]:
			t.move(axis)
			if jumping != jump:
				t.jump(jump)
				jumping = jump
			if step.size() > 3 and (age == 0 or (step.size() > 4 and age % step[4] == 0)):
				t.fire(Vector2(step[3],0))
			await physics_frame
			if s != host.active or not s.lifetime.active:
				return check(false,"remain in the current attempt")
			observe()
	return true

func start_attempt() -> void:
	seen_waves = 0
	warnings = [0,0]
	compressed = false
	enemy_load = false
	pressed_east = false
	pressed_west = false
	fixed_frames = 0
	wave_gap = 0
	gap_leaks = 0
	jumping = false
	baseline = host.active.services.ledger().gold
	if not physics_frame.is_connected(clock_arena): physics_frame.connect(clock_arena)
	host.active.policy.batch_resolved.connect(record_damage)

func begin_fight() -> bool:
	start_attempt()
	if not await drive(APPROACH): return false
	mark("lock")
	return check(sealed() and fight.battle_active() and fight.next_wave == 0 and fight.arena.remaining > 0, "grounded commitment seals both gates before wave one")

func take_wave_one() -> bool:
	if not await drive(FIRST): return false
	return check(fight.next_wave == 1 and fight.arena.remaining > 0 and sealed(), "second warning after the first formation falls")

func take_wave_two() -> bool:
	if not await drive(SECOND): return false
	return check(fight.arena.cleared and raised() and seen_waves == 2, "both gates open after five defeats")

func run_route() -> bool:
	if not await begin_fight() or not await take_wave_one() or not await take_wave_two(): return false
	var s := host.active
	if not check(warnings.min() >= 77 and fixed_frames > 500 and gap_leaks == 0, "two full warnings and a locked camera"): return false
	if not check(compressed and enemy_load, "both the courier and a hopper depress the middle deck"): return false
	if not check(not s.state.has(WON) and s.services.ledger().gold == baseline, "release precedes victory and payment"): return false
	mark("arena_open")
	if not await drive(STATION): return false
	var lift: WorldDandelionPlatform = s.room.element_runtime.nodes.east_lift
	if not check(lift.carries_player() and lift.sink == lift.max_sink and fight.hint.visible and s.get_node("Slate7").east_action.visible, "the silent gesture appears on the low eastern deck"): return false
	mark("confirm")
	t.interact()
	await ticks(115)
	return check(s.state.has(WON) and s.services.ledger().gold == baseline + 35 and lift.carries_player() and lift.sink == 0, "confirm once and ride the full eastern stroke")

func play() -> void:
	if not await approach() or not await run_route(): return
	var s := host.active
	t.interact();await ticks(10)
	if not check(s.services.ledger().gold==35,"repeated interaction issues no second purse"):return
	await mark("cleared")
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
	if not check(gates.west_gate.active and gates.east_gate.active and gates.east_lift.sink == 0.0 and host.active.room.enemies.is_empty(),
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
