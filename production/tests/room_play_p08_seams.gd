extends "res://tests/plains_p08.gd"
## Fixed 60 Hz. Continuous real touch route from the P06 edge. No staged flags.
const Stage = preload("res://game/room_play/stage/host.gd")
const Arena = preload("res://tests/plains_p07.gd")

func run() -> void:
	working_room = "P08 seams"
	var stage := Stage.new()
	stage.start_room = "P06"
	stage.start_edge = "d006"
	stage.slot = "seams_%d_%d" % [OS.get_process_id(),Time.get_ticks_usec()]
	host = stage
	host.room_changed.connect(rebind)
	root.add_child(host)
	slot = host.storage.path
	await ticks(12)
	if await arena() and await station(): await lookout()
	await finish()

func arena() -> bool:
	if not verify(await side("P07","d006",1) and await stand(484),"west vestibule"): return false
	var s := host.active
	var jumping := false
	for packet: Array in [Arena.APPROACH,Arena.FIRST,Arena.SECOND,Arena.STATION]:
		for step: Array in packet:
			var axis: int = step[1] if step.size()>1 else 0
			var held: bool = step.size()>2 and step[2]
			for age in step[0]:
				touch.move(axis)
				if held != jumping:
					touch.jump(held)
					jumping = held
				if step.size()>3 and (age==0 or (step.size()>4 and age % step[4]==0)):
					touch.fire(Vector2(step[3],0))
				await physics_frame
				if s != host.active: return verify(false,"stay on the same attempt")
		print("P07 ",s.player.position," wave ",s.encounters[0].next_wave)
	var fight := s.encounters[0]
	if not verify(fight.next_wave==2 and fight.arena.cleared and not s.state.has(Arena.WON) and s.services.ledger().gold==0,"two waves, no auto reward"): return false
	touch.interact()
	await ticks(115)
	return verify(s.state.has(Arena.WON) and s.services.ledger().gold==35,"confirm victory")

func station() -> bool:
	var hp := host.active.controller.actor_resources.health.current
	if not verify(await side("P08","d007",1) and await stand(850),"first d007 crossing"): return false
	var s := host.active
	print("d007 ",s.player.position," hp ",hp," gold ",s.services.ledger().gold)
	if not verify(not s.get_meta("town_return") and not s.state.has("town_arrival") and s.controller.actor_resources.health.current==hp and s.services.ledger().gold==35,"arrival preserves injury and purse"): return false
	if not verify(await walk(135) and await side("P07","d007",-1) and await stand(500),"return to P07"): return false
	var gates := host.active.room.element_runtime.nodes
	if not verify(gates.west_gate.active and gates.east_gate.active and host.active.room.enemies.is_empty() and host.active.services.ledger().gold==35,"cleared vestibule and no repeat reward"): return false
	save_review_arrival("P07")
	print("P07 return ",host.active.player.position)
	return verify(await side("P08","d007",1) and await stand(850) and host.active.get_meta("town_return"),"real town return")

func lookout() -> void:
	var s := host.active
	if not verify(await walk(800) and await use_site("town_arrival") and s.state.has("town_arrival") and s.state.value.receipts.has("wr_P08_primary"),"Mira speaks before travel"): return
	if not verify(await walk(1005) and await jump(1005,782) and await use_observation_lift(),"ride above the street"): return
	if not verify(await use_vertical_door("P12","d016") and await stand(2226),"physical ascent"): return
	print("P12 ",host.active.player.position)
	if not verify(host.active.state.value.receipts.has("wr_P08_primary") and not host.active.state.has("heart_inspected"),"progress carried to P12"): return
	if not verify(await walk(980) and await cross("P08","d016") and await stand(54),"physical descent"): return
	print("d016 ",host.active.player.position)
	verify(host.active.get_node("CourtyardShutter").collision_layer==1 and host.active.services.ledger().gold==35 and not host.active.state.has("heart_inspected"),"no inspection on empty-handed return")
