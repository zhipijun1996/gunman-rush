extends "res://tests/plains_roof_driver.gd"
const CANDIDATES := "docs/project/worklines/room_rebuild/rooms/drafts"

class ConceptHost extends WorldGameHost:
	func read_destination(id: String) -> Dictionary:
		var folder := OS.get_environment("P10_CANDIDATES_DIR")
		if folder.is_empty():
			folder = ProjectSettings.globalize_path("res://").trim_suffix("/").get_base_dir().path_join(CANDIDATES)
		var path := folder.path_join(id+"-candidate.json")
		if id=="P10" and OS.get_cmdline_user_args().has("previous"):
			path=folder.path_join("P10-evidence/baseline-42b6.json")
		if id=="P10" and OS.get_cmdline_user_args().has("previous-camera"):
			path=folder.path_join("P10-evidence/baseline-89db.json")
		if FileAccess.file_exists(path):
			var doc := WorldRoomDocument.read(path)
			var options := OS.get_cmdline_user_args()
			if id=="P10" and options.has("no_wind"):
				doc.entities.erase("rotor_exhaust")
			if id=="P10" and options.has("no_bird"):
				doc.entities.erase("rotor_swallow")
				doc.content_bindings.enemy_instances.erase("rotor_swallow")
			if id=="P10" and options.has("quiet"):
				doc.entities.erase("brake_gunner")
				doc.content_bindings.enemy_instances.erase("brake_gunner")
			return doc
		return super.read_destination(id)

func _initialize() -> void:
	run.call_deferred()

func start_concept_host() -> void:
	var save := PlayableWorldSave.new()
	save.configure_world(slot,false)
	host=ConceptHost.new()
	host.storage=save
	host.room_changed.connect(rebind)
	root.add_child(host)
	await ticks(8)
	await preload("res://tests/plains_start_input.gd").take_ground_gun(host)

func room_at(id: String, door: String, y: float) -> bool:
	working_room=id
	host.enter_room(id,door)
	await ticks(14)
	return proof(host.active.room.room_id==id and host.last_error.is_empty() and await stand(y), "candidate starts from paired, supported arrival")

func take_hook(point: Vector2, bounce:=false) -> bool:
	var pad:Vector2=touch.controls.hook_center
	var origin:=host.active.player.position+Vector2.UP*6
	touch.finger(7,pad,true)
	touch.drag(7,pad+origin.direction_to(point)*touch.controls.hook_radius)
	touch.lift(7)
	for frame in 70:
		await physics_frame
		if host.active.controller.traversal.state == (&"hook_kick" if bounce else &"hook_hang"): return true
	return false

func p10() -> void:
	var equipped_arrival:=OS.get_cmdline_user_args().has("equipped-arrival")
	if equipped_arrival:
		if not proof(gain("H"),"prepare the returning H loadout before leaving P11"):return
		if not await room_at("P11","d012",500) or not watch("d012","d595",true):return
		record("whole")
		working_room="P10"
		if not proof(await side("P10","d012",-1) and await stand(2000),"cross from P11 into the wind shaft with H already equipped"):return
	elif not await room_at("P10","d012",2000):return
	if not proof(await walk(994) and await jump(787,1910,Vector2(0.8,1.0),10), "side apron crosses to the axle with service recoil"):return
	if not proof(await walk(648), "the capacity receiver is accessible from the arrival apron"): return
	await use_chest()
	if host.active.acquisition.active: await host.active.acquisition.finished
	if not proof(host.active.state.value.receipts.has("wr_P12_primary"),"original capacity id claims once via interaction"): return
	if not equipped_arrival:
		if not proof(await walk(570), "approach the foot of the empty well without H"):return
		touch.jump(true)
		await ticks(10)
		touch.fire(Vector2.DOWN)
		await ticks(12)
		touch.jump(false)
		if not proof(not await take_hook(Vector2(595,1540)) and await stand(1910), "without H a jump and recoil return to the axle below the first shelf"):return
		if not proof(gain("H") and await walk(570), "equip H at the service axle"): return
	elif not await walk(570):return
	if not equipped_arrival:record("intro")
	if not await eyes([[595,1540,476,1492]]):return
	await fork()
	record("done")

