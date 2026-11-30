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
	var doc := preload("system_room_fixture.gd").flat(room_id)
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

func run() -> void:
	check(catalog.load_locked().ok and catalog.load_bindings("res://config/imported_world/bindings.json").ok,"load locked catalog")
	var storage := Storage.new()
	var session := OrdinaryRoomSession.new()
	root.add_child(session)
	# Exercise the encounter on a private copy of the mapped P07 landing.
	var document := WorldRoomDocument.read(catalog.room_document("P07").path)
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
	await check_boss_purse("P21",45)
	await check_boss_purse("P22",0)
	print("WORLD ENCOUNTERS failures=",errors)
	quit(1 if errors else 0)
