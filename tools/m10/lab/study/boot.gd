extends SceneTree
# Isolated exercise. Only the JSON adapter and replay host are local.
class LabRoom extends FixedWorldRoom:
	func _ready(): pass
	func _draw(): pass

# A projectile domain only. No profile, room loader, campaign or reward observers.
class LabSession extends OrdinaryRoomSession:
	func _ready() -> void: pass
	func _physics_process(_delta: float) -> void: pass

const Elements = preload("res://study/elements.gd")
var session: LabSession
var lab: LabRoom
var player: PlayerMotor
var ctrl: PlayerController
var policy: FrameDamagePolicy
var data: Dictionary
var commands: Array
var trace := []
var out_path := ""
var events := []
var tick := -1
var segment := -1
var remaining := 0
var spawn:Vector2
var passage := ""
var previous := Vector2.ZERO
var discovery := Rect2()
var known := false
var has_wall := false
var gear := 0
var coins := 0
var capturing := false
var source: StringName = &"keyboard_mouse"

func _initialize():
	call_deferred("start")

var cutaway:Node
var server := ""
func start():
	var args := OS.get_cmdline_user_args()
	if args.size() and args[0].begins_with("server="):
		server=args[0].trim_prefix("server=")
		poll()
	else:
		prepare(Array(args))

func poll():
	while not FileAccess.file_exists(server):
		OS.delay_msec(5)
	var request=JSON.parse_string(FileAccess.get_file_as_string(server))
	DirAccess.remove_absolute(server)
	if request[0]=="quit":
		quit()
		return
	prepare(request)

