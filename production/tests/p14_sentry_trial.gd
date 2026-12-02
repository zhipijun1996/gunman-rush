extends "res://tests/plains_route_driver.gd"
## Compare the current P14 crossing with a temporary high-ledge sentry.
## The authored binding stays canonical. This host stages one candidate document
## through the normal decoder and services with an independent attempt.
const ROOM := "P14"
const EDGE := "d018"
const SENTRY := "p14_trial_high_sentry"
const BASELINE := "1322a0b7a37a1da52ae5f15eb91ad8e96f21826ca2eca352d1bed421bb756616"

class TrialHost extends WorldGameHost:
	var candidate := true

	func read_destination(id: String) -> Dictionary:
		var doc := super.read_destination(id)
		if not candidate or id != ROOM or doc.has("error"):
			return doc
		var source := catalog.room_document(id)
		if FileAccess.get_sha256(source.path) != BASELINE:
			return {"error":"p14_trial_baseline_changed"}
		var placing := WorldElementCatalog.instantiate_definition(
			"enemy.sentry", SENTRY, Vector2(1280,502), doc.root.properties.region_id)
		if placing.has("error"):
			return placing
		doc.entities.merge(placing.entities)
		var bindings: Dictionary = doc.get("content_bindings", {"enemy_instances": {}})
		var enemies: Dictionary = bindings.get("enemy_instances", {})
		enemies[SENTRY] = {"species_id":"species.7aa003bee373", "drop_profile_id":"drop.7aa003bee373.t0"}
		bindings.enemy_instances = enemies
		doc.content_bindings = bindings
		return WorldRoomDocument.canonical(doc)

func _initialize() -> void:
	run.call_deferred()

func start_trial(candidate: bool, manual: bool, reverse: bool) -> bool:
	var store := PlayableWorldSave.new()
	store.configure_world(slot, false, "p14_trial")
	var trial := TrialHost.new()
	trial.candidate = candidate
	trial.storage = store
	if not manual: trial.room_changed.connect(rebind)
	host = trial
	root.add_child(host)
	if host.active == null: return false
	var state := host.active.state
	var loadout := state.candidate()
	# Reproduce the P03 wall-climb excursion. No stats or cooldowns are altered.
	for flag: String in ["gun","W"]:
		if flag not in loadout.flags: loadout.flags.append(flag)
	if not state.commit(loadout, state.revision): return false
	trial.enter_room("G05" if reverse else ROOM, "d221" if reverse else EDGE)
	await ticks(45)
	var target := "G05" if reverse else ROOM
	return host.active.room.room_id == target and host.last_error.is_empty() and host.active.player.is_on_floor()

func verify(ok: bool, label: String) -> bool:
	checks += 1
	if not ok: failures += 1
	print("P14_TRIAL ",ok," ",label," at=",host.active.player.position if host.active else Vector2.INF)
	return ok

func same_low_bank() -> bool:
	return await walk(940) and await stand(633)

func step_up(x: float, y: float) -> bool:
	var start := Engine.get_physics_frames()
	touch.move(signf(x-host.active.player.position.x))
	touch.jump(true)
	var reached := await walk(x)
	await ticks(maxi(0,24-(Engine.get_physics_frames()-start)))
	touch.jump(false)
	return reached and await stand(y)

func east_route() -> bool:
	if not verify(await step_up(1055,572),"same middle landing"): return false
	return verify(await step_up(1190,500),"same upper landing")

func fire_at(enemy: EnemyActor) -> void:
	var aim := host.active.player.position.direction_to(enemy.motor.position)
	touch.fire(aim)
	await ticks(24)

func compare(candidate: bool) -> void:
	if not verify(await same_low_bank(),"low bank available after d018 entry"): return
	if not candidate:
		if not verify(host.active.room.enemies.is_empty(),"baseline low bank has no active encounter"): return
		if not await east_route(): return
		if not verify(await walk(1420) and await side("G05","d221",1),"baseline crosses W door"): return
		return
	var enemy: EnemyActor = host.active.room.enemies[SENTRY]
	var hp := enemy.health.current
	for x: float in [940.0, 978.0, 978.0]:
		if not verify(await walk(x) and await stand(633),"restore the same legal low firing bank"): return
		await fire_at(enemy)
	if not verify(enemy.health.current==hp and host.active.player.is_on_floor(),
		"low-bank direct fire does not clear the sentry"): return
	if not verify(await same_low_bank(),"return to the launch position after recoil"): return
	if not await east_route(): return
	var observed := enemy.attack_behavior.state
	print("P14_TRIAL_FRAME upper ",Engine.get_process_frames()," phase=",observed," hp=",host.active.controller.actor_resources.health.current)
	for tick: int in 55:
		if enemy.attack_behavior.state != &"idle":
			observed = enemy.attack_behavior.state
			break
		await physics_frame
	if not verify(observed != &"idle","sentry reacts after gaining a firing line"): return
	for burst: int in 5:
		if enemy.health.terminal: break
		await fire_at(enemy)
	if not verify(enemy.health.terminal,"same weapon from the high landing defeats real sentry"): return
	if host.active.player.position.y > 530.0:
		if not verify(await walk(1065) and await step_up(1190,500),
			"after recoil down to the middle step, regain the upper landing"): return
	if not verify(await walk(1420) and await side("G05","d221",1),"candidate preserves W door transition"): return

func bypass_route() -> void:
	if not verify(await same_low_bank(),"low bank available before trying the no-fire route"): return
	if not await east_route(): return
	var enemy: EnemyActor = host.active.room.enemies[SENTRY]
	if not verify(not enemy.health.terminal,"sentry remains live on the no-fire route"): return
	if not verify(await walk(1420) and await side("G05","d221",1),"physical door permits the no-fire route"):
		return
	print("P14_TRIAL no-fire HP=",host.active.controller.actor_resources.health.current)

func reverse_route() -> void:
	if not verify(await side(ROOM,"d221",-1) and await stand(500),"reverse crossing reaches P14 east landing"): return
	var enemy: EnemyActor = host.active.room.enemies[SENTRY]
	var expected_hp := host.active.controller.actor_resources.health.current
	var screen_position := root.canvas_transform * enemy.motor.position
	if not verify(root.get_visible_rect().has_point(screen_position) and not enemy.health.terminal,
		"reverse entry sees the living sentry under the normal camera"): return
	print("P14_TRIAL_FRAME reverse ",Engine.get_process_frames()," phase=",enemy.attack_behavior.state)
	if not verify(await side("G05","d221",1) and host.active.controller.actor_resources.health.current == expected_hp,
		"reverse visitor can turn back without taking damage"): return

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var candidate := "baseline" not in args
	var manual := "manual" in args
	var reverse := "reverse" in args
	if reverse and not candidate:
		printerr("Use reverse for the live-sentry return case, or use baseline for the unmodified crossing.")
		quit(2)
		return
	slot = "user://p14_trial_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	if verify(await start_trial(candidate, manual, reverse), "actual receiving bank and configured legal loadout"):
		print("P14_TRIAL_MODE ", "candidate" if candidate else "baseline")
		if manual: return
		if reverse:
			await reverse_route()
		elif "bypass" in args and candidate:
			await bypass_route()
		else:
			await compare(candidate)
	await stop_host()
	print("P14 SENTRY TRIAL failures=",failures," checks=",checks)
	quit(1 if failures else 0)
