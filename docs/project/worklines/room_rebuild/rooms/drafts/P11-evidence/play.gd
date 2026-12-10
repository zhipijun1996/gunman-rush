extends "res://tests/plains_roof_driver.gd"
## Run against the repository candidates through the shipping Godot host.
## Modes and environment setup are documented in run.sh.
var mode := OS.get_environment("P11_ROUTE")
var trace: Node

func candidates() -> String:
	return get_script().resource_path.get_base_dir().get_base_dir()

class ConceptHost extends WorldGameHost:
	var candidates: String
	var remove_enemy: String
	func read_destination(id: String) -> Dictionary:
		if id == "P10" or id == "P11":
			var doc := WorldRoomDocument.read(candidates.path_join(id + "-candidate.json"))
			if id == "P11" and not remove_enemy.is_empty():
				doc.entities.erase(remove_enemy)
				doc.content_bindings.enemy_instances.erase(remove_enemy)
			return doc
		return super.read_destination(id)

func _initialize() -> void:
	run.call_deferred()

func start_concept_host() -> void:
	var save := PlayableWorldSave.new()
	save.configure_world(slot,false)
	host=ConceptHost.new()
	host.candidates = candidates()
	if mode == "without-ram": host.remove_enemy = "mill_outrider"
	if mode == "without-watch": host.remove_enemy = "arch_watch"
	host.storage=save
	host.room_changed.connect(rebind)
	root.add_child(host)
	await ticks(8)
	await preload("res://tests/plains_start_input.gd").take_ground_gun(host)

func room_at(id: String, door: String, y: float) -> bool:
	working_room=id
	host.enter_room(id,door)
	if id == "P11" and not OS.get_environment("P11_TRACE_FILE").is_empty():
		var repo := ProjectSettings.globalize_path("res://project.godot").get_base_dir().get_base_dir()
		trace = load(repo.path_join("tools/room_review/candidate_route_trace.gd")).new()
		host.add_child(trace)
		var exit_id := "d012" if door == "d013" else "d013"
		if trace.begin(host, id, door, candidates().path_join("P11-candidate.json"), OS.get_environment("P11_TRACE_FILE"), exit_id) != OK:
			return proof(false,"start the continuous native trace at the receiving spawn")
	await ticks(14)
	return proof(host.active.room.room_id==id and host.last_error.is_empty() and await stand(y), "candidate starts from paired, supported arrival")

var seed:WorldDandelionPlatform
func enter(door:String,y:float) -> bool:
	if not await room_at("P11",door,y): return false
	seed=host.active.room.element_runtime.nodes["drift_seed"]
	return true

func hop_seed(side_dir:int, fire_at:int=-1) -> bool:
	var player:=host.active.player
	touch.move(side_dir)
	touch.jump(true)
	for tick in 125:
		if tick==fire_at: touch.fire(Vector2(-side_dir,0.5))
		touch.move(signf(seed.position.x-player.position.x) if absf(seed.position.x-player.position.x)>10 else 0.)
		await physics_frame
		if tick>5 and seed.carries_player():
			touch.jump(false)
			touch.move(0)
			return true
		if tick>18 and player.is_on_floor(): break
	touch.jump(false)
	touch.move(0)
	print("missed boarding ",player.position," seed ",seed.position)
	return false

func phase(min_x:float,max_x:float,sweep:int) -> bool:
	for i in 520:
		var x:=seed.position.x
		await physics_frame
		if x>=min_x and x<=max_x and (sweep==0 or signf(seed.position.x-x)==sweep): return true
	return false

func land(x:float,dir:int,shot:Vector2=Vector2.ZERO) -> Vector2:
	var p:=host.active.player
	touch.move(dir);touch.jump(true)
	for i in 135:
		if i==12 and shot!=Vector2.ZERO: touch.fire(shot)
		if dir*(x-p.position.x)<=2: touch.move(0)
		await physics_frame
		if i>9 and p.is_on_floor(): break
	touch.jump(false);touch.move(0)
	print("jump landed ",p.position," seed at ",seed.position," loaded ",seed.sink)
	return p.position

func mark(label:String) -> void:
	var s:=host.active
	var vals:Dictionary={}
	for id in s.room.enemies:
		var a:EnemyActor=s.room.enemies[id]
		vals[id]=[a.motor.position,a.health.current,a.attack_behavior.state if a.attack_behavior!=null else "idle"]
	print("MARK ",label," frame=",Engine.get_physics_frames()-first," room=",s.room.room_id," player=",s.player.position," HP=",s.controller.actor_resources.health.current," foes=",vals)

