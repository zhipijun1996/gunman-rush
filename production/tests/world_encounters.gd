extends SceneTree
var errors := 0
var catalog := WorldContentCatalog.new()

class Storage extends WorldSaveService:
	var writable := true
	var data := {}
	var sequence := 0
	func commit(next: Dictionary, revision: int) -> bool:
		if not writable: return false
		data = next.duplicate(true)
		sequence = revision
		return true
	func load_profile() -> Dictionary: return {"accepted":true,"revision":sequence,"payload":data.duplicate(true)}

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, detail: String) -> void:
	if not ok:
		printerr("FAIL encounter ",detail)
		errors += 1

func frames(count: int) -> void:
	for i in count: await physics_frame

func hit(session: OrdinaryRoomSession, member: String) -> void:
	var actor: EnemyActor = session.room.enemies[member]
	var request := DamageRequest.new()
	request.token = session.lifetime.token()
	request.source_id = &"test_impact"
	request.event_id = StringName(member)
	request.target_id = StringName(member)
	request.health_epoch = actor.health.epoch
	request.actor_epoch = session.lifetime.actor_epoch
	request.amount = actor.health.current
	check(session.policy.submit(request),"combat authority accepted the hit on "+member)
	await frames(6)

## These are economy fixtures for planned rooms. A test opponent exercises the
## world purse and separate relic; it does not stand in for the authored bosses.
func check_boss_purse(room_id: String, expected: int) -> void:
	var encounter_id := "enc_"+room_id
	var member := "purse_fixture"
	# The flat test floor borrows the catalog envelope and its doors. The
	# formal boss room is an inset chamber with a different local origin.
	var doc := surveyed_chamber(room_id,603)
	var site := {"at":[160,585],"waves":[[member]]}
	doc.sites[encounter_id]=site
	doc.entities[member]=preload("service_chamber.gd").entity(member,"enemy.patrol",{"point":[800,585]})
	var loot_id := "wr20_equipment_B28"
	if room_id=="P22": doc.sites[loot_id]={"at":[160,585]}
	var invalid := doc.duplicate(true)
	invalid.content_bindings={"enemy_instances":{member:{"species_id":"species.2411e8295a35","drop_profile_id":"drop.2411e8295a35.t0"}}}
	var refused := WorldContentRoomBridge.prepare(invalid,catalog)
	check(not refused.ok and refused.error=="encounter_purse_member_invalid:"+member,"the locked boss payout excludes an ordinary death purse")
	var store := Storage.new()
	var room := OrdinaryRoomSession.new()
	root.add_child(room)
	var opened:=room.open(doc,store,null,catalog)
	check(opened.is_empty(),"open isolated "+room_id+" purse: "+opened)
	if not opened.is_empty(): room.free(); return
	var fight: WorldRoomEncounter=room.encounters.front()
	var baseline: int=room.services.ledger().gold
	await frames(6)
	if room_id=="P22":
		check(not fight.confirm() and not room.content_sites.claim(loot_id,room.state.revision),"H gates the optional challenge; B28 cannot be claimed on entry")
	var prior:=room.state.candidate()
	for flag: String in fight.eligibility.requires: prior.flags.append(flag)
	check(room.state.commit(prior,room.state.revision),"prepare the encounter's prior rights")
	if fight.awaiting_challenge: check(fight.confirm(),"accept optional encounter")
	await frames(5)
	check(room.room.enemies.has(member) and int(room.content_enemy_gold[member])==0,"only the world victory can mint these coins")
	await hit(room,member)
	check(room.services.ledger().drops.is_empty() and not room.state.has(fight.encounter.completion_flag),"defeat produces no ordinary or legacy cash")
	store.writable=false
	fight.confirm()
	check(room.services.ledger().gold==baseline and not room.state.has(fight.encounter.completion_flag),"rejected settlement preserves both wallet and challenge")
	store.writable=true
	check(fight.confirm() and room.state.has(fight.encounter.completion_flag) and not fight.confirm(),"one committed victory in "+room_id)
	check(room.services.ledger().gold==baseline+expected and room.state.value.receipts.has("income:"+encounter_id)==(expected>0),"locked payout is %d, with no zero-value currency receipt" % expected)
	if room_id=="P22":
		check(not room.services.ledger().owned.has("B28") and room.content_sites.claim(loot_id,room.state.revision) and not room.content_sites.claim(loot_id,room.state.revision),"winning leaves B28 for one separate claim")
		check(room.services.ledger().owned.has("B28") and not room.services.active("B28"),"the relic stays unequipped")
		if room.acquisition.active: await room.acquisition.finished
	await room.audio_service.shutdown()
	room.free()
	await frames(3)

