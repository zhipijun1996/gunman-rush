extends "res://tests/room_play_world_parts.gd"
## Stage-level probes with isolated profile storage. Only fixture placement
## resets the contact sweep. Movement and interactions use the live controller.
const DISCOVERY := "discover_p04_old_road_niche"
const REWARD := "wr_TG01"

var warnings := 0
var attacks := 0

func observe_sentry() -> void:
	warnings = 0
	attacks = 0
	var watch: EnemyActor = s.room.enemies.watch
	check(watch.health.current==3 and watch.definition.stable_id==&"plains_sentry","live three-hit sentry")
	watch.attack_behavior.state_changed.connect(func(state: StringName):
		if state == &"telegraph": warnings += 1
		if state == &"attack": attacks += 1)

func place(at: Vector2) -> void:
	s.lifetime.invalidate_actor()
	s.player.reset_at(at)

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
	s.state.storage.blocked = false
	await use()
	check(s.state.value.receipts.has(REWARD) and s.room.get_meta("gear")==1 and s.acquisition.active and
		s.state.value.gear_ids.carried==["TG01"] and s.state.value.inventory.get("time_gear")==1,"active unique TG01")
	check(not s.state.has(DISCOVERY) and not s.state.value.receipts.has("wr_TG02"),"pickup separate from passage and P03")
	await frames(120)
	check(s.room.enemies.watch.health.current==3 and s.services.ledger().drops.is_empty() and
		s.services.ledger().gold==0 and attacks==0,"gear without a kill, shot or currency")
	s.controller.router.request_action(&"drop_through")
	await frames(90)
	check(s.player.grounded_contact() and absf(s.player.position.y-767)<1 and
		s.controller.actor_resources.health.current==hp and not s.state.has(DISCOVERY),"safe descent onto west bank")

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
		s.room.enemies.watch.health.current==3,"discovery and live sentry on reload")
	var point := FixedWorldProvider.point(s.active_document.sites[REWARD].at)
	place(point)
	await frames(5)
	await use()
	check(s.player.grounded_contact() and not s.acquisition.active and s.room.get_meta("gear")==1 and
		s.state.value.gear_ids.carried==["TG01"] and s.state.value.inventory.get("time_gear")==1,"reload cannot duplicate TG01")

func sentry_drop() -> void:
	# Positive control for the quiet well and underpass. Hold the left
	# end of the exposed ledge until the ordinary volley lands.
	observe_sentry()
	var hp := s.controller.actor_resources.health.current
	place(Vector2(1828,392))
	await frames(162)
	print("Exposed ledge HP ",hp," -> ",s.controller.actor_resources.health.current,
		" warnings ",warnings," attacks ",attacks)
	check(warnings>0 and attacks>0 and s.controller.actor_resources.health.current==hp-1,
		"sentry engages a visible target")
	# Exercise the ordinary defeat ledger away from the coin, after the gear reload.
	place(s.recovery.entry_point)
	await frames(5)
	damage("watch",3)
	await frames(8)
	check(s.state.value.receipts.has("income:enemy:P04/watch:cycle:1") and
		s.services.ledger().drops.size()==1 and s.services.ledger().drops.values()[0].amount==5 and
		s.services.ledger().gold==0,"separate uncollected sentry drop")
	await open("P04","right")
	check(s.room.enemies.watch.health.terminal and s.services.ledger().drops.size()==1 and
		s.services.ledger().gold==0 and s.state.value.gear_ids.carried==["TG01"],"uncollected drop restored once")

func fatal() -> void:
	# The gear now overlooks safe ground. Drop through the lower deck shelf instead.
	var shelf := 0.0
	for raw: Array in s.active_document.play.ledges:
		var ledge := FixedWorldProvider.rect(raw)
		if ledge.position.x<2020 and ledge.end.x>2020 and ledge.position.y<805:
			shelf = maxf(shelf,ledge.position.y)
	place(Vector2(2020,shelf-18))
	await frames(5)
	check(s.player.grounded_contact(),"on deck approach")
	var cycle: int = s.state.value.cycle
	s.controller.actor_resources.health.restore_value(1)
	s.controller.router.request_action(&"drop_through")
	await frames(180)
	s = host.active
	check(s.state.value.cycle==cycle+1 and s.controller.active and s.player.grounded_contact() and
		s.state.value.gear_ids.carried==["TG01"] and s.state.has(DISCOVERY) and
		s.room.enemies.watch.health.current==3,"lethal deck fall revives guard and keeps both receipts")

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
	await falls()
	await gear_pickup()
	await well()
	await sentry_drop()
	await fatal()
	await other_entries()
	await routes()
	await finish()
