extends "res://tests/plains_p08.gd"
## Both houses are rooms within the P08 map identity. Follow the same door's
## actual touch interaction and retain the interior checkpoint for a second boot.
const WEST := "west_station"
const MIRA := "mira_shop"
const STREET := {WEST: Vector2(570,850), MIRA: Vector2(1830,850)}
const DOOR := Vector2(132,366)
const CHARGER := Vector2(504,366)
const COUNTER := Vector2(550,366)
var shell: WorldShell
var saved_inside := {}

func observe(label: String) -> void:
	print("P08 HOUSE ",label," frame=",Engine.get_process_frames()," at=",host.active.player.position)

func start_host() -> void:
	var store := PlayableWorldSave.new()
	store.configure_world(slot,false)
	shell=preload("res://game/application/world_shell.tscn").instantiate()
	shell.storage=store
	root.add_child(shell)
	await ticks(5)
	shell.continue_game()
	attach_world()
	await ticks(8)

func attach_world() -> void:
	host=shell.world
	if host == null: return
	host.room_changed.connect(rebind)
	rebind(host.active.room.room_id)

func stop_host() -> void:
	await preload("res://tests/world_audio_cleanup.gd").drain(shell)
	shell.free()
	await ticks(3)

func at_house(id: String) -> bool:
	return host != null and host.active != null and host.active.room.room_id == "P08" and host.active.interior_id == id

func enter_or_leave(id: String) -> bool:
	touch.tap(touch.controls.interact_center)
	for frame in 160:
		await physics_frame
		if not host.crossing and at_house(id) and host.active.player.is_on_floor():
			rebind("P08")
			return host.last_error.is_empty()
	return false

func visit(id: String) -> bool:
	var street:Vector2=STREET[id]
	if not verify(await walk(street.x) and await stand(street.y),id+" reach the street threshold"): return false
	await ticks(2)
	var handle = host.active.local_door.get_object()
	var name := str(host.canonical_doc.buildings[id].name)
	if not verify(handle.nearby().get("building","")==id and name in handle.hint.text and host.active.content_sites.choices().is_empty(),id+" street prompt identifies only this entrance"): return false
	await observe(id+"_street")
	if not verify(await enter_or_leave(id),id+" enter using the street door"): return false
	var room:=host.active
	if not verify(room.player.position.distance_to(DOOR)<4 and room.player.is_on_floor(),id+" land with feet on the entrance floor"): return false
	var top:=room.player.global_position+Vector2.UP*18
	var probe:=PhysicsRayQueryParameters2D.create(top,top+Vector2.UP*18,1)
	var clear:=room.player.get_world_2d().direct_space_state.intersect_ray(probe).is_empty()
	if not verify(clear and not id in room.state.value.explored,id+" doorway clears the standing head and keeps the P08 map identity"):return false
	await observe(id+"_inside")
	return true

func leave(id: String) -> bool:
	if not verify(await walk(DOOR.x) and await stand(DOOR.y) and await enter_or_leave(""),id+" exit on foot using the interior handle"):return false
	var street:Vector2=STREET[id]
	if not verify(host.active.player.position.distance_to(street)<4,id+" returns to its own street door"):return false
	await observe(id+"_returned")
	return true

func do_rest() -> bool:
	if not verify(await walk(CHARGER.x) and await stand(CHARGER.y),"reach the west charging station without a jump"):return false
	var room:=host.active
	var charger := room.room.station_animation
	if not verify(charger != null and charger.indoors and not charger.illustrated and is_equal_approx(charger.position.y, 384.0), "west station renders the live charging apparatus at floor height"):return false
	var menu:=room.equipment_menu
	touch.tap(touch.controls.interact_center)
	for i in 8: await process_frame
	if not verify(menu.panel.visible and menu.mode=="rest" and not menu.rest.disabled,"west charging station opens the real rest and equipment panel"):return false
	await observe("west_station_service")
	if not verify(await tap_button(menu.rest),"confirm rest on the real menu"):return false
	for frame in 330:
		await physics_frame
		if not paused and (not is_instance_valid(room.rest_sequence) or not room.rest_sequence.active) and room.state.value.rest.room=="P08":break
	if not verify(not paused and not menu.panel.visible and room.state.value.hp==room.controller.actor_resources.health.capacity and room.services.ledger().gold==35,"rest restores the injured arrival without spending money"):return false
	await observe("west_station_rested")
	return true

func interaction(id: String) -> bool:
	var sites:=host.active.content_sites
	touch.tap(touch.controls.interact_center)
	for i in 6: await process_frame
	if sites.menu.visible_panel() and sites.menu.heading.text=="交互":
		for button:Button in sites.menu.choices.get_children():
			if button.text==WorldContentSites.title(sites.rows[id].data): return await tap_button(button)
	return sites.menu.visible_panel()

