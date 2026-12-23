extends "res://tests/room_play_world_parts.gd"
## Stage-level probes with isolated profile storage. Only fixture placement
## resets the contact sweep. Movement and interactions use the live controller.
const DISCOVERY := "discover_p04_old_road_niche"
const REWARD := "wr_TG01"

const FLYER := "wing"
const HEALTH := 9
var seeds: Array[float] = []
var warnings := 0
var attacks := 0

func binding_contract() -> void:
	var doc := s.active_document.duplicate(true)
	var link: Dictionary = doc.content_bindings.enemy_instances[FLYER]
	check(link.species_id=="species.d44f4f270319" and link.drop_profile_id=="drop.d44f4f270319.t1"
		and s.content_enemy_gold[FLYER]==20,"locked flying sentry profile")
	link.drop_profile_id = "drop.6438c1441a4e.t1"
	check(WorldContentRoomBridge.prepare(doc,host.catalog).get("error")=="content_enemy_drop_species_mismatch:"+FLYER,
		"cannot borrow ground fan payout")
	link.species_id = "species.6438c1441a4e"
	check(WorldContentRoomBridge.prepare(doc,host.catalog).get("error")=="content_enemy_species_mismatch:"+FLYER,
		"cannot borrow ground fan identity")
	for key in ["P02","P05"]:
		var neighbor := WorldContentRoomBridge.prepare(host.read_destination(key),host.catalog)
		check(neighbor.ok and (neighbor.enemy_gold.bell==5 if key=="P02" else
			neighbor.enemy_gold.west_fan==20 and neighbor.enemy_gold.east_fan==20),"unchanged payout "+key)

func observe_sentry() -> void:
	warnings = 0
	attacks = 0
	var watch: EnemyActor = s.room.enemies[FLYER]
	check(watch.health.current==HEALTH and watch.definition.stable_id==&"plains_fan_sentry"
		and watch.definition.aerial,"native flying sentry")
	seeds.clear()
	s.room.child_entered_tree.connect(func(node: Node):
		if node is EnemyAttackProjectile and node.behavior==watch.attack_behavior:
			seeds.append(node.behavior.locked_direction.angle_to(node.direction)))
	watch.attack_behavior.state_changed.connect(func(state: StringName):
		if state == &"telegraph": warnings += 1
		if state == &"attack": attacks += 1)

func place(at: Vector2) -> void:
	s.lifetime.invalidate_actor()
	s.player.reset_at(at)

func tread(x: float) -> Vector2:
	for raw: Array in s.active_document.play.solids:
		var box := FixedWorldProvider.rect(raw)
		if box.position.y < 700 and x >= box.position.x and x < box.end.x:
			return Vector2(x,box.position.y-18)
	check(false,"missing tread at x=%s" % x)
	return s.recovery.entry_point

func upper_terrain() -> void:
	# The exposed treads must support both feet. The intervening teeth
	# have independent damage strips rooted in the polygon underneath.
	for x: float in [2040,1785,1550,925,640,s.active_document.play.gear[0]]:
		check(s.recovery.safe(s.room,s.player,tread(x)),"solid tread at x=%s" % x)
	var space := s.player.get_world_2d().direct_space_state
	# Both gaps stay open through the underside, with room for the whole body.
	var opening := RectangleShape2D.new()
	opening.size = Vector2(24,400)
	var path := PhysicsShapeQueryParameters2D.new()
	path.shape = opening
	path.collision_mask = 1
	for x: float in [834,1732]:
		path.transform = Transform2D(0,Vector2(x,450))
		check(space.intersect_shape(path,1).is_empty(),"clear gap at x=%s" % x)
	var upper := 0
	for strip: Dictionary in s.room.spike_strips:
		var box := FixedWorldProvider.rect(strip.bounds)
		if box.end.y >= 700: continue
		upper += 1
		for x: float in [box.position.x+1,box.get_center().x,box.end.x-1]:
			var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(
				Vector2(x,box.position.y),Vector2(x,box.end.y+2),1))
			check(not hit.is_empty() and absf(hit.position.y-box.end.y)<0.1,
				"support beneath %s at %s" % [strip.id,x])
	check(upper==13,"upper spike beds")
	print("Verified upper spike beds ",upper)