var first:int
func fight(id:String) -> bool:
	var s:=host.active
	if not s.room.enemies.has(id):return true
	var a:EnemyActor=s.room.enemies[id]
	for i in 20:
		if a.health.terminal:return true
		touch.fire(s.player.position.direction_to(a.motor.position))
		await ticks(20)
		if s!=host.active:return false
		if absf(a.motor.position.x-s.player.position.x)>260:await walk(s.player.position.x+signf(a.motor.position.x-s.player.position.x)*65)
	mark("fight stalls")
	return a.health.terminal

func eastbound() -> void:
	if not await enter("d012",500):await finish();return
	first=Engine.get_physics_frames()
	record("route")
	mark("west door")
	await walk(690)
	mark("west tell")
	if not proof(await fight("mill_outrider"),"read the charge on the western rise; clear the boarding approach with the ground gun"):await finish();return
	mark("outrider clear")
	if not proof(await walk(1176) and await stand(550),"reach the open wind mouth"):await finish();return
	await phase(1360,1380,1)
	if not proof(await hop_seed(1),"board the drifting seed"):await finish();return
	mark("board")
	await phase(1480,1495,1)
	var high:=await land(1762,1,Vector2(-1,.72))
	if not proof(high.x>=1732 and high.y<620,"recoil through the wind onto the exposed arch lip"):await finish();return
	mark("arch lip")
	await walk(1820)
	if not proof(await fight("arch_watch"),"stop at the lip and win the shot lane before walking the exposed arch"):await finish();return
	mark("arch clear")
	await walk(2330)
	var leap:=await land(2530,1)
	mark("upper thorn cleared")
	if not proof(leap.x>=2470 and leap.y<693 and host.active.controller.actor_resources.health.current==5,"clear the short tuft on the optional upper bench; the lower bank catches a missed launch"):await finish();return
	await walk(3200)
	if not proof(await side("P12","d013",1) and await stand(1550),"leave via the real P12 receiver"):await finish();return
	mark("P12 receiver")
	if trace != null: proof(trace.status == "complete","a continuous route reaches its paired door")
	await finish()

func westbound() -> void:
	if not await enter("d013",750):await finish();return
	first=Engine.get_physics_frames()
	record("route")
	mark("east door")
	if mode=="miss":
		await walk(2780)
		var before:=host.active.controller.actor_resources.health.current
		var caught:=await land(2755,-1)
		if not proof(caught.y>747 and host.active.controller.actor_resources.health.current==before,"short jump misses the upper spur and lands on the same safe turf that leads under it"):await finish();return
	await walk(2712)
	mark("lower entrance; grazer on the approach")
	if not proof(await fight("underarch_grazer"),"clear the lower mouth with the ground gun"):await finish();return
	if not proof(await walk(1630),"follow the connected low floor to the uphill landing under the seed"):await finish();return
	mark("low west spring")
	await phase(1530,1550,0)
	if not proof(await hop_seed(-1),"ordinary jump from the inner grass rise catches the returning seed"):await finish();return
	mark("reverse seed")
	await phase(1370,1390,-1)
	var crest:=await land(1156,-1,Vector2(1,.65))
	if not proof(crest.x<=1190 and crest.y<580,"shoot back into the wind to regain the west ridge"):await finish();return
	mark("west mouth")
	await walk(1012)
	if not proof(await fight("mill_outrider"),"use the far saddle to shoot the charging outrider on return"):await finish();return
	await walk(60)
	if not proof(await side("P10","d012",-1),"leave through the actual windmill receiver"):await finish();return
	mark("P10 receiver")
	if trace != null: proof(trace.status == "complete","a continuous route reaches its paired door")
	await finish()