func prepare(args:Array):
	seed(86)
	lab=LabRoom.new()
	session=LabSession.new()
	session.room=lab
	session.state.value={"services":WorldServices.empty_ledger(),"story_hosts":{}}
	session.services.state=session.state
	lab.services=session.services
	policy=FrameDamagePolicy.new()
	tick=-1
	remaining=0
	segment=-1
	coins=0
	gear=0
	has_wall="W" in args
	for arg:String in args:
		if arg.begins_with("coins="): coins=int(arg.trim_prefix("coins="))
		if arg.begins_with("gear="): gear=int(arg.trim_prefix("gear="))
	lab.set_meta("W",has_wall)
	lab.set_meta("gear",gear)
	events=[]
	trace=[]
	var room_path := "res://study/room.json"
	for arg in args:
		if arg.begins_with("room="): room_path = arg.trim_prefix("room=")
	capturing = "capture" in args
	lab.set_meta("capture",capturing)
	var entry: String = args[0] if args.size() > 0 else "left"
	data = JSON.parse_string(FileAccess.get_file_as_string(room_path))
	commands = JSON.parse_string(FileAccess.get_file_as_string(args[1])) if args.size()>1 else [[120,""]]
	out_path=args[2] if args.size()>2 else ""
	lab.name="Lab"
	lab.room_id="lab"
	lab.region_id="windchime_plains"
	lab.set_meta("tick",tick)
	lab.set_meta("entry",entry)
	var origin:Array=data.get("spawn",[64,342])
	spawn=Vector2(origin[0],origin[1])
	passage=""
	known=false
	lab.set_meta("discovered",known)
	lab.set_meta("tick_found",-100 if known else -1)
	lab.set_meta("coins",coins)
	root.add_child(session)
	session.add_child(lab)
	current_scene=session
	if capturing:
		var scene=load("res://study/scenery.gd").new()
		lab.add_child(scene)
		scene.setup(data)
	for group in ["solids","ledges"]:
		for raw in data.get(group,[]):
			var rect=Rect2(raw[0],raw[1],raw[2],raw[3])
			var body=StaticBody2D.new()
			body.position=rect.get_center()
			body.collision_layer=1
			body.collision_mask=0
			body.set_meta("world_ground",rect)
			var collision=CollisionShape2D.new()
			collision.name="CollisionShape2D"
			collision.shape=RectangleShape2D.new()
			collision.shape.size=rect.size
			if group=="ledges":
				lab.one_way_indices.append(lab.platforms.size())
				collision.one_way_collision=true
				body.add_to_group("one_way_platform")
			lab.platforms.append(rect)
			body.add_child(collision)
			lab.add_child(body)
	player=load("res://game/player/player.tscn").instantiate()
	player.position=spawn
	previous=player.position
	player.get_node("KeyboardMouseAdapter").process_mode=Node.PROCESS_MODE_DISABLED
	player.get_node("GamepadAdapter").process_mode=Node.PROCESS_MODE_DISABLED
	lab.add_child(player)
	ctrl=player.get_node("Controller")
	if not ctrl.enable_shot_energy():
		push_error("Failed to install formal time-energy v2")
		quit(1)
		return
	for arg:String in args:
		if arg.begins_with("hp="): ctrl.actor_resources.health.restore_value(float(arg.trim_prefix("hp=")))
		if arg.begins_with("energy="): ctrl.actor_resources.stamina.restore_value(float(arg.trim_prefix("energy=")))
		if arg.begins_with("ammo="): ctrl.action_resources.shot_charges=clampi(int(arg.trim_prefix("ammo=")),0,ctrl.action_resources.tuning.max_air_shots)
	if has_wall: ctrl.traversal.grant(&"wall_climb")
	ctrl.traversal.action_changed.connect(func(action): events.append(str(action)))
	session.player=player
	session.controller=ctrl
	session.policy=policy
	policy.lifetime=session.lifetime
	lab.add_child(policy)
	policy.register_player_controller(ctrl)
	policy.register_target(&"player",ctrl.actor_resources.health,true)
	policy.player_fatal.connect(ctrl.die)
	lab.element_policy=policy
	var anchor=player.position
	policy.environment_return_requested.connect(func():
		if ctrl.return_to_segment(anchor):
			lab.element_runtime.reset_section("main")
			policy.lifetime.invalidate_actor()
			policy.protect_player()
			events.append("return"))
	var install_error := spawn_enemies()
	if not install_error: install_error=Elements.install(lab,ctrl,policy,data.get("devices",[]))
	if install_error:
		push_error(install_error)
		quit(1)
		return
	for key in ["extra","detail"]:
		if not data.has(key): continue
		var path:String=data[key]
		if path not in ["res://first/extra.gd","res://second/extra.gd","res://joint/extra.gd","res://first/detail.gd","res://second/detail.gd","res://joint/detail.gd"]:
			push_error("Unknown module")
			quit(1)
			return
		var extension=load(path).new()
		lab.add_child(extension)
		extension.setup(lab,player,ctrl,policy,data.get("novel",{}) if key=="extra" else data)
	ctrl.jump_ability.jumped.connect(func(): events.append("jump"))
	ctrl.landed.connect(func(): events.append("land"))
	ctrl.interact_requested.connect(collect)
	ctrl.shoot_ability.shot_fired.connect(func(_a,_b): events.append("shot"))
	ctrl.shoot_ability.shot_rejected.connect(func(reason): events.append("rejected_"+str(reason)))
	ctrl.actor_resources.health.changed.connect(func(_a): events.append("hp"))
	var camera:Node
	if capturing:
		camera=load("res://study/capture.gd").new()
		lab.add_child(camera)
		camera.setup(data,player)
	cutaway=null
	physics_frame.connect(drive)
	process_frame.connect(observe)

func remember(key: String) -> bool:
	session.state.value.story_hosts[key]="done"
	return true

func spawn_enemies() -> String:
	var memory: Dictionary = session.state.value.story_hosts
	for index in data.get("enemies",[]).size():
		var enemy: Dictionary = data.enemies[index]
		var behavior := str(enemy.id).trim_prefix("plains_")
		var uid := str(enemy.get("uid","enemy_%d"%index))
		if not EnemyBehaviorRegistry.supports_behavior(StringName(behavior)): return "Unsupported enemy: "+behavior
		if lab.enemies.has(uid) or lab.creatures.has(uid): return "Duplicate enemy uid: "+uid
		var row := {"behavior":behavior,"id":uid,"point":[enemy.x,enemy.y]}
		if behavior=="shell_beetle":
			var def: Dictionary = WorldElementCatalog.catalog().definitions["enemy.shell_beetle"]
			row.escape_path=enemy.get("escape_path",def.defaults.escape_path)
		if enemy.has("max_health"): row.max_health=enemy.max_health
		var actor := lab.spawn_enemy(row,ctrl,policy,policy.lifetime,enemy.get("saved",{}),player.position)
		if not actor: return "Failed to spawn "+uid
		if behavior=="shell_beetle":
			var key := "creature:"+lab.room_id+"/"+uid
			var dead := "shell:"+key
			if enemy.get("settled",false): remember(key)
			if enemy.get("dead",false): remember(dead)
			actor.attack_behavior.bind_memory(memory.has(key),remember.bind(key),memory.has(dead),remember.bind(dead))
			actor.attack_behavior.cue.connect(func(cue): events.append(uid+":"+str(cue)))
	return ""