func eyes(steps:Array) -> bool:
	for v in steps:
		var start_x:=host.active.player.position.x
		var side:=signf(v[0]-start_x)
		touch.move(side)
		touch.jump(true)
		await ticks(10)
		touch.fire(Vector2(-side*0.2,1))
		for f in 38:
			await physics_frame
			if absf(host.active.player.position.x-v[0])<20: touch.move(0)
			if host.active.player.position.distance_to(Vector2(v[0],v[1]))<213: break
		touch.jump(false)
		touch.move(0)
		print("CAST ",v,host.active.player.position)
		if not proof(await take_hook(Vector2(v[0],v[1]),v[1]==427), "aim at fixed eye "+str(v[0])+" from "+str(host.active.player.position)):return false
		if v[1]==427:
			touch.move(1)
			await ticks(6)
			touch.fire(Vector2(-0.55,1))
			var landed:=await walk(v[2]) and await stand(v[3])
			if not proof(landed,"spring eye restores recoil: aim down-left to clear the east tread, ended "+str(host.active.player.position)):return false
			continue
		var hung:=host.active.player.position
		await ticks(48)
		if not proof(host.active.player.position.distance_to(hung)<2, "waiting at this eye gains no height"): return false
		var ok:bool
		if v[1]==120:
			touch.jump(true)
			await ticks(14)
			touch.jump(false)
			ok=await stand(58)
		else:
			ok=await jump(v[2],v[3],Vector2.ZERO if v[1]==1540 else Vector2(0,1),10)
		if not proof(ok, "release, steer and land at "+str(Vector2(v[2],v[3]))+" actual "+str(host.active.player.position)): return false
	return true

func cast(point:Vector2) -> void:
	var pad:Vector2=touch.controls.hook_center
	var origin:=host.active.player.position+Vector2.UP*6
	touch.finger(7,pad,true)
	touch.drag(7,pad+origin.direction_to(point)*touch.controls.hook_radius)
	touch.lift(7)