func falls(axis := -1) -> void:
	var entry := s.recovery.entry_point
	var health := s.controller.actor_resources.health
	var hp := health.current
	var epoch := s.lifetime.actor_epoch
	check(s.recovery.entry_verified and s.room.spike_strips.size() == s.active_document.play.devices.size(),"authored spike strips and safe arrival")
	s.controller.router.set_move_axis(axis)
	for i in 110:
		await physics_frame
		if host.terrain_return: break
	check(host.terrain_return != null and paused and health.current == hp-1,"run into the notch")
	s.controller.router.set_move_axis(0)
	await frames(100)
	check(not paused and s.controller.active and s.player.grounded_contact() and
		s.player.position.distance_to(entry) < 2 and s.lifetime.actor_epoch == epoch+1 and
		s.state.value.hp == hp-1 and host.last_error.is_empty(),"one paid return to the entering side")

func gear_pickup() -> void:
	observe_sentry()
	var hp := s.controller.actor_resources.health.current
	var point := FixedWorldProvider.point(s.active_document.sites[REWARD].at)
	check(not s.state.has("W") and s.room.get_meta("gear_available"),"TG01 available before wall climb")
	place(tread(640))
	await frames(4)
	await use()
	check(s.player.grounded_contact() and not s.state.value.receipts.has(REWARD),"lower step out of reach")
	place(point+Vector2.UP*24)
	await use()
	check(not s.player.grounded_contact() and not s.state.value.receipts.has(REWARD),"airborne interaction rejected")
	await frames(18)
	check(s.player.grounded_contact() and s.state.value.gear_ids.carried.is_empty(),"landing alone gives nothing")
	s.state.storage.blocked = true
	await use()
	check(s.room.get_meta("gear")==0 and not s.state.value.receipts.has(REWARD) and
		not s.acquisition.active and s.state.value.gear_ids.carried.is_empty(),"failed grant remains collectible")
	s.state.storage.blocked = false
	await use()
	check(s.state.value.receipts.has(REWARD) and s.room.get_meta("gear")==1 and s.acquisition.active and
		s.state.value.gear_ids.carried==["TG01"] and s.state.value.inventory.get("time_gear")==1,"active unique TG01")
	check(not s.state.has(DISCOVERY) and not s.state.value.receipts.has("wr_TG02"),"pickup separate from passage and P03")
	await frames(120)
	check(s.room.enemies[FLYER].health.current==HEALTH and s.services.ledger().drops.is_empty() and
		s.services.ledger().gold==0 and warnings==0 and attacks==0,"gear without a kill, shot or currency")
	s.controller.router.request_action(&"drop_through")
	await frames(12)
	check(s.player.grounded_contact() and s.player.position.distance_to(point)<2,"solid reward tread")
	s.controller.router.set_move_axis(-1)
	await frames(85)
	s.controller.router.set_move_axis(0)
	await frames(5)
	print("West descent ",s.player.position)
	check(s.player.grounded_contact() and s.player.position.x<430 and s.player.position.y>480 and
		s.controller.actor_resources.health.current==hp and not s.state.has(DISCOVERY),"safe descent to the west exit")

func well() -> void:
	var hp := s.controller.actor_resources.health.current
	warnings = 0
	attacks = 0
	place(Vector2(1000,707))
	await frames(5)
	s.controller.router.request_action(&"drop_through")
	await frames(28)
	check(s.player.grounded_contact() and s.player.position.y>760 and not s.room.get_meta("discovered"),"first shelf still concealed")
	s.state.storage.blocked = true
	s.controller.router.request_action(&"drop_through")
	await frames(30)
	check(s.player.position.y>900 and not s.room.get_meta("discovered") and not s.state.has(DISCOVERY),"refused discovery stays concealed")
	s.state.storage.blocked = false
	await frames(3)
	check(s.state.has(DISCOVERY) and s.room.get_meta("discovered") and s.room.get_meta("tick_found")>0 and
		host.passage_attempts==0,"committed discovery precedes travel")
	var revision := s.state.revision
	await frames(120)
	check(revision==s.state.revision,"no second discovery")
	check(warnings==0 and attacks==0 and s.controller.actor_resources.health.current==hp,
		"well clear of sentry fire")
	await open("P04","right")
	check(s.room.get_meta("tick_found")==-100 and s.state.has(DISCOVERY) and
		s.room.enemies[FLYER].health.current==HEALTH,"discovery and live sentry on reload")
	var point := FixedWorldProvider.point(s.active_document.sites[REWARD].at)
	place(point)
	await frames(5)
	await use()
	check(s.player.grounded_contact() and not s.acquisition.active and s.room.get_meta("gear")==1 and
		s.state.value.gear_ids.carried==["TG01"] and s.state.value.inventory.get("time_gear")==1,"reload cannot duplicate TG01")