func do_shop() -> bool:
	if not verify(await walk(COUNTER.x) and await stand(COUNTER.y),"reach Mira's counter from the door"):return false
	var room:=host.active
	var menu:=room.content_sites.menu
	if not verify(await interaction("town_arrival") and room.state.has("town_arrival"),"Mira's indoor introduction commits the town event"):return false
	await observe("mira_shop_story")
	if not verify(await tap_button(menu.dismiss) and not menu.visible_panel(),"return control after the conversation"):return false
	if not verify(await interaction("npc20_town") and menu.active_npc=="npc20_town","Mira offers the normal shop inventory"):return false
	var lamp:Button
	for button:Button in menu.choices.get_children():
		if "发光灯" in button.text:lamp=button
	if not verify(lamp != null and lamp.disabled and "240" in lamp.text and room.services.ledger().gold==35,"newcomer sees the priced lamp and cannot buy it with 35"):return false
	await observe("mira_shop_service")
	if not await tap_button(menu.dismiss):return false
	return not menu.visible_panel()

func remember_interior(id: String) -> bool:
	if not verify(host.active.checkpoint(),id+" accepts a native checkpoint while indoors"):return false
	saved_inside[id]=FileAccess.get_file_as_bytes(slot)
	return not saved_inside[id].is_empty()

func after_restart(id: String, target: Vector2) -> bool:
	if not verify(at_house(id) and host.active.player.position.distance_to(target)<4 and host.active.player.is_on_floor(),("street" if id=="" else id)+" restores a supported position"):return false
	return true

func reload_street(id: String) -> bool:
	var room:=host.active
	var old_receipts:Dictionary=room.state.value.receipts.duplicate(true)
	shell.open_pause()
	for frame in 4: await process_frame
	var save_button:=shell.page_host.find_child("SaveAndTitle",true,false) as Button
	if not verify(save_button != null and await tap_button(save_button) and shell.page==&"title" and shell.world==null,"save at the street door and return to title"):return false
	shell.continue_game()
	attach_world()
	await ticks(12)
	if not await after_restart("",STREET[id]):return false
	return verify(MetaSaveService.canonical_json(host.active.state.value.receipts)==MetaSaveService.canonical_json(old_receipts) and host.active.services.ledger().gold==35,"reopening the street preserves all service receipts")

func street_death_after_rest() -> bool:
	# The town is safe. Submit the standard fatal request to its real damage policy.
	if not verify(at_house("") and await walk(STREET[WEST].x+65), "step clear of the west door before the street injury"): return false
	var street := host.active
	var health := street.controller.actor_resources.health
	var cycle := int(street.state.value.cycle)
	var hit := DamageRequest.new()
	hit.target_id = &"player"
	hit.source_id = &"p08_interior_regression"
	hit.event_id = &"street_fatal"
	hit.actor_epoch = street.lifetime.actor_epoch
	hit.token = street.lifetime.token()
	hit.health_epoch = health.epoch
	hit.amount = health.capacity
	await ticks(45)
	if not verify(street.policy.submit(hit), "the street accepts lethal damage after the west-station rest"): return false
	for frame in 300:
		await physics_frame
		if at_house(WEST) and not host.crossing: break
	if not verify(at_house(WEST) and not host.crossing and host.active.player.is_on_floor() and host.active.player.position.distance_to(CHARGER)<3, "outdoor death returns to the supported indoor west charging station"): return false
	var live := host.active
	if not verify(live.state.value.cycle == cycle+1 and live.state.value.hp == live.controller.actor_resources.health.capacity and live.services.ledger().gold == 35, "one death cycle restores health and preserves the wallet"): return false
	return await leave(WEST)

func replay_checkpoint(id: String) -> bool:
	var writer:=FileAccess.open(slot,FileAccess.WRITE)
	writer.store_buffer(saved_inside[id])
	writer.close()
	await start_host()
	var expected:=CHARGER if id==WEST else DOOR
	if not await after_restart(id,expected):return false
	if not verify(host.active.services.ledger().gold==35 and (id!=MIRA or host.active.state.has("town_arrival")),id+" preserves progress in a freshly constructed world"):return false
	return await leave(id)

func journey() -> bool:
	if not verify(host.active.room.room_id=="P07" and await side("P08","d007",1) and await stand(850),"continue the cleared P07 road and physically enter P08"):return false
	if not verify(host.active.state.value.hp==3 and host.active.services.ledger().gold==35,"the genuine arrival is injured with 35 coins"):return false
	for id:String in [WEST,MIRA]:
		if not await visit(id):return false
		if id==WEST:
			if not await do_rest():return false
		elif not await do_shop():return false
		if not remember_interior(id) or not await leave(id) or not await reload_street(id):return false
		if id==WEST and not await street_death_after_rest():return false
	return true

func run() -> void:
	if DirAccess.copy_absolute("res://tests/fixtures/v43_road_after_town.json",ProjectSettings.globalize_path(slot))!=OK:
		printerr("Cannot install native P07 arrival")
		quit(1);return
	await start_host()
	var complete:=await journey() if host else false
	await stop_host()
	if complete:
		for id:String in [WEST,MIRA]:
			var restored:=await replay_checkpoint(id)
			await stop_host()
			if not restored:break
	elif not failures:failures+=1
	for suffix:String in ["",".backup",".tmp"]:
		if FileAccess.file_exists(slot+suffix):DirAccess.remove_absolute(slot+suffix)
	print("PLAINS P08 INTERIORS checks=%d failures=%d"%[checks,failures])
	quit(1 if failures else 0)
