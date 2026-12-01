extends RefCounted
## Historical JSON-spelled enemy entitlement with one settled coin and two pending.
const WATCH := "enemy:P05/orchard_watchman:cycle:"
const DITCH := "enemy:P05/ditch_patrol:cycle:"
const OLD := WATCH+"1.0"

static func seed(test) -> void:
	if not await test.open_host(): return
	test.host.enter_room("P05","d004")
	var room: OrdinaryRoomSession=test.host.active
	var from: Vector2=room.room.enemies.orchard_watchman.motor.position
	var next:=room.state.candidate()
	var units:=WorldCoinDrops.create_units(OLD,3,from,room.player.position,"P05")
	next=room.services.drop_candidate(next,OLD,units)
	next=room.services.collect_coin_candidate(next,units[0].id)
	# A refreshed enemy and an existing entitlement reproduce the duplicate-award case.
	test.check(room.state.commit(next,room.state.revision),"write a historical partially collected decimal-cycle reward")
	await test.close_host()

static func defeat(room: OrdinaryRoomSession, id: String) -> void:
	var actor: EnemyActor=room.room.enemies[id]
	var target:=actor.damageable
	target.receive_damage({"event_id":"test_cycle_%s_%d"%[id,int(room.state.value.cycle)],"amount":actor.health.current,"source_faction":&"player",
		"target_actor_id":target.actor_id,"target_epoch":target.damage_epoch})

static func resume(test) -> void:
	var decoded: Dictionary=test.slot.load_profile()
	test.check(decoded.accepted and decoded.payload.cycle is float and decoded.payload.cycle==1,"native JSON roundtrip yields the float representation of the cycle")
	if not await test.open_host(): return
	var room: OrdinaryRoomSession=test.host.active
	var receipts: Dictionary=room.state.value.receipts
	var old_receipt: Dictionary=receipts["income:"+OLD].duplicate()
	var old_keys: Array=room.services.ledger().drops.keys()
	old_keys.sort()
	defeat(room,"orchard_watchman")
	await test.ticks(3)
	var keys: Array=room.services.ledger().drops.keys()
	keys.sort()
	test.check(room.room.enemies.orchard_watchman.health.terminal and keys==old_keys and keys.size()==2 and room.services.ledger().gold==1,"repeat defeat leaves the old two loose coins and one paid coin intact")
	test.check(room.state.value.receipts["income:"+OLD]==old_receipt and not room.state.value.receipts.has("income:"+WATCH+"1"),"the historical issue receipt keeps its identity and cannot issue a second fan")
	defeat(room,"ditch_patrol")
	await test.ticks(3)
	test.check(room.state.value.receipts.has("income:"+DITCH+"1") and not room.state.value.receipts.has("income:"+DITCH+"1.0"),"first defeat after native reload uses only the integer source")
	for frame in 180:
		var pending:=false
		for unit: Dictionary in room.room.loot.pickups:
			if unit.source==OLD and not unit.claimed:
				room.player.reset_at(unit.position)
				pending=true
				break
		if not pending: break
		await test.physics_frame
	for id: String in old_keys:
		test.check(not room.services.ledger().drops.has(id) and room.state.value.receipts.has("income:pickup:"+id),"collect historic coin with its original pickup identity")
	test.check(room.services.ledger().gold==3,"three units comprise the complete historical reward")
	test.host.enter_room("P02","d001")
	var field: OrdinaryRoomSession=test.host.active
	field.player.reset_at(FixedWorldProvider.point(test.host.active_doc.exits.d001.spawn))
	await test.ticks(6)
	test.check(field.equipment_transaction("rest","",field.state.revision) and field.state.value.cycle==2,"a real rest begins the next cycle")
	test.host.enter_room("P05","d004")
	room=test.host.active
	test.check(not room.room.enemies.orchard_watchman.health.terminal,"the station refreshes the watchman")
	defeat(room,"orchard_watchman")
	await test.ticks(3)
	test.check(room.state.value.receipts.has("income:"+WATCH+"2") and room.state.value.receipts.has("income:"+OLD) and room.services.ledger().gold==3,"new cycle issues its own integer-source coins and retains the old settled reward")
	await test.close_host()