func sentry_drop() -> void:
	# Hold an exposed foothold through a real telegraph and three-seed volley.
	observe_sentry()
	var hp := s.controller.actor_resources.health.current
	place(tread(1785))
	await frames(120)
	check(s.player.grounded_contact() and warnings==0 and attacks==0,"upper bridge hidden by shoulder")
	place(tread(1550))
	await frames(190)
	print("Exposed ledge HP ",hp," -> ",s.controller.actor_resources.health.current,
		" warnings ",warnings," attacks ",attacks," angles ",seeds)
	check(warnings>0 and attacks>0 and seeds.size()>=3 and is_equal_approx(seeds[0],-.18)
		and is_zero_approx(seeds[1]) and is_equal_approx(seeds[2],.18),"live fan, three different headings")
	check(s.controller.actor_resources.health.current<hp and not host.terrain_return,"exposed bank under fire")
	# Resolve the defeat away from the pickup. Its four physical coins have
	# separate save transactions from the defeat and from one another.
	place(s.recovery.entry_point)
	await frames(5)
	s.state.storage.blocked = true
	damage(FLYER,HEALTH)
	await frames(5)
	check(s.pending_defeats.has(FLYER) and s.services.ledger().drops.is_empty(),"refused defeat stays pending")
	s.state.storage.blocked = false
	await frames(68)
	check(s.pending_defeats.is_empty() and s.state.value.receipts.has("income:enemy:P04/"+FLYER+":cycle:1") and
		s.services.ledger().drops.size()==4 and s.services.ledger().drops.values().all(func(row): return row.amount==5)
		and s.services.ledger().gold==0,"one uncollected payout after retry")
	await frames(42)
	var corpse: Dictionary = s.enemy_snapshot()[FLYER].get("corpse",{})
	print("Sentry remains ",corpse)
	check(not corpse.is_empty() and s.checkpoint(),"save settled remains")
	await open("P04","right")
	check(s.room.enemies[FLYER].health.terminal and s.services.ledger().drops.size()==4 and
		s.services.ledger().gold==0 and s.state.value.gear_ids.carried==["TG01"],"uncollected drop restored once")
	check(not corpse.is_empty() and s.enemy_snapshot()[FLYER].get("corpse",{})==corpse,"restored remains on bank")
	await frames(160)
	var first := ""
	for unit: Dictionary in s.room.loot.pickups:
		print("Resting coin ",unit.id," at ",unit.position)
		check(unit.loot_settled and s.recovery.safe(s.room,s.player,unit.position-Vector2(0,6)),
			"safe landing below coin "+unit.id)
		if first.is_empty() and unit.loot_settled:
			first = unit.id
			place(unit.position-Vector2(0,6))
	s.state.storage.blocked = true
	await frames(4)
	check(s.player.grounded_contact() and s.room.loot.can_collect(first) and s.services.ledger().gold==0,
		"refused physical pickup remains available")
	s.state.storage.blocked = false
	s._collect(first)
	s._collect(first)
	check(s.services.ledger().gold==5 and s.services.ledger().drops.size()==3,"one coin only")
	await open("P04","right")
	check(s.room.enemies[FLYER].health.terminal and s.services.ledger().gold==5 and
		s.services.ledger().drops.size()==3,"partial payout restored")
	for unit: Dictionary in s.room.loot.pickups.duplicate():
		if unit.claimed: continue
		place(unit.position-Vector2(0,6))
		await frames(5)
		check(s.player.grounded_contact() and not host.crossing,"remaining coin on safe footing")
	check(s.services.ledger().gold==20 and s.services.ledger().drops.is_empty(),"all coins paid once")

