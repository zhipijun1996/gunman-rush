extends OrdinaryRoomSession
## One visit. Inherit the ordinary projectile, damage and lifetime domain.
## No campaign loader, profile writes, permanent rewards or default room art.
const Terrain = preload("terrain.gd")
const Components = preload("library/setup.gd")
const WorldParts = preload("world_parts.gd")
const Views = preload("views/setup.gd")

var data: Dictionary
var entry: String
var parts := Components.new()
var tick := -1
var events := []
var passage := ""
var previous: Vector2
var radius: Vector2
var known := false
var coins := 0
var gear := 0

func _physics_process(_delta: float) -> void:
	# Host drives begin_tick / finish_tick around the real physics step.
	pass

func build(document: Dictionary, arrival: String, carry: Dictionary, options: Dictionary) -> String:
	data = document
	entry = arrival
	if not data.entrance.has(entry):
		return "Unknown entrance %s in %s" % [entry,data.id]
	coins = int(carry.get("coins",0))
	gear = int(carry.get("gear",0))
	known = carry.get("discovered",false) or entry == data.get("discovery_entry","")
	var terrain := Terrain.new()
	room = terrain
	room.name = data.id
	room.room_id = data.id
	room.region_id = "windchime_plains"
	room.start_point = FixedWorldProvider.point(data.entrance[entry])
	state.value = {"services":WorldServices.empty_ledger(), "story_hosts":{}}
	services.state = state
	room.services = services
	room.set_meta("entry",entry)
	room.set_meta("tick",tick)
	room.set_meta("capture",options.visible)
	room.set_meta("filter",options.get("filter",""))
	room.set_meta("W",carry.get("W",false))
	room.set_meta("coins",coins)
	room.set_meta("gear",gear)
	room.set_meta("gear_available",WorldParts.gear_available(data.id,room.get_meta("W")))
	room.set_meta("discovered",known)
	room.set_meta("tick_found",-100 if known else -1)
	add_child(room)
	terrain.build_surface(data)
	var error := parts.before_terrain(self,data,events_append,options.get("progress",""))
	if error: return error
	if options.visible:
		Views.install_scenery(room,data,options)

	player = preload("res://game/player/player.tscn").instantiate()
	player.position = room.start_point
	previous = player.position
	radius = player.get_node("CollisionShape2D").shape.size * 0.5
	if options.replay:
		player.get_node("KeyboardMouseAdapter").process_mode = Node.PROCESS_MODE_DISABLED
		player.get_node("GamepadAdapter").process_mode = Node.PROCESS_MODE_DISABLED
	room.add_child(player)
	controller = player.get_node("Controller")
	controller.router.set_meta(&"world_up_interaction",true)
	if not controller.enable_shot_energy(): return "Failed to install time-energy v2"
	if carry.has("hp"): controller.actor_resources.health.restore_value(float(carry.hp))
	if carry.has("energy"): controller.actor_resources.stamina.restore_value(float(carry.energy))
	if carry.has("ammo"):
		var resources := controller.action_resources
		resources.shot_charges = clampi(int(carry.ammo),0,resources.tuning.max_air_shots)
	if room.get_meta("W"): controller.traversal.grant(&"wall_climb")
	if not data.has("gun"):
		controller.traversal.action_changed.connect(func(action): events.append(str(action)))
	error = parts.bind_player()
	if error: return error
	policy = FrameDamagePolicy.new()
	policy.lifetime = lifetime
	room.add_child(policy)
	policy.register_player_controller(controller)
	policy.register_target(&"player",controller.actor_resources.health,true)
	policy.player_fatal.connect(controller.die)
	room.element_policy = policy
	policy.environment_return_requested.connect(_return_to_entry)
	error = parts.install()
	if error: return error
	Views.install_details(self,data,options)
	controller.jump_ability.jumped.connect(func(): events.append("jump"))
	controller.landed.connect(func(): events.append("land"))
	controller.interact_requested.connect(_take)
	controller.shoot_ability.shot_fired.connect(func(_a,_b): events.append("shot"))
	controller.shoot_ability.shot_rejected.connect(func(reason): events.append("rejected_"+str(reason)))
	controller.actor_resources.health.changed.connect(func(_a): events.append("hp"))
	return ""

func events_append(event: String) -> void:
	events.append(event)

func _return_to_entry() -> void:
	if controller.return_to_segment(room.start_point):
		room.element_runtime.reset_section("main")
		lifetime.invalidate_actor()
		policy.protect_player()
		events.append("return")

func _in_reach(item: String) -> bool:
	return data.has(item) and player.position.distance_to(FixedWorldProvider.point(data[item])-Vector2(0,18)) <= 35

func _take() -> void:
	if parts.take():
		events.append("gun")
	elif player.grounded_contact():
		if coins == 0 and _in_reach("coins"):
			coins = int(data.coin_amount)
			room.set_meta("coins",coins)
			events.append("coins")
		elif gear == 0 and _in_reach("gear") and room.get_meta("gear_available"):
			gear = 1
			room.set_meta("gear",gear)
			events.append("gear")

func begin_tick() -> bool:
	tick += 1
	room.set_meta("tick",tick)
	return parts.drive(tick)

func finish_tick() -> void:
	if passage: return
	var p := player.position
	if not known and data.has("discover"):
		var near := FixedWorldProvider.rect(data.discover).has_point(p)
		for zone: Array in data.get("other_discover",[]):
			if FixedWorldProvider.rect(zone).has_point(p): near = true
		if near:
			known = true
			events.append(data.discovery_event)
			room.set_meta("discovered",true)
			room.set_meta("tick_found",tick)
	passage = Terrain.crossing(data,previous,p,radius)
	if passage:
		if not data.has("gun"): events.append("exit:"+passage)
		room.set_meta("exit",passage)
	previous = p

func resources_at_exit() -> Dictionary:
	return {"hp":controller.actor_resources.health.current,
		"energy":controller.actor_resources.stamina.current,
		"ammo":controller.action_resources.shot_charges,
		"W":controller.traversal.has_capability(&"wall_climb"),
		"discovered":known, "gear":gear, "coins":coins}
