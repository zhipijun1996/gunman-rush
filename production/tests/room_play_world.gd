extends "res://tests/plains_p06.gd"
## The actual touch route crosses both seams without changing sessions by hand.
## Run headless with --fixed-fps 60. Only the opening room is selected.
const Arena = preload("res://tests/plains_p07.gd")
const Stage = preload("res://game/room_play/stage/host.gd")
var profile := "world_route_%d_%d" % [OS.get_process_id(),Time.get_ticks_usec()]

func start_host() -> void:
	var world := Stage.new()
	world.start_room = "P05"
	world.start_edge = "top"
	world.slot = profile
	host = world
	host.room_changed.connect(rebind)
	root.add_child(host)
	slot = host.storage.path
	await ticks(12)

func test_label() -> String:
	return "LINKED PLAINS"

func arena_route() -> bool:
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
				if step.size()>3 and (age==0 or (step.size()>4 and age % step[4] == 0)):
					touch.fire(Vector2(step[3],0))
				await physics_frame
				if host.active.room.room_id!="P07": return false
		print("Arena ", player.position," wave ",host.active.encounters[0].next_wave)
	var fight := host.active.encounters[0]
	if not verify(fight.next_wave==2 and fight.arena.cleared,"finish both waves"): return false
	touch.interact()
	await ticks(115)
	if not verify(host.active.state.has(Arena.WON),"confirm on the lift"): return false
	if not verify(await walk(1340),"westward approach"): return false
	if not verify(await jump(1150,660),"return to middle"): return false
	if not verify(await jump(948,604) and await walk(710),"approach eave"): return false
	if not verify(await jump(534,496),"on eave"): return false
	if not verify(await walk(442),"leave eave"): return false
	return verify(await jump(186,484,Vector2.RIGHT),"back to the vestibule")

func route() -> void:
	if not verify(await stand(136) and host.active is Stage.Visit, "real launch shelf"): return
	if not verify(host.storage.web_storage_key() == "gunman_rush.plains.m13."+profile and
		(host.storage as PlayableWorldSave).previous_folder.is_empty(), "isolated slot and no V45 import"): return
	touch.jump(true)
	if not verify(await cross("P06","d005") and await stand(1638),"jump through grate"): return
	if not verify(await walk(1320) and await collect("coin20_P06",35),"one ordinary cache"): return
	if not verify(await walk(845) and await stand(1638),"walk to grate"): return
	await drop()
	if not verify(await cross("P05","d005") and await stand(136),"back to launch shelf"): return
	var cash: int = host.active.services.ledger().gold
	if not verify(cash==35 and host.active.checkpoint(),"carry coins into P05"): return
	var before := FileAccess.get_file_as_bytes(slot)
	await stop_host()
	await start_host()
	if not verify(before==FileAccess.get_file_as_bytes(slot) and host.active.services.ledger().gold==cash
		and host.active.state.value.entry=="d005" and await stand(136),"read-only resume"): return
	touch.jump(true)
	if not verify(await cross("P06","d005") and await stand(1638) and
		host.active.room.physical_action("coin20_P06").opened(),"restore cache across visits"): return
	if not verify(await play(ROAD) and await stand(1232),"take the original low road"): return
	(host as Stage).select(true)
	if not verify(await play([["walk",2335],["jump",1,14],["boost",1,-0.9,1,20],["land",1],
			["right",1],["jump",1,14],["boost",1,-0.89,1,17],["land",1]]) and await stand(834),"climb to arena"): return
	if not verify(await side("P07","d006",1) and await stand(484) and (host as Stage).plane.visible,"P07 receiving apron"): return
	(host as Stage).select(false)
	if not await arena_route(): return
	cash += 35
	if not verify(host.active.services.ledger().gold==cash,"receive the arena purse"): return
	if not verify(await side("P06","d006",-1) and await stand(834),"back to P06"): return
	if not verify(await play([["walk",2740],["jump",-1,15],["boost",-1,-1,-1,36],["walk",1420]]) and await stand(1152),"cross bridge"): return
	if not verify(await walk(934),"walk to the well"): return
	await ticks(60)
	if player.position.y < 1500: await drop()
	if not verify(await stand(1638) and await walk(845),"walk back to grate"): return
	await drop()
	if not verify(await cross("P05","d005") and await stand(136),"return to P05"): return
	touch.jump(true)
	if not verify(await cross("P06","d005") and await stand(1638),"enter P06 before lethal damage"): return
	await ticks(90)
	if not await die(): return
	verify(await stand(136) and host.active.services.ledger().gold==cash and host.active.state.has("gun"),"respawn at launch with receipts")
