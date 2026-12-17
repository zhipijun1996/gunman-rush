extends "res://tests/plains_p06.gd"
## P06 authoring, real touch traversal and v45 Continue at either end of d006.
const Revisions := preload("res://game/platform/persistence/world_room_save_revisions.gd")
const BEFORE := "cda0bd02e3de80299399cb0b0b06891eb23aa3d11326cb1b5c3aba2c0a3b8150"
var catalog := WorldContentCatalog.new()

class FailedStore extends WorldSaveService:
	var attempts := 0
	func commit(_payload: Dictionary, _revision: int) -> bool:
		attempts += 1
		return false

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL SHELL BEETLE ROOM ", label)
	return ok

func authoring() -> void:
	var made := WorldElementCatalog.instantiate_definition("enemy.shell_beetle","guest",Vector2(520,210))
	if not check(made.has("entities"), "placeable through the catalog"): return
	var doc := {"schema":3, "room_id":"independent", "root":{"definition_id":"room.standard",
		"definition_version":1,"properties":{"terrain_material":"windchime_plains"}}, "entities":made.entities}
	var props: Dictionary = doc.entities.guest.properties
	var path: Array = props.escape_path.duplicate(true)
	for node: Array in path: node[0] *= -1
	props.escape_path = path
	var model := WorldRoomDocument.instantiate(doc)
	if check(model.has("room"), "mirrored placement"):
		var packed := PackedScene.new()
		check(packed.pack(model.room) == OK, "pack independent room")
		model.room.free()
		var copy := WorldRoomDocument.extract(packed)
		var guest: Dictionary = copy.get("entities", {}).get("guest", {})
		check(guest.get("definition_id") == "enemy.shell_beetle" and FixedWorldProvider.point(guest.properties.point) == Vector2(520,210)
			and guest.properties.escape_path == path, "editor preserves the sole and relative path")
	for broken: Array in [[], [[1,0],[2,1],[3,1],[2,2]], [[1,1],[2,2],[3,2],[4,3]], [[1,0],[2,1],[3,1],[4,0]]]:
		props.escape_path = broken
		check(WorldRoomDocument.instantiate(doc).get("error") == "shell_beetle_path_invalid", "reject bad descent")
	props.escape_path = path
	props.max_health = 9
	check(WorldRoomDocument.instantiate(doc).get("error") == "noncombatant_health_override", "reject combat overrides")

func content(doc: Dictionary) -> void:
	var accepted := WorldContentRoomBridge.prepare(doc,catalog)
	if check(accepted.ok, "open P06 through the locked content channel"):
		var budget: Dictionary = accepted.room_context.enemy_budget_review
		check(accepted.enemy_gold.is_empty() and budget.authored_enemy_count == 0 and budget.authored_coin_total == 0,
			"wildlife adds no enemy or gold to the budget")
	var invalid := doc.duplicate(true)
	invalid.content_bindings = {"enemy_instances":{"beetle":{"species_id":"species.2411e8295a35","drop_profile_id":"drop.2411e8295a35.t0"}}}
	check(WorldContentRoomBridge.prepare(invalid,catalog).get("error") == "noncombatant_drop_not_allowed:beetle", "refuse ordinary drops")
	var arena := WorldRoomDocument.read(catalog.room_document("P07").path)
	arena.entities.beetle = doc.entities.beetle
	arena.sites.enc_P07.waves[0].append("beetle")
	check(WorldRoomEncounter.check_sites(arena,catalog) == "encounter_enemy_required:beetle", "refuse wave membership")

func retry_alarm(s: OrdinaryRoomSession, actor: EnemyActor) -> void:
	var actual := s.state.storage
	var failed := FailedStore.new()
	s.state.storage = failed
	s.player.reset_at(Vector2(2100,1318))
	await ticks(12)
	check(failed.attempts > 0 and actor.attack_behavior.state == &"watch" and not s.state.value.story_hosts.has("P06/beetle"),
		"failed write keeps the shell at its original perch")
	s.state.storage = actual
	await ticks(6)
	check(actor.attack_behavior.state == &"rear" and actual.load_profile().payload.story_hosts.get("P06/beetle") == "done",
		"alarm and memory begin together after retry")