## Build an isolated subsystem floor within the current lock's construction
## envelope, retaining its physical door IDs, directions, planes and widths.
func surveyed_chamber(room_id: String, ground_y: int) -> Dictionary:
	var construction: Dictionary = catalog.lookup("rooms",room_id).row.authoring.construction
	var bounds := FixedWorldProvider.rect(construction.bounds_world)
	var doc := preload("system_room_fixture.gd").flat(room_id,Vector2i(bounds.size),ground_y)
	for door: Dictionary in construction.doors:
		if door.kind != "physical": continue
		var first := FixedWorldProvider.point(door.opening_world[0])
		var last := FixedWorldProvider.point(door.opening_world[1])
		var normal: Vector2 = catalog.physical_passage(room_id,door.id).direction
		var along := 1 if normal.x else 0
		var point := (first+last)*.5
		if normal.x: point.y = clampf(ground_y-18,first.y,last.y)
		var spawn := Vector2(point.x-normal.x*74,ground_y-18)
		doc.exits[door.id] = {"direction":[normal.x,normal.y],"point":[point.x,point.y],
			"spawn":[spawn.x,spawn.y],"span":[first[along],last[along]]}
	return doc

func approach_chamber() -> Dictionary:
	return surveyed_chamber("P07",305)

## Sealed waves use a private chamber attached to P07's actual catalog record.
func check_sealed_waves() -> void:
	var source := preload("service_chamber.gd")
	var doc := approach_chamber()
	doc.entities = {
		"floor":doc.entities.floor,
		"west":source.entity("west","gate.masonry",{"bounds":[160,100,32,205],"state_scope":"attempt"}),
		"east":source.entity("east","gate.masonry",{"bounds":[900,100,32,205],"state_scope":"attempt"}),
		"first":source.entity("first","enemy.patrol",{"point":[660,287]}),
		"second":source.entity("second","enemy.patrol",{"point":[820,287]})
	}
	var arena := {"trigger":[260,220,570,90],"entry_gate":"west","exit_gate":"east","warning_seconds":0.3}
	doc.sites.enc_P07 = {"at":[1040,287],"waves":[["first"],["second"]],"victory_only":["first","second"],"arena":arena}
	for change: Dictionary in [{"trigger":[0,0,0,1]},{"entry_gate":"first"},{"entry_gate":"east"},{"warning_seconds":0}]:
		var invalid := doc.duplicate(true)
		invalid.sites.enc_P07.arena.merge(change,true)
		check(not WorldContentRoomBridge.prepare(invalid,catalog).ok,"reject malformed seal "+str(change))

	var conflict := doc.duplicate(true)
	conflict.entities.driver = source.entity("driver","switch.shot",{"links":[{"target":"west","input":"set_active","output":"active"}]})
	check(WorldRoomEncounter.check_sites(conflict,catalog)=="encounter_arena_gate_has_driver:west","the arena gates have one control owner")

	var store := Storage.new()
	var session := OrdinaryRoomSession.new()
	root.add_child(session)
	var error := session.open(doc,store,null,catalog)
	check(error.is_empty(),"open sealed encounter: "+error)
	if not error.is_empty(): session.free(); return
	var fight: WorldRoomEncounter = session.encounters.front()
	await frames(24)
	check(session.room.enemies.is_empty() and not fight.battle_active() and fight.arena.entry_gate.active and not fight.arena.exit_gate.active,"arrival and retreat before the trigger keep combat dormant")
	session.player.reset_at(Vector2(259,287))
	await frames(6)
	check(not fight.battle_active(),"partial-body entry cannot drop the seal")
	session.player.reset_at(Vector2(360,235))
	await frames(2)
	check(not fight.battle_active(),"crossing the trigger in the air cannot drop the seal")
	session.player.reset_at(Vector2(360,287))
	await frames(5)
	check(fight.battle_active() and session.room.enemies.is_empty() and fight.arena.warning_points.size()==1,"first warning precedes the real actor")
	check(fight.arena.entry_gate.body.collision_layer==1 and fight.arena.exit_gate.body.collision_layer==1,"ordinary terrain collision seals both apertures")
	for gate: WorldElementGate in [fight.arena.entry_gate,fight.arena.exit_gate]:
		var middle := gate.to_global(gate.bounds.get_center())
		var ray := PhysicsRayQueryParameters2D.create(middle-Vector2(45,0),middle+Vector2(45,0),1)
		check(session.player.get_world_2d().direct_space_state.intersect_ray(ray).get("collider")==gate.body,"the real shutter intercepts lateral passage")
	await frames(20)
	check(session.room.enemies.has("first") and not session.room.enemies.has("second"),"only the marked first wave is deployed")
	session.player.reset_at(Vector2(550,287))
	await frames(3)
	check(session.recovery.relocate(session) and session.player.position.distance_to(fight.arena.landing)<2,"environment recovery lands inside the still-sealed arena")
	await hit(session,"first")
	check(fight.battle_active() and not session.room.enemies.has("second") and not fight.arena.entry_gate.active,"inter-wave warning remains sealed")
	# Reload during an unfinished fight. Persisted dead enemies do not grant a
	# free first wave; the run must re-enter and defeat both formations.
	await session.audio_service.shutdown()
	session.free()
	await frames(3)
	session=OrdinaryRoomSession.new()
	root.add_child(session)
	error=session.open(doc,store,null,catalog)
	check(error.is_empty(),"reload interrupted arena: "+error)
	if not error.is_empty(): session.free(); return
	fight=session.encounters.front()
	await frames(4)
	check(not fight.battle_active() and session.room.enemies.is_empty() and fight.arena.entry_gate.active,"unfinished attempt rearms at the entrance")
	session.player.reset_at(Vector2(360,287))
	await frames(26)
	check(session.room.enemies.has("first") and not session.room.enemies.first.health.terminal,"the interrupted first wave resumes at full strength")
	await hit(session,"first")
	await frames(24)
	check(session.room.enemies.has("second") and not fight.arena.exit_gate.active,"second formation keeps the east gate locked")
	var gold: int = session.services.ledger().gold
	store.writable=false
	await hit(session,"second")
	check(not fight.arena.exit_gate.active and not session.pending_defeats.is_empty(),"an unsettled last defeat keeps both gates closed")
	store.writable=true
	await frames(72)
	check(fight.arena.entry_gate.active and fight.arena.exit_gate.active and not fight.battle_active(),"both passages physically open after the last committed defeat")
	check(not session.state.has("encounter_P07_clear") and session.services.ledger().gold==gold,"shutter release cannot grant victory or the purse")
	session.player.reset_at(fight.position)
	await frames(5)
	store.writable=false
	session.controller.router.request_action(&"interact")
	await frames(3)
	check(not session.state.has("encounter_P07_clear") and fight.arena.exit_gate.active,"failed confirmation remains available past the raised gate")
	store.writable=true
	session.controller.router.request_action(&"interact")
	await frames(4)
	check(session.state.has("encounter_P07_clear") and session.services.ledger().gold==gold+35 and not fight.confirm(),"confirmed victory settles exactly once")
	await session.audio_service.shutdown()
	session.free()
	await frames(3)
	session=OrdinaryRoomSession.new()
	root.add_child(session)
	error=session.open(doc,store,null,catalog)
	check(error.is_empty(),"reload cleared arena: "+error)
	if error.is_empty():
		fight=session.encounters.front()
		session.room.element_runtime.reset_section("main")
		await frames(30)
		check(fight.arena.entry_gate.active and fight.arena.exit_gate.active and session.room.enemies.is_empty(),"confirmed return and section reset keep both passages clear")
		await session.audio_service.shutdown()
	session.free()
	await frames(3)