func high_route() -> void:
	if not await enter("d013",750):await finish();return
	first=Engine.get_physics_frames()
	record("route")
	mark("east door")
	await walk(2780 if OS.get_environment("P11_HIGH_TAKEOFF").is_empty() else float(OS.get_environment("P11_HIGH_TAKEOFF")))
	mark("upper fork takeoff")
	var ridge:=await land(2686,-1)
	if not proof(ridge.x<2698 and ridge.y<720,"step off the eastern turf with an ordinary jump and choose the long grassy nose"):await finish();return
	mark("upper choice")
	await walk(2518)
	var over:=await land(2350,-1)
	if not proof(over.x<=2405 and host.active.controller.actor_resources.health.current==5,"short ordinary jump clears the isolated upper thorn tuft"):await finish();return
	await walk(2190)
	if not proof(await fight("arch_watch"),"on approach from the tower, engage the guard from the reverse slope"):await finish();return
	mark("reverse guard clear")
	await walk(1752)
	await phase(1530,1550,0)
	if not proof(await hop_seed(-1,8),"read the seed returning below the western nose of the arch"):await finish();return
	mark("reverse seed")
	await phase(1370,1390,-1)
	var crest:=await land(1156,-1,Vector2(1,.65))
	if not proof(crest.x<=1190 and crest.y<580,"shoot back into the wind to regain the west ridge"):await finish();return
	mark("west mouth")
	await walk(1012)
	if not proof(await fight("mill_outrider"),"use the far saddle to shoot the charging outrider on return"):await finish();return
	await walk(60)
	if not proof(await side("P10","d012",-1),"leave through the actual windmill receiver"):await finish();return
	mark("P10 receiver")
	if trace != null: proof(trace.status == "complete","a continuous route reaches its paired door")
	await finish()

func low_route() -> void:
	if not await enter("d012",500):await finish();return
	first=Engine.get_physics_frames()
	record("route")
	await walk(1000)
	mark("take shortcut, live ram")
	await walk(1176)
	await phase(1360,1380,1)
	if not proof(await hop_seed(1),"take the moving seed after passing the patrol"):await finish();return
	await ticks(245)
	await phase(1360,1378,-1)
	var tray:=await land(1215,-1,Vector2(1,.36))
	if not proof(tray.x<1264 and tray.y>690 and tray.y<780,"compress the seed to reach the sheltered cache"):await finish();return
	await walk(1090);await use_chest()
	if not proof(host.active.state.value.receipts.has("income:scatter22_P11"),"take the original five coins"):await finish();return
	await walk(1660)
	mark("under arch")
	var before:=host.active.controller.actor_resources.health.current
	await walk(2480)
	mark("below guard, grass mover at the eastern foot")
	if not proof(await fight("underarch_grazer"),"use the lower curve to approach the grazer with a clear sightline before stepping outside"):await finish();return
	await walk(2610)
	if not proof(host.active.room.enemies.arch_watch.health.current>0 and host.active.controller.actor_resources.health.current==before,"use the protected lower passage to bypass the living guard"):await finish();return
	mark("lower exit, guard still alive above")
	if not proof(await walk(2900) and host.active.controller.actor_resources.health.current==before,"stand on the uninterrupted east bank below the upper thorn route"):await finish();return
	await walk(3250)
	proof(await side("P12","d013",1),"both routes lead into the paired P12")
	if trace != null: proof(trace.status == "complete","a continuous route reaches its paired door")
	await finish()

func charge_comparison() -> void:

	if not await enter("d012",500):await finish();return
	first=Engine.get_physics_frames()
	var hp:=host.active.controller.actor_resources.health.current
	await walk(1000)
	mark("held right through the western saddle")
	var after:=host.active.controller.actor_resources.health.current
	print("COMPARE ",hp," -> ",after)
	proof(after<hp if host.active.room.enemies.has("mill_outrider") else hp==after,"the same walking input costs health only with the charger in the saddle")
	await finish()

func guard_comparison() -> void:
	if not await enter("d013",750):
		await finish()
		return
	first = Engine.get_physics_frames()
	await walk(2780)
	await land(2686,-1)
	await walk(2518)
	await land(2350,-1)
	var hp := host.active.controller.actor_resources.health.current
	await walk(1745)
	mark("cross the upper silhouette without breaking the guard's firing lane")
	var after := host.active.controller.actor_resources.health.current
	print("COMPARE ",hp," -> ",after)
	proof(after < hp if host.active.room.enemies.has("arch_watch") else hp == after,"crossing the occupied arch without a shot costs health")
	await finish()

func paired() -> void:
	for row in [["P12","d013",1550,-1,750],["P10","d012",2000,1,500]]:
		if not await room_at(row[0],row[1],row[2]):
			await finish()
			return
		if not proof(await side("P11",row[1],row[3]) and await stand(row[4]),"cross on foot from "+row[0]+" into the supported P11 receiving apron"):
			await finish()
			return
	await finish()

func run() -> void:
	configure_capture()
	await start_concept_host()
	match mode:
		"east": await eastbound()
		"west", "miss": await westbound()
		"high": await high_route()
		"low": await low_route()
		"with-ram","without-ram": await charge_comparison()
		"with-watch","without-watch": await guard_comparison()
		"paired": await paired()
		_: proof(false,"known route mode"); await finish()