func fork() -> void:
	var args:=OS.get_cmdline_user_args()
	var bird:EnemyActor=host.active.room.enemies.get("rotor_swallow")
	var motor:=host.active.player
	var health:=host.active.controller.actor_resources.health
	if not args.has("equipped-arrival"):record("transfer")
	var prior:=bird.health.current if bird else 0.0
	var ready:=false
	if args.has("kill"):
		for shot in 12:
			if not await walk(476):break
			await stand(1492)
			for i in 180:
				await physics_frame
				if motor.position.distance_to(bird.motor.position)<255:break
			touch.fire((motor.position+Vector2.UP*10).direction_to(bird.motor.position+bird.motor.velocity*0.065))
			await ticks(28)
			print("SHOOT ",shot," actor=",bird.health.current, " at=",motor.position)
			if bird.health.current<=0:break
		if not proof(bird.health.terminal, "clear the swooping threat with real gunfire and remove the live grapple target"):return
		await walk(480)
		await stand(1492)
	touch.move(1)
	touch.jump(true)
	await ticks(12)
	if args.has("kill") or args.has("no_wind") or args.has("rush"):touch.fire(Vector2(-0.35,1))
	touch.jump(false)
	var fired:=false
	for f in 180:
		await physics_frame
		if motor.position.x>720:touch.move(0)
		if (args.has("rush") or (args.has("live") and fired)) and motor.position.y<1180:touch.move(-1)
		if f==3 and args.has("no_bird"):
			cast(motor.position+Vector2(70.74,141.32))
			fired=true
		var bird_at:=Vector2.ZERO
		if bird:bird_at=bird.motor.position

		if args.has("live") and bird and not fired and motor.position.distance_to(bird_at)<160:
			print("DIVE_FRAME ",f," actor=",bird_at," rider=",motor.position)
			cast(bird_at)
			fired=true
		if host.active.controller.traversal.state==&"hook_kick" and args.has("live"):
			if not proof(bird.health.current>0 and bird.health.current<prior, "H contacts the actual living diver, reduces its HP and earns a kick"):return
			await ticks(6)
			touch.fire(Vector2(-0.44,1))
			touch.move(1)
			await ticks(14)
			print("KICK EXIT ",motor.position)
		if motor.position.y<989 and args.has("kill"):
			touch.move(1)
			await walk(867)
			touch.move(0)
			if not proof(await stand(1152),"steer out over the quiet east workshop and stand on its floor"):return
			touch.move(-1)
			touch.jump(true)
			await ticks(10)
			touch.fire(Vector2(0.5,1))
			await ticks(12)
			touch.jump(false)
			for t in 120:
				await physics_frame
				if t%15==0:print("EAST WEST ", t, motor.position)
				if motor.position.y<900:break
			touch.fire(Vector2(1,0.7))
			await walk(560)
			touch.move(0)
			if not proof(await stand(792),"jump from the clear east workshop back through the fan to the high west bank, reached "+str(motor.position)):return
			ready=true
			break
		if motor.position.y<895 and (args.has("live") or args.has("rush")):
			touch.fire(Vector2(1,0.7))
			touch.move(-1)
			await walk(560)
			touch.move(0)
			var west_read := "direct-gun comparison reaches west shoulder" if args.has("rush") else "use the live diver kick and the updraft to reach the upper west shoulder"
			if not proof(await stand(792),west_read+", HP "+str(health.current)+" bird "+str(bird.health.current)):return
			ready=true
			break
	if args.has("no_bird"):
		var fallback:Node=host.active.room.element_runtime.nodes.axle_eye
		proof(host.active.controller.traversal.state==&"hook_hang" and host.active.controller.traversal.hook_target==fallback and motor.position.y>1490,"without the diver the same touch shot only catches the lower axle ring at "+str(motor.position))
		return
	if args.has("no_wind"):
		proof(await stand(1910), "isolated ablation returns the same attempted crossing to the axle at "+str(motor.position))
		return
	await ticks(20)
	if not proof(ready and health.current>0,"reach the rejoin without respawn, HP "+str(health.current)):return
	if not args.has("equipped-arrival"):record("upper")
	if not await eyes([[608,427,745,347],[530,120,571,58]]):return
	touch.jump(true)
	if not proof(await cross("P22","d595") and await stand(1620),"vault into P22 through the paired north opening"):return
	await walk(540)
	proof(await cross("P10","d595") and await stand(58),"return through d595 to the crown")
var phase_tag := ""
var prev_bird := ""
var prev_hp := -1.0
var prev_visible := false

func watch_bird() -> void:
	if not is_instance_valid(host) or not is_instance_valid(host.active):return
	if host.active.room.room_id!="P10" or host.crossing:return
	var swift:EnemyActor=host.active.room.enemies.get("intake_swift")
	if not swift or not swift.attack_behavior:return
	var bb:=swift.motor.get_global_transform_with_canvas().origin
	var canvas:=root.get_visible_rect()
	var visible:=canvas.grow(-32).has_point(bb) and not swift.health.terminal
	var phase:=str(swift.attack_behavior.state)
	var hp:=host.active.controller.actor_resources.health.current
	if OS.get_cmdline_user_args().has("hud-check") and phase in ["telegraph","attack"]:
		var hud:RoomTouchControls=touch.controls
		var obscured:=bb.distance_to(hud.interact_center)<hud.interaction_radius
		print("HUD_BIRD ",Engine.get_physics_frames()," ",phase," ",int(obscured)," ",bb," ",hud.interact_center," ",hud.interaction_radius)
	if prev_visible!=visible or prev_bird!=phase or prev_hp!=hp:
		print("BIRD ",phase_tag," f=",Engine.get_physics_frames()," on=",visible," state=",phase," actor=",swift.motor.position," player=",host.active.player.position," hp=",hp," frame=",bb," canvas=",canvas.size)
	prev_visible=visible
	prev_bird=phase
	prev_hp=hp

