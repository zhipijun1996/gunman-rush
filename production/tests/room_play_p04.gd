extends "res://tests/room_play_world_parts.gd"
## Stage-level probes with isolated profile storage. Only fixture placement
## resets the contact sweep. Movement and interactions use the live controller.
const DISCOVERY := "discover_p04_old_road_niche"
const REWARD := "wr_TG01"

const Bridge = preload("res://game/room_play/views/causeway_dawn/room.gd")
const Veil = preload("res://game/room_play/views/causeway_veil.gd")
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

func bridge_geometry() -> void:
	var space := s.room.get_world_2d().direct_space_state
	for spike: Dictionary in s.room.spike_strips:
		var strip := FixedWorldProvider.rect(spike.bounds)
		var foot := Vector2(strip.get_center().x,strip.end.y)
		var surface := space.intersect_ray(PhysicsRayQueryParameters2D.create(foot-Vector2.DOWN*3,foot+Vector2.DOWN*3,1))
		check(surface.get("position",Vector2.ZERO).is_equal_approx(foot),"spike on solid "+spike.id)
	for point in [Vector2(1307,296),Vector2(1641,304)]:
		place(point-Vector2(0,18))
		await frames(4)
		check(s.player.grounded_contact() and absf(s.player.position.y+18-point.y)<1,"bridge footing "+str(point))
	var soffit := space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(1774,400),Vector2(1774,300),1))
	check(soffit.get("position",Vector2.ZERO).is_equal_approx(Vector2(1774,345.5)),"bevel is not a solid box")
	var through := space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(540,540),Vector2(1660,540),1))
	check(through.is_empty(),"no collision across the three piers")

func wheel_contacts() -> void:
	await open("P04","right","wheels")
	await frames(45)
	await bridge_geometry()
	var centers := {"vault_gap":Vector2(724,299),"high_lift":Vector2(2080,320),
		"pivot_lift":Vector2(2078,556),"first_lift":Vector2(1860,664)}
	var devices := s.parts.parts.devices
	check(devices.size()==13 and s.room.spike_strips.size()==9,"nine strips and four wheels")
	var hp := s.controller.actor_resources.health
	var half := (s.player.get_node("CollisionShape2D").shape as RectangleShape2D).size/2
	var sources: Array[StringName] = []
	s.policy.batch_resolved.connect(func(results):
		for result: DamageResult in results:
			sources.append(result.request.source_id))
	for uid: String in centers:
		var center: Vector2 = centers[uid]
		var gear := devices.get(uid) as WorldElementGear
		check(gear != null and gear.active and gear.state_scope=="attempt" and gear.drive_id.is_empty()
			and gear.travel==Vector2.ZERO and gear.path_mode=="linear","free spindle "+uid)
		if gear == null: continue
		var wheel := gear.hazard.wheel
		var angle := wheel.rotation
		var before := hp.current
		place(center-Vector2(half.x+35,0))
		await frames(3)
		check(wheel.global_position==center and wheel.rotation!=angle and hp.current==before,"rotates clear at +1 "+uid)
		place(center-Vector2(half.x+33,0))
		await frames(4)
		check(hp.current==before-1 and sources.back()==StringName("P04:"+uid) and not host.terrain_return
			and not paused and s.controller.active,"one point at -1 without recall "+uid)
	# A direct hit at one heart is lethal, even without a spike boundary.
	var cycle: int = s.state.value.cycle
	place(centers.pivot_lift)
	await frames(180)
	s = host.active
	check(s.state.value.cycle==cycle+1 and s.player.grounded_contact() and s.controller.active,"fatal wheel resets attempt")
	await frames(45)
	var full := s.controller.actor_resources.health.current
	place(centers.first_lift)
	for i in 60:
		await physics_frame
		if host.terrain_return: break
	check(host.terrain_return != null and s.controller.actor_resources.health.current==full-2,
		"fall through open wheel onto the spike deck")
	await frames(100)
	check(not paused and s.controller.active and s.player.position.distance_to(s.recovery.entry_point)<2,
		"spikes still recall after wheel damage")

