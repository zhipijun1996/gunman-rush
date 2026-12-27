extends SceneTree
## Continuous routes use the normal input router. Only stand() positions
## the player for isolated ditch, wall, doorway and reload probes.

const Stage = preload("res://game/room_play/stage/host.gd")
const Replay = preload("res://game/room_play/replay.gd")
var host: Stage
var s: OrdinaryRoomSession
var checks := 0
var failures := 0
var patrol_limits := {}
var slot := "freight_%d_%d"%[OS.get_process_id(),Time.get_ticks_usec()]

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label," at ",s.player.position," ",host.last_error)

func drive(commands: Array) -> void:
	var replay := Replay.new()
	replay.commands = commands
	while replay.segment < commands.size()-1 or replay.remaining:
		replay.drive(s.controller.router,s.controller.active and not paused)
		await physics_frame
		for id in patrol_limits:
			var x: float = s.room.enemies[id].motor.position.x
			patrol_limits[id] = Vector2(minf(x,patrol_limits[id].x),maxf(x,patrol_limits[id].y))

func stand(at: Vector2) -> void:
	s.player.reset_at(at)
	await drive([[5,""]])
	check(s.player.grounded_contact() and s.player.position.distance_to(at)<1,"stood "+str(at))

func open(east: bool, profile := false) -> bool:
	host = Stage.new()
	host.scripted = true
	if profile: host.slot = slot
	host.start_room = "P14"
	host.wall_climb = east
	host.start_edge = "d221" if east else "d018"
	root.add_child(host)
	if not host.active:
		printerr("Failed to open P14 ",host.last_error)
		quit(1)
		return false
	s = host.active
	print("start ",s.player.position," ",s.content_enemy_gold," ",s.content_context.get("enemy_budget_review")," ",s.state.value.flags)
	await drive([[8,""]])
	return true

func close() -> void:
	await s.audio_service.shutdown()
	host.free()
	await physics_frame

func floor_at(y: float) -> bool:
	return s.player.grounded_contact() and absf(s.player.position.y+18-y)<1

func log_step(label: String) -> void:
	print(label," at ",s.player.position," hp=",s.controller.actor_resources.health.current,
		" coins=",s.services.ledger().gold," drops=",s.services.ledger().get("drops",{}).size(),
		" state=",s.controller.traversal.state," error=",host.last_error)

func run() -> void:
	RenderingServer.render_loop_enabled = false
	if not await open(false): return
	await outbound()
	await high_stop("R")
	await recover()
	await close()
	if not await open(true): return
	await inbound()
	await close()
	if not await open(true): return
	await climb()
	await close()
	if not await open(false,true): return
	await combat()
	var filename := s.state.storage.path
	await close()
	if not await open(false,true): return
	await high_stop("L")
	await stand(Vector2(80,525))
	await drive([[70,"R"],[26,"RJ"],[74,"R"],[30,""]])
	log_step("reloaded")
	check(floor_at(562) and s.services.ledger().gold==6 and s.services.ledger().drops.is_empty(),
		"no second payment")
	check(s.room.enemies.bank_grub.health.terminal and s.room.enemies.grass_grub.health.terminal,
		"both defeated on reload")
	await close()
	for suffix in ["",".backup",".tmp"]:
		if FileAccess.file_exists(filename+suffix): DirAccess.remove_absolute(filename+suffix)
	print("P14 checks=",checks," failures=",failures)
	quit(1 if failures else 0)

func outbound() -> void:
	var original := WorldRoomDocument.read("res://rooms/world/P14.json")
	check(host.active_doc.exits==original.exits and host.active_doc.bounds==original.bounds,"original gates")
	var review: Dictionary = s.content_context.enemy_budget_review
	check(review.count_delta==2 and review.coin_delta==6 and
		s.content_enemy_gold=={"grass_grub":3,"bank_grub":3},"native profiles")
	patrol_limits = {"grass_grub":Vector2(INF,-INF),"bank_grub":Vector2(INF,-INF)}
	check(floor_at(543) and not s.controller.traversal.wall_enabled,"west spawn")
	await drive([[24,"R"],[26,"RJ"],[19,"R"],[26,"RJ"],[20,"R"]])
	check(floor_at(562),"from bank to middle")
	await drive([[26,"RJ"],[34,"R"],[26,"RJ"],[20,"R"]])
	log_step("outbound")
	print("patrol limits ",patrol_limits)
	check(patrol_limits=={"grass_grub":Vector2(631,752),"bank_grub":Vector2(244,314)},"turning points")
	patrol_limits.clear()
	check(floor_at(518) and s.controller.actor_resources.health.current==5,"clean outward jumps")
	await drive([[125,"R"],[20,""]])
	log_step("denied")
	check(host.active==s and host.last_error=="passage_requirements_unmet" and floor_at(518),"d221 refusal")
	await drive([[30,"L"],[8,""]])
	check(s.player.position.x<1400 and s.controller.active,"leave refused door")

