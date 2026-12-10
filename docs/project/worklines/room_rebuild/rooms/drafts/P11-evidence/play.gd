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
	if mode.ends_with("-seam"):
		var west_entry:=door=="d012"
		var neighbour:="P10" if west_entry else "P12"
		if not await room_at(neighbour,door,2000 if west_entry else 1550):return false
		var repo:=ProjectSettings.globalize_path("res://").trim_suffix("/").get_base_dir()
		trace=load(repo.path_join("tools/room_review/candidate_route_trace.gd")).new()
		host.add_child(trace)
		var target:="d013" if west_entry else "d012"
		if not proof(trace.arm(host,"P11",door,candidates().path_join("P11-candidate.json"),OS.get_environment("P11_TRACE_FILE"),target)==OK,"arm trace outside P11"):return false
		working_room="P11"
		if not proof(await side("P11",door,1 if west_entry else -1) and await stand(y),"walk in from "+neighbour+" through the paired opening"):return false
	elif not await room_at("P11",door,y): return false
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

func spot(x:float, height:float, why:String, shot:=Vector2.ZERO) -> bool:
	var p := host.active.player
	var direction := int(signf(x - p.position.x))
	var at := await land(x, direction, shot)
	return proof(absf(at.x-x)<50 and absf(at.y-height)<5,why)

func fall_to(x:float,y:float,why:String) -> bool:
	return proof(await walk(x) and await stand(y),why)

func through(next:String,edge:String,direction:int) -> bool:
	if not proof(await side(next,edge,direction),"leave on foot through the paired "+next+" receiver"):return false
	if trace!=null:return proof(trace.status=="complete","continuous route reached the paired exit")
	return true

func eastbound() -> void:
	if not await enter("d012",500):return
	record("route")
	await walk(447)
	if not await spot(554,392,"rise through the low drying rack"):return
	await walk(754)
	if not await spot(884,302,"cross onto the live charger's bank"):return
	if not proof(await fight("mill_outrider"),"neutralize the charger before entering the seed takeoff"):return
	await walk(1180)
	await phase(1315,1355,1)
	if not proof(await hop_seed(1),"board the loaded seed below the upper bank"):return
	await phase(1440,1492,1)
	if not await spot(1625,282,"leave the seed while it is still high; shoot against the wind to regain the upper bank",Vector2(-1,.8)):return
	await walk(1680)
	if not proof(await fight("arch_watch"),"break the sentry's lane before reaching its firing post"):return
	await walk(2260)
	if not proof(await stand(426),"drop behind the cleared firing post to the chime span"):return
	await walk(2542)
	if not proof(await stand(574),"land beside the rooted thorn strip"):return
	if not await spot(2745,574,"jump the thorn bed from its visible west takeoff"):return
	await walk(2878)
	if not proof(await stand(657),"take the overlook above the eastern sluice"):return
	await walk(3230)
	if not proof(await stand(750),"land on the east receiver"):return
	await through("P12","d013",1)

func westbound() -> void:
	if not await enter("d013",750):return
	record("route")
	await walk(2842)
	if not proof(await stand(887),"drop into the drying net under the thorn lip"):return
	await walk(2472)
	if not proof(await stand(1014),"use the low catch after the net"):return
	if not proof(await fight("underarch_grazer"),"turn into the patrol before approaching the cutter"):return
	await walk(2234)
	var p:=host.active.player
	var cutter:WorldElementGear=host.active.room.element_runtime.nodes["sluice_cutter"]
	if mode=="early-cutter":
		for i in 360:
			var previous_y:=cutter.hazard.wheel.global_position.y
			await physics_frame
			if cutter.hazard.wheel.global_position.y>945 and cutter.hazard.wheel.global_position.y>previous_y:break
		var before:=host.active.controller.actor_resources.health.current
		await walk(2030)
		proof(host.active.controller.actor_resources.health.current<before,"starting on the downward sweep costs health in the same crossing")
		return
	for i in 360:
		await physics_frame
		if cutter.hazard.wheel.global_position.y<867:break
	if not proof(cutter.hazard.wheel.global_position.y<867,"from the flat waiting bank, read the cutter's lift"):return
	var hp:=host.active.controller.actor_resources.health.current
	await walk(2030)
	if not proof(host.active.controller.actor_resources.health.current==hp,"pass under the lifted cutter before the next sweep"):return
	await walk(1955)
	if not await spot(1740,1014,"jump the tile-rooted teeth in the sluice bed"):return
	await walk(1491)
	if not await spot(1370,864,"land on the low weir above the sluice return"):return
	await walk(1480)
	if not await spot(1560,698,"use the downward shot to rise onto the coin crossbeam",Vector2.DOWN):
		return
	await walk(1596)
	await use_chest()
	if not proof(host.active.state.value.receipts.has("income:scatter22_P11"),"recover the original five-coin cache on the crossbeam"):return
	await walk(1410)
	if not proof(await stand(864),"drop onto the low catching net below the coin perch"):return
	await walk(1160)
	if not proof(await stand(1014),"drop from the cash perch into the sheltered bed"):return
	await walk(769)
	touch.move(-1)
	for i in 260:
		await physics_frame
		if p.position.x<493 and p.position.y<492:touch.move(0)
		if p.is_on_floor() and p.position.y<505:break
	touch.move(0)
	if not proof(p.is_on_floor() and p.position.y<505,"steer the west bellows' arc back to the top of the cutbank"):return
	await walk(70)
	await through("P10","d012",-1)

func paired() -> void:
	for row in [["P12","d013",1550,-1,750],["P10","d012",2000,1,500]]:
		if not await room_at(row[0],row[1],row[2]):return
		if not proof(await side("P11",row[1],row[3]) and await stand(row[4]),"enter on foot from "+row[0]):return

func run() -> void:
	configure_capture()
	await start_concept_host()
	match mode:
		"east","east-seam": await eastbound()
		"west","west-seam","early-cutter": await westbound()
		"paired": await paired()
		_: proof(false,"known route mode")
	await finish()
