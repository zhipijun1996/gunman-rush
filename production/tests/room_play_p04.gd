extends "res://tests/room_play_world_parts.gd"
## Stage-level probes with isolated profile storage. Only fixture placement
## resets the contact sweep. Movement and interactions use the live controller.
const DISCOVERY := "discover_p04_old_road_niche"
const REWARD := "wr_TG01"

func place(at: Vector2) -> void:
	s.lifetime.invalidate_actor()
	s.player.reset_at(at)

func falls(axis := -1) -> void:
	var entry := s.recovery.entry_point
	var health := s.controller.actor_resources.health
	var hp := health.current
	var epoch := s.lifetime.actor_epoch
	check(s.recovery.entry_verified and s.room.spike_strips.size() == 6,"authored spike strips and safe arrival")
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

func well() -> void:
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
	await frames(8)
	check(revision==s.state.revision,"no second discovery")
	await open("P04","right")
	check(s.room.get_meta("tick_found")==-100 and s.state.has(DISCOVERY),"known on reload")
	var point := FixedWorldProvider.point(s.active_document.sites[REWARD].at)
	place(point)
	await frames(5)
	await use()
	check(s.player.grounded_contact() and not s.acquisition.active and s.room.get_meta("gear")==1 and
		s.state.value.gear_ids.carried==["TG01"] and s.state.value.inventory.get("time_gear")==1,"reload cannot duplicate TG01")

func fatal() -> void:
	var cycle: int = s.state.value.cycle
	s.controller.actor_resources.health.restore_value(1)
	s.controller.router.request_action(&"drop_through")
	await frames(180)
	s = host.active
	check(s.state.value.cycle==cycle+1 and s.controller.active and s.player.grounded_contact() and
		s.state.value.gear_ids.carried==["TG01"] and s.state.has(DISCOVERY),"lethal deck fall respawns with both receipts")

func westbound() -> void:
	# Start with ordinary equipment. The lower route must not force either secret.
	await open("P04","right","route")
	var playback := preload("res://game/room_play/replay.gd").new()
	playback.commands = [
		[12,""],[46,"L"],[14,"LJ"],[36,"L"],[14,"LJ"],[35,"LF",1,0],
		[15,"LJ"],[112,"L"],[9,"LJ"],[79,"L"],[10,"LJ"],[45,"LF"],
		[16,"LJ"],[53,"LF",1,0],[25,"L"],[16,"LJ"],[67,"LF",1,0],[14,"LJ"],[128,"L"]
	]
	var hp := s.controller.actor_resources.health.current
	for cmd: Array in playback.commands:
		for i in cmd[0]:
			playback.drive(host.active.controller.router,host.active.controller.active and not paused)
			await physics_frame
	await frames(40)
	s = host.active
	check(s.room.room_id=="P05" and s.state.value.entry=="d004" and not host.crossing and
		s.controller.actor_resources.health.current==hp and not s.state.has("W") and
		not s.state.has(DISCOVERY) and not s.state.value.receipts.has(REWARD),"no-damage underpass to P05")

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
	await fatal()
	await other_entries()
	await westbound()
	await finish()