func watch(entry:String, exit_edge:String, from_neighbour:=false) -> bool:
	var out:=OS.get_environment("P10_TRACE")
	if out.is_empty():return true
	var repo:=ProjectSettings.globalize_path("res://").trim_suffix("/").get_base_dir()
	var tracker=load(repo.path_join("tools/room_review/candidate_route_trace.gd")).new()
	host.add_child(tracker)
	var folder:=OS.get_environment("P10_CANDIDATES_DIR")
	if folder.is_empty():folder=repo.path_join(CANDIDATES)
	var doc:=folder.path_join("P10-candidate.json")
	var error:int=tracker.arm(host,"P10",entry,doc,out,exit_edge) if from_neighbour else tracker.begin(host,"P10",entry,doc,out,exit_edge)
	return proof(error==OK,"record from the paired opening" if from_neighbour else "record canonical room entry")

func drop_input() -> void:
	var pad:Vector2=touch.controls.left_center
	touch.finger(touch.MOVE,pad,true)
	touch.drag(touch.MOVE,pad+Vector2.DOWN*touch.controls.radius)
	touch.jump(true)
	await ticks(8)
	touch.jump(false)
	touch.move(0)

func mark(name_:String) -> void:
	var c:=host.active.controller
	print("CONTACT ",name_," frame=",Engine.get_physics_frames()," position=",host.active.player.position," HP=",c.actor_resources.health.current)
	for id in host.active.room.enemies:
		var en:EnemyActor=host.active.room.enemies[id]
		print("  ",id," ",en.motor.position," ",en.attack_behavior.state, " attacks=",en.attack_behavior._serial, " HP=",en.health.current)

func landing(x:int,y:int,dir:Vector2,delay:int,label:String) -> bool:
	var result:=await jump(x,y,dir,delay)
	mark(label)
	return proof(result,label)

func first() -> void:
	if not await room_at("P06","d014",82):return
	if not watch("d014","d012",true):return
	record("whole")
	print("FILM_START ",Engine.get_physics_frames())
	touch.jump(true)
	working_room="P10"
	if not proof(await cross("P10","d014") and await stand(2927),"from P06 to mill dock"):return
	await ticks(2)
	mark("dock")
	if OS.get_cmdline_user_args().has("miss"):
		touch.move(-1)
		touch.jump(true)
		await ticks(20)
		touch.jump(false)
		touch.move(0)
		await ticks(85)
		mark("ordinary first hop")
		if not proof(host.active.room.room_id=="P10" and host.active.player.is_on_floor(),"first short jump stays in P10 on a real second takeoff"):return
		if host.active.player.position.y>2870:
			if not await landing(733,2815,Vector2(.24,1),11,"recover from intake screen to the low west lip"):return
		return
	if not await landing(733,2815,Vector2(.24,1),11,"cross the intake to the brake toe"):return
	if not await landing(628,2772,Vector2.ZERO,10,"hop from the brake toe to the charging gunner bank"):return
	if OS.get_cmdline_user_args().has("hold"):
		await ticks(200)
		mark("same bank after 200 frames")
		if OS.get_cmdline_user_args().has("quiet"):
			proof(host.active.room.room_id=="P10" and host.active.controller.actor_resources.health.current==5,"same inputs keep five health and the bank when charger is removed")
		else:
			proof(host.active.room.room_id=="P10" and host.active.controller.actor_resources.health.current<5,"waiting under the charge costs health; the catcher keeps a miss inside P10")
		return
	if OS.get_cmdline_user_args().has("evade"):
		if not proof(await jump(422,2772,Vector2.RIGHT,11),"cross the committed charge and land behind its back"):return
		mark("brake released")
		if not await walk(466):return
	else: await walk(498)
	touch.move(1)
	for i in 100:
		await physics_frame
		if i%10==0:print("LAUNCH ",i," ",host.active.player.position)
		if host.active.player.position.x>677:touch.move(0)
		if host.active.player.position.y<2460:break
	if not proof(await walk(703) and await stand(2482),"steer from the kicker onto the mill spar"):return
	mark("mill spar")
	if OS.get_cmdline_user_args().has("rail"):
		var carriage:WorldShotRail=host.active.room.element_runtime.nodes.mill_spar
		touch.fire(Vector2.RIGHT)
		await ticks(74)
		mark("shot rail")
		if not proof(carriage.station==1,"slug advances loaded rail to its upper stop"):return
	if OS.get_cmdline_user_args().has("short"):
		if not await landing(810,2146,Vector2(-.12,1),10,"take the seed direct from the loaded upper stop"):return
	else:
		if not await landing(937,2352,Vector2(-.8,1),9,"cross to lee pocket"):return
		if OS.get_cmdline_user_args().has("observe"):
			phase_tag="ledge_rest"
			mark("pause and survey from landing")
			await ticks(155)
			await walk(1068)
			await ticks(100)
			await walk(932)
			mark("after surveying")
			phase_tag="takeoff"
		if not await landing(831,2145,Vector2(.7,1),10,"intercept wind sail"):return
	if OS.get_cmdline_user_args().has("fall"):
		phase_tag="miss_west"
		if not await walk(827):return
		await drop_input()
		for i in 180:
			await physics_frame
			if host.active.player.position.y>2430 and host.active.player.is_on_floor():break
		mark("missed canopy; first physical ground")
		if OS.get_cmdline_user_args().has("old-floor"):
			proof(await stand(2945),"previous revision falls back to intake filter")
		else:
			if not proof(await stand(2558),"east rock nose catches the missed seed near the lower rail"):return
			proof(await jump(741,2482,Vector2.ZERO), "restart from the nose and return to rail in one normal jump")
		return
	if OS.get_cmdline_user_args().has("observe"):
		phase_tag="seed_rest"
		await ticks(90)
		mark("after standing on seed")
		phase_tag="leave_seed"
	if OS.get_cmdline_user_args().has("counter"):
		var swift:EnemyActor=host.active.room.enemies.intake_swift
		for frame in 42:
			await physics_frame
			if swift.motor.position.distance_to(host.active.player.position)<230:
				var origin:=host.active.player.position+Vector2.UP*10
				touch.fire(origin.direction_to(swift.motor.position+swift.motor.velocity*.06))
				await ticks(16)
				print("SWIFT RESPONSE phase=",swift.attack_behavior.state," hp=",swift.health.current," rider=",host.active.player.position)
				break
	if OS.get_cmdline_user_args().has("late"):
		await ticks(24)
	if not await gate_jump():return
	if not proof(await side("P11","d012",1),"exit P11"):return
	record("done")