# Both a missed recoil and a drop through the top grate should cost the
# upper wheel hit only. Wait past the old second wheel and spike impacts.
func east_recovery() -> void:
	for start in [Vector2(2214,410),Vector2(2061,235)]:
		place(start)
		await frames(5)
		check(s.player.grounded_contact(),"east approach "+str(start))
		var before := s.controller.actor_resources.health.current
		var epoch := s.lifetime.actor_epoch
		var playback := preload("res://game/room_play/replay.gd").new()
		playback.commands = [[12,"LJ"],[25,"L"],[95,""]] if start.y==410 else [[45,"D"],[80,""]]
		for cmd: Array in playback.commands:
			for i in cmd[0]:
				playback.drive(s.controller.router,s.controller.active and not paused)
				await physics_frame
		check(s.controller.actor_resources.health.current==before-1 and s.lifetime.actor_epoch==epoch
			and s.player.grounded_contact() and s.controller.active and absf(s.player.position.y-410)<1,
			"upper wheel fall stops on east grate "+str(start))

func falls(axis := -1) -> void:
	var entry := s.recovery.entry_point
	var health := s.controller.actor_resources.health
	var hp := health.current
	var epoch := s.lifetime.actor_epoch
	check(s.recovery.entry_verified and s.room.spike_strips.size() == 9,"authored spike strips and safe arrival")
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
	place(point+Vector2.UP*24)
	await use()
	check(not s.player.grounded_contact() and not s.state.value.receipts.has(REWARD),"airborne interaction rejected")
	await frames(18)
	check(s.player.grounded_contact() and s.state.value.gear_ids.carried.is_empty(),"landing alone gives nothing")
	s.state.storage.blocked = true
	await use()
	check(s.room.get_meta("gear")==0 and not s.state.value.receipts.has(REWARD) and
		not s.acquisition.active and s.state.value.gear_ids.carried.is_empty(),"failed grant remains collectible")
	await retry_gear("TG01")
	check(s.state.value.receipts.has(REWARD) and s.room.get_meta("gear")==1 and s.acquisition.active and
		s.state.value.gear_ids.carried==["TG01"] and s.state.value.inventory.get("time_gear")==1,"active unique TG01")
	check(not s.state.has(DISCOVERY) and not s.state.value.receipts.has("wr_TG02"),"pickup separate from passage and P03")
	await frames(120)
	check(s.room.enemies[FLYER].health.current==HEALTH and s.services.ledger().drops.is_empty() and
		s.services.ledger().gold==0 and warnings==0 and attacks==0,"gear without a kill, shot or currency")
	s.controller.router.request_action(&"drop_through")
	await frames(90)
	check(s.player.grounded_contact() and s.player.position.x<430 and s.player.position.y>480 and
		s.controller.actor_resources.health.current==hp and not s.state.has(DISCOVERY),"safe descent to the west exit")

func passage_veil() -> Veil:
	var veils := s.room.get_children().filter(func(node): return node is Veil)
	check(veils.size()==1,"one passage veil shared by both views")
	return veils[0] if veils.size()==1 else null

func bridge_actors() -> Array:
	return [s.player,s.room.enemies[FLYER],s.parts.parts.devices.first_lift.hazard.wheel]