func collect():
	if not data.get("coins",[]).size(): return
	var target=Vector2(data.coins[0],data.coins[1]-18)
	if coins==0 and player.grounded_contact() and player.position.distance_to(target)<=35:
		coins=int(data.get("coin_amount",6))
		lab.set_meta("coins",coins)
		events.append("coins")

func drive():
	tick+=1
	lab.set_meta("tick",tick)
	var edge=remaining<=0
	if edge:
		segment+=1
		if segment>=commands.size():
			quit()
			return
		remaining=int(commands[segment][0])
	remaining-=1
	var command=commands[segment]
	var keys:String=command[1]
	var router=ctrl.router
	router.set_source_axis(source,int("R" in keys)-int("L" in keys),true)
	router.set_jump_held(source,"J" in keys)
	if edge:
		if "D" in keys: router.request_action(&"drop_through")
		if "E" in keys: router.request_action(&"interact")
		if "F" in keys:
			var dir=Vector2(command[2],command[3]) if command.size()>=4 else Vector2.DOWN
			router.set_aim(source,dir,false)
			router.primary_release(dir)

func observe():
	if tick<0 or segment>=commands.size(): return
	update_passage()
	var enemies=[]
	for uid:String in lab.enemies:
		var actor:EnemyActor = lab.enemies[uid]
		enemies.append({"uid":uid,"x":actor.motor.position.x,"y":actor.motor.position.y,"hp":actor.health.current,"state":str(actor.attack_behavior.state) if actor.attack_behavior else "idle"})
	for uid: String in lab.creatures:
		var actor: EnemyActor = lab.creatures[uid]
		var behavior := actor.attack_behavior
		var key := "creature:"+lab.room_id+"/"+uid
		var memory: Dictionary = session.state.value.story_hosts
		enemies.append({"uid":uid,"x":actor.motor.position.x,"y":actor.motor.position.y,"hp":actor.health.current,
			"state":str(behavior.state),"tuck":behavior.tucked_left,"pinned":behavior.pinned,
			"startled":memory.has(key),"dead":memory.has("shell:"+key)})
	trace.append({"t":tick,"x":player.position.x,"y":player.position.y,"vx":player.velocity.x,"vy":player.velocity.y,
		"discovered":known,"W":has_wall,"gear":gear,"wall":ctrl.traversal.state==&"wall_attach","state":str(ctrl.traversal.state),"exit":passage,"floor":player.is_on_floor(),"hp":ctrl.actor_resources.health.current,"energy":ctrl.actor_resources.stamina.current,"ammo":ctrl.action_resources.shot_charges,
		"wind_y":player.wind_velocity.y,"coins":coins,"events":events,"enemies":enemies,"cd":ctrl.shoot_ability.cooldown_remaining,"jumps":ctrl.jump_ability.used_jumps})
	if cutaway: trace.back()["cover"]=cutaway.observe_frame(tick)
	if lab.has_meta("detail_trace"):
		trace.back()["detail"]=lab.get_meta("detail_trace").duplicate(true)
	if lab.has_meta("extra_trace"):
		trace.back()["extra"]=lab.get_meta("extra_trace").duplicate(true)
	if not data.get("devices",[]).is_empty(): trace.back()["devices"]=Elements.observe(lab)
	events=[]
	if segment==commands.size()-1 and remaining<=0:
		if out_path:
			var file=FileAccess.open(out_path+".part",FileAccess.WRITE)
			file.store_string(JSON.stringify(trace))
			file.close()
			DirAccess.rename_absolute(out_path+".part",out_path)
		else: print(trace.back())
		if not server:
			quit()
		else:
			physics_frame.disconnect(drive)
			process_frame.disconnect(observe)
			session.queue_free()
			call_deferred("poll")

func update_passage():
	if passage: return
	var gate:Array=data.get("goal",[])
	if gate.size()==4 and Rect2(gate[0],gate[1],gate[2],gate[3]).has_point(player.position):
		passage="goal"
		events.append("goal")
