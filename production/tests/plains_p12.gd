extends "res://tests/plains_p12_route.gd"

func _initialize() -> void:
	run.call_deferred()

func route() -> void:
	if not await prepare("P12","d016"): return
	record("terrace")
	if not proof(await p12_south_to_shore(), "stand on the wide lookout and recoil to the west shore"): return
	if not proof(await p12_shore_to_bridge(), "cross A and ring the upper B bridge from the island"): return
	if not await spike_recovery(): return
	if not proof(await p12_bridge_to_door(), "recoil over the terrain spikes to the continuous forecourt"): return
	record("door")
	if not proof(await walk(2025) and await stand(1722) and host.active.room.room_id == "P12", "walking past the door without using it keeps the player outside"): return
	if not proof(await walk(1908) and await p12_enter_tower(), "the front door lands inside the separate tower hall"): return
	if not proof(await p12_leave_tower() and await p12_door_to_shore(), "return through the front door and cross the bridge group westbound"): return
	record("west")
	if not proof(await walk(561) and await stand(1872), "approach the west lift on the fixed lower landing"): return
	await use_chest()
	await ticks(108)
	if not proof(await walk(474) and await stand(1872), "recall the west lift and board it on foot"): return
	await use_chest()
	await ticks(108)
	if not proof(await stand(1550) and await walk(380), "ride back to the P11 gate grade"): return
	if not proof(await side("P11","d013",-1) and await side("P12","d013",1), "cross the wind road seam and return from P11"): return
	if not proof(await walk(392) and await jump(587,1872), "drop from the P11 ledge to the lower shore"): return
	record("")
	if not proof(await walk(790) and await jump(938,1812) and await jump(1015,1826) and await jump(1082,1722), "reach the tower wall approach"): return
	var player:=host.active.player
	if not proof(await jump(1084,1588,Vector2.DOWN,16),"use the wall footing without an upgrade"): return
	touch.move(1)
	touch.jump(true)
	await ticks(8)
	touch.move(0)
	await ticks(8)
	touch.fire(Vector2.DOWN)
	await ticks(94)
	touch.jump(false)
	touch.move(0)
	if not proof(player.position.y > 1150 and not host.active.controller.traversal.wall_enabled,"the initial gun cannot crest the tower wall"): return
	if not proof(gain("W"),"restore earned wall ability"):return
	# Use the proven footing for the same starting position after the failed climb.
	player.reset_at(Vector2(1082,1588))
	await ticks(14)
	touch.move(1)
	touch.jump(true)
	var kicks:=0
	for i in 900:
		await physics_frame
		if player.is_on_floor() and player.position.y<830:break
		var t:=host.active.controller.traversal
		if t.state==&"wall_attach" and t.wall_ready:
			touch.jump(true)
			kicks+=1
	touch.jump(false)
	touch.move(0)
	print("P12 wall kicks=",kicks," position=",player.position," floor=",player.is_on_floor())
	if not proof(kicks>0 and await stand(806),"climb the tower with real wall kicks"):return

	var takeoff:=Vector2(1117,806)
	var crown:=Vector2(752,522)
	for aim in [Vector2(0.6,1),Vector2(0.2,1),Vector2(0,1)]:
		if not proof(not await span(takeoff,crown,false,aim),"wall ability and one recoil miss the free-hanging sill"):return
	if not proof(gain("D"),"restore the independently earned second jump"):return
	if not proof(await span(takeoff,crown,true,Vector2(.56,1)),"double jump and recoil carry the entire body onto the far sill"):return
	if not proof(await walk(752) and await stand(522),"walk up to the item on level boards"):return
	await use_chest()
	if host.active.acquisition.active: await host.active.acquisition.finished
	proof(host.active.state.value.receipts.has("wr_P12_revisit_D"),"the locked equipment is granted at the far end")
	record("")

func spike_recovery() -> bool:
	var health := host.active.controller.actor_resources.health
	var before := health.current
	touch.move(1)
	touch.jump(true)
	for i in 68:
		await physics_frame
		if health.current < before: break
	touch.move(0)
	touch.jump(false)
	var actor := host.active.player
	for frame in 100:
		if actor.is_on_floor() and actor.position.x > 1050 and actor.position.x < 1117 and absf(actor.position.y-1722)<5 and health.current < before and not host.crossing: break
		await physics_frame
	print("P12 spike recovery player=",actor.position," health=",health.current," from=",before," crossing=",host.crossing," anchor=",host.active.recovery.selected.get("id",""))
	if not proof(health.current == before-1 and actor.is_on_floor() and actor.position.x > 1050 and actor.position.x < 1117 and absf(actor.position.y-1722)<5, "an early jump touches TileSet spikes and recovers on the island"): return false
	if not await walk(1016) or not await stand(1826) or not await p12_ring_bridge(1) or not await walk(1016) or not await jump(1082,1722):
		proof(false,"regain upper island footing after the spike hit")
		return false
	if not proof(await jump(1163,1709) and await walk(1256), "reboard B after recovery"): return false
	return true

func span(takeoff:Vector2,crown:Vector2,twice:bool,aim:Vector2) -> bool:
	# Repeat from the proven upper standing surface for comparable approach runs.
	host.active.player.reset_at(takeoff+Vector2.RIGHT*89)
	await ticks(10)
	if not await walk(takeoff.x):return false
	if twice:record("terrace")
	touch.move(-1)
	touch.jump(true)
	for frame in 130:
		if frame==21 and twice:touch.jump(true)
		if frame==(37 if twice else 20):touch.fire(aim)
		await physics_frame
		if host.active.player.position.x<crown.x: touch.move(0)
		if frame>5 and host.active.player.is_on_floor():break
	touch.jump(false)
	touch.move(0)
	print("P12 bracket landing ",host.active.player.position)
	return host.active.player.is_on_floor() and absf(host.active.player.position.y-crown.y)<2.0

func run() -> void:
	await route()
	await finish()