func gate_jump() -> bool:
	var options:=OS.get_cmdline_user_args()
	var bird:EnemyActor=host.active.room.enemies.intake_swift
	var stopped:=false
	var fired:=false
	var hp:=host.active.controller.actor_resources.health.current
	touch.move(1)
	touch.jump(true)
	await ticks(9)
	touch.fire(Vector2(-.65,1))
	for idx in 100:
		await physics_frame
		var m:=host.active.player
		if m.position.x>=1063:touch.move(0)
		if options.has("watch-gate") and m.position.x>984 and m.position.y<2020 and m.is_on_floor():
			touch.move(0)
			if not stopped:
				stopped=true
				phase_tag="gate_watch"
				mark("arrive inside the door guard's reach")
			if not fired and options.has("fire-gate") and bird.attack_behavior.state in [&"telegraph", &"attack"]:
				var lead:=0.05 if bird.attack_behavior.state==&"attack" else 0.0
				touch.fire((m.position+Vector2.UP*10).direction_to(bird.motor.position+bird.motor.velocity*lead))
				fired=true
				mark("fire on visible winding bird")
	touch.jump(false)
	mark("swift")
	if options.has("fire-gate") and not proof(bird.health.terminal and host.active.controller.actor_resources.health.current==hp,"an aimed shot in the visible warning window clears the gate without health loss"):return false
	if options.has("try-again") and host.active.player.position.y>2220:
		if not proof(await stand(2352),"missed jump is supported by east pocket"):return false
		await walk(943)
		var seed:WorldDandelionPlatform=host.active.room.element_runtime.nodes.grain_sail
		for wait in 320:
			await physics_frame
			if seed.position.x>845 and seed.position.x<880 and seed.sink<1:break
		if not proof(await jump(835,2146,Vector2(.55,1),11),"launch again from pocket to the unloaded seed"):return false
		touch.move(1)
		touch.jump(true)
		await ticks(8)
		touch.fire(Vector2(-.75,1))
		if not await walk(1068):return false
		touch.jump(false)
		mark("second attempt leaves lee")
	return proof(await stand(2000),"dive crossing")