# Inject the hit only. The room, actor, single HP owner and slot are live.
func fatal(actor: EnemyActor) -> bool:
	return actor.damageable.receive_damage({
		"event_id":"shell_finish", "amount":actor.health.current, "source_faction":&"player",
		"target_epoch":actor.damageable.damage_epoch, "target_actor_id":actor.motor.get_instance_id(),
		"hit_point":actor.motor.global_position + Vector2(-20,-10)
	})

func finish(s: OrdinaryRoomSession, actor: EnemyActor, phase: StringName) -> bool:
	if phase != &"watch":
		# Leave the back so both leaps remain unpinned.
		s.player.reset_at(Vector2(1670,1502))
		for i in 150:
			if actor.attack_behavior.state == phase: break
			await physics_frame
		await ticks(7)
	if not check(actor.attack_behavior.state == phase, "finish during "+str(phase)): return false
	var revision := s.state.revision
	var before := s.state.value.duplicate(true)
	# Old chest drops may have settled since Continue. Compare against
	# the exact live positions and velocities the commit must capture.
	var loose: Dictionary = s.state.candidate().services.drops
	var disk := FileAccess.get_file_as_bytes(slot)
	var hp := actor.health.current
	var energy := s.controller.combat_energy.current
	s.state.storage.blocked = true
	check(not fatal(actor) and s.state.error == "write_blocked" and actor.health.current == hp
		and s.state.value == before and s.state.revision == revision and FileAccess.get_file_as_bytes(slot) == disk,
		"blocked lethal hit leaves a living, retryable creature")
	s.state.storage.blocked = false
	if not check(fatal(actor) and actor.health.terminal and not fatal(actor), "accept lethal retry exactly once"): return false
	var expected: Dictionary = before.story_hosts.duplicate()
	expected["shell:P06/beetle"] = "done"
	check(s.state.revision == revision+1 and s.state.storage.load_profile().payload.story_hosts == expected,
		"save only the shell, never invent an alarm")
	check(s.state.value.receipts == before.receipts and s.state.value.services.gold == before.services.gold
		and s.state.value.services.drops == loose and s.controller.combat_energy.current == energy
		and s.enemy_snapshot().is_empty() and s.pending_defeats.is_empty(), "no kill reward or wave snapshot")
	await ticks(110)
	return check(actor.motor.position == Vector2(1818,1680) and actor.attack_behavior.state == &"empty",
		"spent shell reaches the pit from "+str(phase))

func pit(dead: bool) -> bool:
	var s := host.active
	var actor: EnemyActor = s.room.creatures.beetle
	var hp := s.controller.actor_resources.health.current
	if not check(actor.health.terminal == dead and actor.motor.position == Vector2(1818,1680), "restore the pit foothold"): return false
	if not check(await play([["walk",1470],["jump",1,20],["land",1],["walk",1750],["land",0]])
			and await stand(1662), "reach the pit by touch"): return false
	if not check(await play([["jump",1,15],["land",0]]) and await stand(1620), "jump onto the back"): return false
	return check(await play([["jump",-1,25],["land",-1]]) and await stand(1502)
		and s.controller.actor_resources.health.current == hp, "jump to the west bank without damage or shots")

func return_from_arena(phase: StringName) -> void:
	host.enter_room("P07","d006")
	await ticks(12)
	if not check(await side("P06","d006",-1),"return through d006 after "+str(phase)): return
	var shell: EnemyActor = host.active.room.creatures.beetle
	check(shell.health.terminal and shell.motor.position == Vector2(1818,1680),
		"restore a shell even when killed before the alarm")

func return_trip() -> void:
	if not check(await enter_from_south() and await pit(true),"spent shell after crossing"): return
	var disk := FileAccess.get_file_as_bytes(slot)
	await stop_host()
	await start_host()
	if not check(FileAccess.get_file_as_bytes(slot) == disk and await pit(true), "Continue on the same shell"): return
	if not await die(): return
	check(await enter_from_south() and await pit(true),"spent shell survives player death")