func high_stop(side: String) -> void:
	var east := side=="R"
	await stand(Vector2(1420,500) if east else Vector2(80,525))
	await drive([[7,side+"J"],[22,side+"F"]])
	log_step("above door "+side)
	check(absf(s.player.position.x-(1488 if east else 12))<1 and s.player.position.y<325 and
		not host.crossing,"blocked above opening")
	await drive([[10,"L" if east else "R"],[40,""]])

func recover() -> void:
	await stand(Vector2(924,608))
	await drive([[4,"RJ"],[36,"R"],[10,""]])
	log_step("short jump")
	check(floor_at(626) and not s.controller.traversal.wall_enabled,"short jump falls back")
	await drive([[10,"LJ"],[12,"L"],[24,""]])
	log_step("back to grass")
	check(floor_at(562),"no W recovery")
	await drive([[14,"RJ"],[24,"R"],[10,""]])
	check(floor_at(518),"relaunch")
	await stand(Vector2(924,608))
	await drive([[14,"RJ"],[24,"R"],[10,""]])
	log_step("direct jump")
	check(floor_at(518),"long jump clears 108 without W")
	await stand(Vector2(924,608))
	await drive([[7,"J"],[24,"F"]])
	log_step("upward recoil")
	check(s.player.position.y<420,"down shot rises further than jump")
	await drive([[45,""]])
	check(floor_at(626),"safe recoil return")
	for side in ["L","R"]:
		await stand(Vector2(472,596))
		await drive([[12,side+"J"],[8,side],[20,""]])
		log_step("left ditch "+side)
		check(floor_at(543 if side=="L" else 562),"left ditch exit "+side)

func inbound() -> void:
	check(floor_at(518) and s.controller.traversal.wall_enabled,"east spawn")
	await drive([[90,"L"],[26,"LJ"],[34,"L"],[26,"LJ"],[24,"L"]])
	check(floor_at(562),"from bridge to middle")
	await drive([[26,"LJ"],[20,"L"],[26,"LJ"],[25,"L"],[8,""]])
	log_step("inbound")
	check(floor_at(543) and s.player.position.x<150 and s.controller.actor_resources.health.current==5,
		"clean return jumps")
	check(s.services.ledger().gold==0,"no pass award")
	await drive([[42,"R"],[5,""]])
	log_step("bank contact")
	check(s.controller.actor_resources.health.current<5,"bank contact hurts")

func climb() -> void:
	await stand(Vector2(924,608))
	await drive([[4,"RJ"],[8,"R"]])
	log_step("attach")
	check(s.controller.traversal.state==&"wall_attach","W attach")
	await drive([[5,"RJ"]])
	log_step("kick")
	check(s.controller.traversal.state==&"wall_kick","W kick")
	await drive([[38,"R"],[12,""]])
	check(floor_at(518),"W recovery")
	await drive([[50,"L"],[10,""]])
	check(floor_at(626),"walk off the bridge")
	await drive([[15,"LJ"],[58,"L"],[15,""]])
	log_step("contact")
	check(s.controller.actor_resources.health.current<5 and not s.room.enemies.grass_grub.health.terminal,
		"unopposed grass patrol hurts")

func combat() -> void:
	await drive([[24,"R"],[24,"RF",1,0]])
	log_step("first hit")
	check(s.player.position.x<180 and s.room.enemies.bank_grub.health.current==4,"recoil and hit")
	await drive([[24,"RF",1,0]])
	log_step("bank defeated")
	check(s.room.enemies.bank_grub.health.terminal and s.services.ledger().gold==0,"unclaimed bank drops")
	await drive([[28,"R"],[30,""]])
	log_step("bank pickup")
	check(s.services.ledger().gold==3,"bank pickup")
	await drive([[26,"R"],[26,"RJ"],[27,"R"]])
	log_step("fire from grass")
	check(floor_at(562),"ready on grass")
	await drive([[29,"RF",1,0]])
	s.state.storage.blocked = true
	await drive([[29,"RF",1,0]])
	log_step("blocked defeat")
	check(s.pending_defeats.has("grass_grub") and s.services.ledger().drops.is_empty(),"no premature drop")
	s.state.storage.blocked = false
	await drive([[60,""]])
	log_step("grass defeated")
	check(s.room.enemies.grass_grub.health.terminal and s.pending_defeats.is_empty() and
		s.services.ledger().drops.size()==3,"retry defeated grass")
	s.state.storage.blocked = true
	await drive([[26,"R"],[35,""]])
	log_step("blocked pickup")
	check(s.services.ledger().gold==3 and s.services.ledger().drops.size()==3 and
		s.state.error=="write_blocked","no premature credit")
	s.state.storage.blocked = false
	# Walk both sides of the scatter after the pickup transaction is writable again.
	await drive([[35,"L"],[61,"R"],[30,""]])
	log_step("all coins")
	check(s.services.ledger().gold==6 and s.services.ledger().drops.is_empty(),"six collected coins")