func well() -> void:
	var art := s.room.get_node("PlayScenery") as Bridge
	var study := s.room.get_node("PlayGeometry") as Node2D
	var veil := passage_veil()
	check(art != null and art.cloth_detail != null and art.cloth_detail.cloth==veil,"embroidery follows the live veil")
	if not veil or not art or not art.cloth_detail: return
	check(study.get_script()==preload("res://game/room_play/views/causeway.gd")
		and art.is_visible_in_tree() and not study.visible,"finished causeway and original F6 study")
	var actors := bridge_actors()
	var hp := s.controller.actor_resources.health.current
	warnings = 0
	attacks = 0
	place(Vector2(1000,707))
	await frames(5)
	s.controller.router.request_action(&"drop_through")
	await frames(28)
	check(s.player.grounded_contact() and s.player.position.y>760 and not s.room.get_meta("discovered"),"first shelf still concealed")
	host.select(true)
	check(host.active==s and bridge_actors()==actors,"study keeps the player, sentry and wheel")
	check(study.is_visible_in_tree() and not art.visible and passage_veil()==veil
		and veil.is_visible_in_tree() and not art.cloth_detail.is_visible_in_tree(),"F6 keeps the live veil over the study")
	s.state.storage.blocked = true
	s.controller.router.request_action(&"drop_through")
	await frames(32)
	check(s.player.grounded_contact() and s.player.position.distance_to(Vector2(1000,982))<1
		and not s.room.get_meta("discovered") and not s.state.has(DISCOVERY)
		and veil.opened==0,"refused discovery stays concealed")
	var embroidery_z := art.z_index+art.cloth_detail.z_index
	check(veil.z_index>maxi(art.z_index,study.z_index) and veil.z_index<embroidery_z
		and embroidery_z<s.player.z_index,"closed veil covers the shaft but leaves the player visible")
	s.state.storage.blocked = false
	await frames(3)
	check(s.state.has(DISCOVERY) and s.room.get_meta("discovered") and s.room.get_meta("tick_found")>0 and
		host.passage_attempts==0,"committed discovery precedes travel")
	var opening := veil.opened
	host.select(false)
	check(art.is_visible_in_tree() and not study.visible and passage_veil()==veil and veil.is_visible_in_tree()
		and art.cloth_detail.is_visible_in_tree() and art.cloth_detail.cloth==veil
		and opening>0 and opening<1 and veil.opened==opening,"F6 preserves the opening in flight")
	check(host.active==s and bridge_actors()==actors,"restoring art keeps the player, sentry and wheel")
	var revision := s.state.revision
	await frames(120)
	check(revision==s.state.revision and veil.opened==1,"fully open without second discovery")
	check(warnings==0 and attacks==0 and s.controller.actor_resources.health.current==hp,
		"well clear of sentry fire")
	await open("P04","right")
	veil = passage_veil()
	check(reward_view().gear==Vector2.ZERO,"no TG01 cue on reload")
	check(s.room.get_meta("tick_found")==-100 and s.state.has(DISCOVERY) and veil and veil.opened==1
		and s.room.enemies[FLYER].health.current==HEALTH,"discovery and live sentry on reload")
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
	place(Vector2(1655,284))
	await frames(190)
	print("Exposed ledge HP ",hp," -> ",s.controller.actor_resources.health.current,
		" warnings ",warnings," attacks ",attacks," angles ",seeds)
	check(warnings>0 and attacks>0 and seeds.size()>=3 and is_equal_approx(seeds[0],-.18)
		and is_zero_approx(seeds[1]) and is_equal_approx(seeds[2],.18),"live fan, three different headings")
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
	check(s.state.value.receipts.has("income:enemy:P04/"+FLYER+":cycle:1") and
		s.services.ledger().drops.size()==4 and s.services.ledger().drops.values().all(func(row): return row.amount==5)
		and s.services.ledger().gold==0,"one uncollected payout after retry")
	await open("P04","right")
	check(s.room.enemies[FLYER].health.terminal and s.services.ledger().drops.size()==4 and
		s.services.ledger().gold==0 and s.state.value.gear_ids.carried==["TG01"],"uncollected drop restored once")
	await frames(160)
	var first := ""
	for unit: Dictionary in s.room.loot.pickups:
		print("Resting coin ",unit.id," at ",unit.position)
		check(unit.loot_settled and absf(unit.position.y-284)<1 and unit.position.x+PlainsLootMotion.radius(unit)<=1440,
			"coin clear of the bridge spikes")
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
	await wheel_contacts()
	await east_recovery()
	await open("P04","right")
	binding_contract()
	await falls()
	await gear_pickup()
	await well()
	await sentry_drop()
	await fatal()
	await other_entries()
	await routes()
	await finish()
