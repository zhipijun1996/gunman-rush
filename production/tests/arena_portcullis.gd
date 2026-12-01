extends "res://tests/world_encounters.gd"
## Sweep the actual moving leaf, with the normal motor in front of it and on
## the way out. No boss combat or persistence is faked by the gate itself.
const Touch = preload("res://tests/plains_touch_driver.gd")
var finger := Touch.new()

func at_height(gate: WorldElementGate, y: float) -> Node:
	var at := gate.to_global(Vector2(gate.bounds.get_center().x,y))
	var ray:=PhysicsRayQueryParameters2D.create(at-Vector2(40,0),at+Vector2(40,0),1)
	ray.exclude=[gate.controller.motor.get_rid()]
	return gate.get_world_2d().direct_space_state.intersect_ray(ray).get("collider")

func exercise(store:Storage,doc:Dictionary, revisit:bool) -> void:
	var session:=OrdinaryRoomSession.new()
	root.add_child(session)
	var error:=session.open(doc,store,null,catalog)
	check(error.is_empty(),"portcullis room mounts: "+error)
	if not error.is_empty(): session.free();return
	var fight:WorldRoomEncounter=session.encounters.front()
	var west:=fight.arena.entry_gate
	var east:=fight.arena.exit_gate
	finger.attach(session)
	await frames(8)
	check(west.active and east.active and at_height(west,285)==null and at_height(east,285)==null,"both ground paths remain open on approach/revisit")
	check(at_height(west,60)==null and at_height(west,89)!=null,"upper cable retracts into its solid timber head")
	if revisit:
		session.player.reset_at(Vector2(335,287))
		await frames(100)
		check(fight.arena.cleared and not fight.arena.started and session.room.enemies.is_empty(),"victory on disk prevents another seal and spawn")
	else:
		# Walk in from quite close, turn around immediately and escape the first warning.
		session.player.reset_at(Vector2(235,287))
		await frames(4)
		finger.move(1)
		for frame in 100:
			if fight.arena.started: break
			await physics_frame
		check(fight.arena.started and west.active and east.active,"bell precedes either leaf moving")
		finger.move(-1)
		await frames(45)
		finger.move(0)
		check(not fight.arena.started and session.room.enemies.is_empty() and west.active and east.active,"an actual retreat cancels the drop before either door can trap the player")
		session.player.reset_at(Vector2(330,287))
		await frames(8)
		check(fight.arena.started and west.portcullis.travel==0.0,"grounded re-entry arms a new audible warning")
		for frame in 90:
			await physics_frame
			if west.portcullis.travel>.14:break
		var edge:=west.portcullis.leaf_rect().end.y
		check(west.portcullis.travel<.9 and at_height(west,edge-4)==west.body and at_height(west,edge+8)==null,"partial descent blocks exactly the visible top segment")
		check(session.room.enemies.is_empty() and not fight.arena.sealed,"no opponent has spawned during the drop")
		await frames(60)
		check(west.portcullis.seated() and east.portcullis.seated() and fight.arena.sealed,"both weighted leaves land")
		check(at_height(west,285)==west.body and at_height(east,285)==east.body and at_height(west,60)==west.portcullis.cable,"both sills and the actual sky tether prevent lateral escape")
		check(session.room.enemies.has("defender"),"encounter starts after seating")
		finger.move(-1)
		await frames(60)
		finger.move(0)
		check(session.player.position.x>=203 and session.player.position.x<209,"actual walking motor stops at the inner edge")
		await hit(session,"defender")
		await frames(58)
		check(west.active and east.active and at_height(west,285)==null and at_height(west,60)==null,"verified defeat hoists both leaves and retracts the cable")
		session.player.reset_at(fight.position)
		await frames(4)
		check(fight.confirm(),"only the encounter confirms victory")
	await session.audio_service.shutdown()
	session.free()
	await frames(3)

func failure_releases(doc:Dictionary) -> void:
	var session:=OrdinaryRoomSession.new()
	root.add_child(session)
	var error:=session.open(doc,Storage.new(),null,catalog)
	check(error.is_empty(),"start failure case")
	if not error.is_empty(): session.free();return
	var fight:WorldRoomEncounter=session.encounters.front()
	await frames(8)
	session.player.reset_at(Vector2(335,287))
	await frames(95)
	check(fight.arena.sealed,"the lethal check starts in a physically sealed fight")
	var health:=session.controller.actor_resources.health
	var lethal:=DamageRequest.new()
	lethal.target_id=&"player"
	lethal.source_id=&"defender"
	lethal.event_id=&"fatal"
	lethal.actor_epoch=session.lifetime.actor_epoch
	lethal.token=session.lifetime.token()
	lethal.health_epoch=health.epoch
	lethal.amount=health.capacity
	check(session.policy.submit(lethal),"combat policy accepts lethal damage")
	await frames(65)
	check(fight.arena.failed and not fight.arena.cleared and not session.state.has(fight.encounter.completion_flag),"failed attempt does not grant victory")
	check(at_height(fight.arena.entry_gate,285)==null and at_height(fight.arena.exit_gate,285)==null,"lethal interruption hoists both leaves")
	await session.audio_service.shutdown()
	session.free()
	await frames(3)

func run() -> void:
	check(catalog.load_locked().ok and catalog.load_bindings("res://config/imported_world/bindings.json").ok,"load locked catalog")
	var doc:=approach_chamber()
	var fixture:=preload("service_chamber.gd")
	for row:Array in [["west",160],["east",900]]:
		doc.entities[row[0]]=fixture.entity(row[0],"gate.masonry",{"bounds":[row[1],75,32,230],"gate_mode":"portcullis","state_scope":"attempt","tether_reach":75})
	doc.entities.defender=fixture.entity("defender","enemy.patrol",{"point":[820,287]})
	doc.sites.enc_P07={"at":[330,287],"waves":[["defender"]],"victory_only":["defender"],"arena":{"trigger":[218,220,570,90],"entry_gate":"west","exit_gate":"east","warning_seconds":.2}}
	var store:=Storage.new()
	await exercise(store,doc,false)
	await exercise(store,doc,true)
	await failure_releases(doc)
	print("ARENA PORTCULLIS failures=",errors)
	quit(0 if errors==0 else 1)