func run() -> void:
	check(catalog.load_locked().ok and catalog.load_bindings("res://config/imported_world/bindings.json").ok,"load locked catalog")
	var storage := Storage.new()
	var session := OrdinaryRoomSession.new()
	root.add_child(session)
	# Exercise the unsealed wave protocol in its own chamber.
	var document := approach_chamber()
	var entry := FixedWorldProvider.point(document.exits.d006.spawn)
	document.sites.enc_P07 = {"at":[entry.x+250,entry.y],"waves":[["runner"],["lookout","guard"]],"victory_only":["runner","lookout","guard"]}
	for member: String in ["runner","lookout","guard"]:
		document.entities[member] = preload("service_chamber.gd").entity(member,"enemy.ground_fan_sentry",{"point":[entry.x+170,entry.y]})
	var error := session.open(document,storage,null,catalog)
	check(error.is_empty(),error)
	if errors:
		session.free()
		quit(1)
		return
	await frames(6)
	var fight := session.encounters.front() as WorldRoomEncounter
	var gates_before := catalog.passage_access("P07","d007",session.state.value.flags)
	check(not gates_before.matches and not fight.confirm(),"entering cannot clear the fight")
	var first: String = fight.waves[0][0]
	var second: Array = fight.waves[1]
	check(session.room.enemies.has(first) and not session.room.enemies.has(second[0]),"only first wave deployed")
	await hit(session,first)
	for id: String in second:
		check(session.room.enemies.has(id),"second wave deployed after the first defeat")
		await hit(session,id)
	check(not fight.confirm(),"combat alone cannot confirm victory at a distance")
	session.player.reset_at(fight.position)
	await frames(6)
	var before: int = session.services.ledger().gold
	storage.writable = false
	session.controller.router.request_action(&"interact")
	await frames(3)
	check(not session.state.has("encounter_P07_clear") and session.services.ledger().gold == before,"failed write keeps gate and wallet unchanged")
	storage.writable = true
	session.controller.router.request_action(&"interact")
	await frames(3)
	check(catalog.passage_access("P07","d007",session.state.value.flags).matches and session.services.ledger().gold == before + int(fight.encounter.coin_reward),"one real interaction opens the mapped road and awards the locked victory purse")
	await session.audio_service.shutdown()
	session.free()
	await frames(3)
	session = OrdinaryRoomSession.new()
	root.add_child(session)
	check(session.open(document,storage,null,catalog).is_empty(),"reload won encounter")
	await frames(6)
	check(session.room.enemies.is_empty() and session.state.has("encounter_P07_clear"),"completed formation stays defeated on return")
	var gold: int = session.services.ledger().gold
	session.controller.router.request_action(&"interact")
	await frames(3)
	check(session.services.ledger().gold == gold,"return does not reissue the victory purse")
	await session.audio_service.shutdown()
	session.free()
	await frames(3)
	await check_sealed_waves()
	await check_boss_purse("P21",45)
	await check_boss_purse("P22",0)
	print("WORLD ENCOUNTERS failures=",errors)
	quit(1 if errors else 0)
