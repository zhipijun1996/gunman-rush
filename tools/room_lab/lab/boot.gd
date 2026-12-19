extends SceneTree
# Isolated exercise. Only the JSON adapter and replay host are local.
class LabRoom extends FixedWorldRoom:
	func _ready(): pass
	func _draw(): pass

# A projectile domain only. No profile, room loader, campaign or reward observers.
class LabSession extends OrdinaryRoomSession:
	func _ready() -> void: pass
	func _physics_process(_delta: float) -> void: pass

const Elements = preload("res://lab/elements.gd")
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
const ENTRANCE := {"bottom": Vector2(278,1092), "right": Vector2(1828,700), "left": Vector2(72,1025), "top": Vector2(900,106)}
var coins := 0
var capturing := false
var source: StringName = &"keyboard_mouse"

func _initialize():
	call_deferred("start")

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
	events=[]
	trace=[]
	var room_path := "res://lab/room.json"
	for arg in args:
		if arg.begins_with("room="): room_path = arg.trim_prefix("room=")
	capturing = "capture" in args
	var entry: String = args[0] if args.size() > 0 else "right"
	data = JSON.parse_string(FileAccess.get_file_as_string(room_path))
	commands = JSON.parse_string(FileAccess.get_file_as_string(args[1])) if args.size()>1 else [[120,""]]
	out_path=args[2] if args.size()>2 else ""
	lab.name="Lab"
	lab.room_id="lab"
	lab.region_id="windchime_plains"
	lab.set_meta("tick",tick)
	lab.set_meta("coins",coins)
	root.add_child(session)
	session.add_child(lab)
	current_scene=session
	if data.get("shell",false):
		var shell=load("res://lab/shell.gd").new()
		lab.add_child(shell)
		shell.setup(lab,data)
	if capturing:
		var scene=load("res://lab/scenery.gd").new()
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
	var overrides: Dictionary = data.get("entrance",{})
	player.position=FixedWorldProvider.point(overrides[entry]) if overrides.has(entry) else ENTRANCE[entry]
	player.get_node("KeyboardMouseAdapter").process_mode=Node.PROCESS_MODE_DISABLED
	player.get_node("GamepadAdapter").process_mode=Node.PROCESS_MODE_DISABLED
	lab.add_child(player)
	ctrl=player.get_node("Controller")
	if not ctrl.enable_shot_energy():
		push_error("Failed to install formal time-energy v2")
		quit(1)
		return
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
	if data.has("extra") or data.has("novel"):
		var script_path: String = "res://lab/novel.gd"
		if data.has("extra"):
			if data.extra not in ["res://lab/extra_a.gd","res://lab/extra_b.gd","res://lab/extra_c.gd"]:
				push_error("Unsupported extra")
				quit(1)
				return
			script_path=data.extra
		var novel=load(script_path).new()
		lab.add_child(novel)
		novel.setup(lab,player,ctrl,policy,data.get("novel",{}))
	ctrl.jump_ability.jumped.connect(func(): events.append("jump"))
	ctrl.landed.connect(func(): events.append("land"))
	ctrl.interact_requested.connect(collect)
	ctrl.shoot_ability.shot_fired.connect(func(_a,_b): events.append("shot"))
	ctrl.shoot_ability.shot_rejected.connect(func(reason): events.append("rejected_"+str(reason)))
	ctrl.actor_resources.health.changed.connect(func(_a): events.append("hp"))
	if capturing:
		var camera=load("res://lab/capture.gd").new()
		lab.add_child(camera)
		camera.setup(data,player)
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
		if lab.enemies.has(uid) or lab.creatures.has(uid): return "Duplicate enemy uid: "+uid
		var row := {"behavior":behavior,"id":uid,"point":[enemy.x,enemy.y]}
		if behavior=="shell_beetle":
			var def: Dictionary = WorldElementCatalog.catalog().definitions["enemy.shell_beetle"]
			row.escape_path=enemy.get("escape_path",def.defaults.escape_path)
		var actor := lab.spawn_enemy(row,ctrl,policy,policy.lifetime,{},player.position)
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
		coins=6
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
	var enemies=[]
	for actor:EnemyActor in lab.enemies.values():
		enemies.append({"x":actor.motor.position.x,"y":actor.motor.position.y,"hp":actor.health.current,"state":str(actor.attack_behavior.state) if actor.attack_behavior else "idle"})
	for uid: String in lab.creatures:
		var actor: EnemyActor = lab.creatures[uid]
		var behavior := actor.attack_behavior
		var key := "creature:"+lab.room_id+"/"+uid
		var memory: Dictionary = session.state.value.story_hosts
		enemies.append({"uid":uid,"x":actor.motor.position.x,"y":actor.motor.position.y,"hp":actor.health.current,
			"state":str(behavior.state),"tuck":behavior.tucked_left,"pinned":behavior.pinned,
			"startled":memory.has(key),"dead":memory.has("shell:"+key)})
	trace.append({"t":tick,"x":player.position.x,"y":player.position.y,"vx":player.velocity.x,"vy":player.velocity.y,
		"floor":player.is_on_floor(),"hp":ctrl.actor_resources.health.current,"ammo":ctrl.action_resources.shot_charges,
		"wind_y":player.wind_velocity.y,"coins":coins,"events":events,"enemies":enemies,"cd":ctrl.shoot_ability.cooldown_remaining,"jumps":ctrl.jump_ability.used_jumps})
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