func high_road() -> void:
	if not check(await preload("res://tests/plains_start_input.gd").take_ground_gun(host) and await enter_from_south(),
		"arrive with the initial gun"): return
	var s := host.active
	var hp := s.controller.actor_resources.health.current
	var actor: EnemyActor = s.room.creatures.beetle
	if check(await play([["walk",1470],["jump",1,20],["land",1],["walk",1660],["jump",1,20],["land",1],
			["jump",1,20],["land",1],["walk",1920],["jump",1,20],["walk",2120],["land",0]])
			and await stand(1320), "reach the beetle from the upper steps"):
		await ticks(60)
		check(actor.attack_behavior.pinned and await play([["jump",1,20],["land",1]]) and await stand(1232)
			and s.controller.actor_resources.health.current == hp and not actor.health.terminal,
			"no shots or damage, even after pausing on the back")

func resume(id: String, phase: StringName) -> void:
	var settled := phase == &"rest"
	var fixture := WorldRoomDocument.read("res://tests/fixtures/v41_mill_"+id.to_lower()+".json")
	var old: Dictionary = Revisions.migrate({"payload":fixture.payload,"revision":fixture.profile_revision},41,catalog).payload
	if id == "P06": old.content_version = BEFORE
	old.visited_states.P06.content_version = BEFORE
	if settled: old.story_hosts["P06/beetle"] = "done"
	for coin: Dictionary in old.services.drops.values():
		if coin.room == "P06": coin.position[0] += 3
	var store := PlayableWorldSave.new()
	store.configure_world(slot,false)
	store.content_version = old.content_version
	if not check(store.commit(old,1), "isolated old slot"): return
	var original := FileAccess.get_file_as_bytes(slot)
	await start_host()
	if check(host.active != null, "Continue "+id+" "+host.last_error):
		var value := host.active.state.value
		check(FileAccess.get_file_as_bytes(slot) == original, "no writes on Continue")
		check(value.visited_states.P06.content_version == Revisions.issued().v45_room_revisions.P06.current,
			"authenticate cached room even from its neighbor")
		check(value.story_hosts == old.story_hosts and value.receipts == old.receipts and value.services.gold == old.services.gold,
			"keep beetle memory and wallet")
		for coin: Dictionary in old.services.drops.values():
			if coin.room == "P06":
				check(value.services.drops[coin.id].position == coin.position, "preserve loose coin position")
				break
		if id == "P07": host.enter_room("P06","d006")
		await ticks(8)
		var s := host.active
		if check(s.room.room_id == "P06" and s.room.creatures.has("beetle"), "load the actual placed animal"):
			var actor: EnemyActor = s.room.creatures.beetle
			check(actor.motor.position == (Vector2(1818,1680) if settled else Vector2(2100,1380)),
				"restore the correct foothold")
			check(s.room.enemies.is_empty() and s.enemy_snapshot().is_empty() and s.content_enemy_gold.is_empty(),
				"no combat target, enemy save or purse")
			check(not actor.health.terminal, "the issued alarm never means dead")
			if settled:
				check(await enter_from_south() and await pit(false), "legacy live foothold")
				s = host.active
			else:
				if phase != &"watch": await retry_alarm(s,actor)
				if await finish(s,actor,phase):
					if phase == &"drop": await return_trip()
					else: await return_from_arena(phase)
					s = host.active
			check(s.checkpoint() and store.load_profile().payload.content_version == s.state.value.content_version,
				"commit only the new authenticated signature")
	await cleanup()

func cleanup() -> void:
	await stop_host()
	for suffix in ["", ".backup", ".tmp", ".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(slot + suffix))

func run() -> void:
	if check(catalog.load_locked().ok and catalog.load_bindings("res://config/imported_world/bindings.json").ok, "locked catalog"):
		authoring()
		content(WorldRoomDocument.read(catalog.room_document("P06").path))
		await resume("P07",&"rest")
		for phase: StringName in [&"watch",&"hop",&"drop"]:
			await resume("P06",phase)
		await start_host()
		await high_road()
		await cleanup()
	print("SHELL BEETLE ROOM failures=",failures," checks=",checks)
	quit(int(failures > 0))