func reverse() -> void:
	if OS.get_cmdline_user_args().has("canonical"):
		working_room="P10"
		host.enter_room("P10","d012")
		if not watch("d012","d014"):return
		await ticks(14)
		if not proof(await stand(2000),"canonical collecting arrival on westbound roof"):return
	else:
		if not await room_at("P11","d012",500):return
		if not watch("d012","d014",true):return
		record("whole")
		print("FILM_START ",Engine.get_physics_frames())
		working_room="P10"
		if not proof(await side("P10","d012",-1) and await stand(2000),"from roof into the mill"):return
	if not OS.get_cmdline_user_args().has("bypass"):
		if not proof(await walk(1002) and await landing(780,1910,Vector2(.77,1),10,"cross the swift line to the axle"),"ordinary gun crossing"):return
		await walk(648)
		await use_chest()
		if host.active.acquisition.active:await host.active.acquisition.finished
		if not proof(host.active.state.value.receipts.has("wr_P12_primary"),"take axial capacity before descent"):return
	if not OS.get_cmdline_user_args().has("bypass"):
		if not proof(await walk(253) and await stand(2122),"walk past the axle to the inspection gallery inside the west pier"):return
		await walk(395)
		var gear:WorldElementGear=host.active.room.element_runtime.nodes.brake_wheel
		var mistimed:=OS.get_cmdline_user_args().has("mistimed-wheel")
		for tick in 480:
			var old_x:=gear.hazard.wheel.global_position.x
			await physics_frame
			var wheel_x:=gear.hazard.wheel.global_position.x
			if mistimed and wheel_x>340 and wheel_x>old_x:break
			if not mistimed and wheel_x<280 and wheel_x<old_x:break
		var hp:=host.active.controller.actor_resources.health.current
		await drop_input()
		if mistimed:
			await ticks(75)
			proof(host.active.controller.actor_resources.health.current<hp,"dropping ahead of the brake wheel costs health at the identical chute")
			return
		if not proof(await stand(2352) and host.active.controller.actor_resources.health.current==hp,"drop behind the travelling brake wheel onto the flat sump; spare the thorn-rooted west end"):return
		if not proof(await walk(480) and await stand(2540),"walk off the sump and catch the lower belt return"):return
		if not proof(await walk(595) and await stand(2772),"drop beside the live brake charger"):return
		if not await landing(739,2815,Vector2.ZERO,10,"jump from the occupied brake apron onto its isolated low lip"):return
		if not proof(await walk(842) and await stand(2927),"rejoin the original intake from the western recovery route"):return
		await drop_input()
		proof(await cross("P06","d014") and await stand(82),"return to lower P06 door")
		record("done")
		return
	if not await walk(839):return
	for f in 240:
		await physics_frame
		var m:=host.active.player
		if m.position.y>2530 and m.is_on_floor():break
		touch.move(signf(838-m.position.x) if absf(m.position.x-838)>5.0 else 0.0)
		if m.position.y>2060 and m.position.y<2290 and m.is_on_floor():
			mark("drop through carried seed")
			await drop_input()
	touch.move(0)
	if not proof(await stand(2558),"ground on the recovery nose before the lower bay"):return
	if not await walk(702):return
	for i in 145:
		await physics_frame
		if host.active.player.position.y>2625:break
	touch.move(1)
	if not await walk(842):return
	if not proof(await stand(2927),"reach the one-way intake screen before choosing to return"):return
	await drop_input()
	proof(await cross("P06","d014") and await stand(82),"return to lower P06 door")
	record("done")
func run() -> void:
	configure_capture()
	await start_concept_host()
	var args:=OS.get_cmdline_user_args()
	physics_frame.connect(watch_bird)
	if args.has("with-wall") and not proof(gain("W"),"use authored wall-climb capability for P06-to-P10 route"):return
	if args.has("reverse"):await reverse()
	elif args.has("upper"):await p10()
	else:await first()
	await finish()