func fatal() -> void:
	place(Vector2(1968,979))
	await frames(5)
	check(s.player.grounded_contact(),"on underpass approach")
	var cycle: int = s.state.value.cycle
	s.controller.actor_resources.health.restore_value(1)
	s.controller.router.set_move_axis(1)
	await frames(180)
	s = host.active
	check(s.state.value.cycle==cycle+1 and s.controller.active and s.player.grounded_contact() and
		s.state.value.gear_ids.carried==["TG01"] and s.state.has(DISCOVERY) and
		s.room.enemies[FLYER].health.current==HEALTH,"lethal underpass fall revives guard and keeps both receipts")

func underpass(entry: String, destination: String, edge: String, commands: Array) -> void:
	await open("P04",entry,"route_"+entry)
	observe_sentry()
	var playback := preload("res://game/room_play/replay.gd").new()
	playback.commands = commands
	var hp := s.controller.actor_resources.health.current
	for cmd: Array in playback.commands:
		for i in cmd[0]:
			playback.drive(host.active.controller.router,host.active.controller.active and not paused)
			await physics_frame
	await frames(40)
	s = host.active
	print("Underpass ",entry," -> ",s.room.room_id," HP ",s.controller.actor_resources.health.current,
		" warnings ",warnings," attacks ",attacks)
	check(s.room.room_id==destination and s.state.value.entry==edge and not host.crossing and
		s.controller.actor_resources.health.current==hp and not s.state.has("W") and
		not s.state.has(DISCOVERY) and not s.state.value.receipts.has(REWARD),"no-damage underpass to "+destination)
	check(warnings==0 and attacks==0,"sentry stays quiet on route to "+destination)

func routes() -> void:
	await underpass("right","P05","d004",[
		[12,""],[46,"L"],[14,"LJ"],[36,"L"],[14,"LJ"],[35,"LF",1,0],
		[15,"LJ"],[112,"L"],[9,"LJ"],[79,"L"],[10,"LJ"],[45,"LF"],
		[16,"LJ"],[53,"LF",1,0],[25,"L"],[16,"LJ"],[67,"LF",1,0],[14,"LJ"],[128,"L"]
	])
	await underpass("left","P03","d003",[
		[12,""],[140,"R"],[16,"RJ"],[76,"RF",-1,0],[16,"RJ"],[78,"RF",-1,0],
		[22,"D"],[53,"R"],[9,"RJ"],[79,"R"],[10,"RJ"],[71,"RF"],
		[16,"RJ"],[48,"RF",-1,0],[14,"RJ"],[108,"R"]
	])

func other_entries() -> void:
	for entry in ["left","bottom"]:
		await open("P04",entry,entry)
		check(not s.state.has("W") and s.state.has(DISCOVERY)==(entry=="bottom") and
			s.state.value.gear_ids.carried.is_empty(),"independent side arrival "+entry)
		var hp := s.controller.actor_resources.health.current
		place(Vector2(1968,979))
		await frames(5)
		check(s.player.grounded_contact() and s.controller.actor_resources.health.current==hp,"safe at strip edge")
		await falls(1)
		if entry=="left":
			place(Vector2(1000,888))
			s.player.normal_velocity = Vector2.DOWN*800
			await frames(4)
			check(s.state.has(DISCOVERY) and s.room.get_meta("discovered") and
				host.passage_attempts==0 and s.state.value.gear_ids.carried.is_empty(),"fast approach reveals only the passage")

func run() -> void:
	await open("P04","right")
	binding_contract()
	upper_terrain()
	await falls()
	await gear_pickup()
	await well()
	await sentry_drop()
	await fatal()
	# Walking east from the low bank must hit the first bowl strip.
	place(tread(962))
	await frames(5)
	await falls(1)
	await other_entries()
	await routes()
	await finish()
