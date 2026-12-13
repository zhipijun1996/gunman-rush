extends "res://tests/plains_p08_interiors.gd"
## Test the revised street on an isolated fresh slot, without loading old town visits.
const DOC := "res://../docs/project/worklines/room_rebuild/rooms/drafts/P08-candidate.json"

class Village extends WorldGameHost:
	func read_destination(id: String) -> Dictionary:
		if id == "P08":
			return WorldRoomDocument.read(DOC)
		return super(id)

func visit_shops() -> bool:
	if not verify(await preload("res://tests/plains_start_input.gd").take_ground_gun(host),"acquire the field gun"): return false
	host.enter_room("P08","d007")
	if not verify(at_house("") and await stand(850), "enter on the west bank"): return false
	if not await visit(WEST): return false
	if not verify(await walk(CHARGER.x) and await stand(CHARGER.y), "walk to the charging station"): return false
	var room := host.active
	var station := room.room.station_animation
	if not verify(station and station.indoors and not station.illustrated and is_equal_approx(station.position.y,384.0),"interior charging station on floor"): return false
	var wallet: int = room.services.ledger().gold
	touch.tap(touch.controls.interact_center)
	await ticks(8)
	var menu:=room.equipment_menu
	if not verify(menu.panel.visible and menu.mode=="rest" and not menu.rest.disabled,"station offers rest"): return false
	if not verify(await tap_button(menu.rest),"use the station"): return false
	for frame in 330:
		await physics_frame
		if not paused and (not is_instance_valid(room.rest_sequence) or not room.rest_sequence.active) and room.state.value.rest.room=="P08":break
	if not verify(not paused and not menu.panel.visible and room.state.value.rest.room=="P08" and room.services.ledger().gold==wallet,"P08 rest is free and committed"):return false
	if not await leave(WEST) or not await visit(MIRA): return false
	if not verify(await walk(COUNTER.x) and await stand(COUNTER.y),"walk to the bell counter"):return false
	var dialog:=host.active.content_sites.menu
	if not verify(await interaction("town_arrival") and host.active.state.has("town_arrival"),"talk to Mira inside"):return false
	if not verify(await tap_button(dialog.dismiss) and not dialog.visible_panel(),"dismiss Mira"):return false
	if not verify(await interaction("npc20_town") and dialog.active_npc=="npc20_town","open the shop"):return false
	if not verify(await tap_button(dialog.dismiss) and not dialog.visible_panel(),"dismiss store"):return false
	return await leave(MIRA)

func run() -> void:
	print("P08 candidate ",FileAccess.get_sha256(DOC))
	var store:=PlayableWorldSave.new()
	store.configure_world(slot,false)
	host=Village.new()
	host.storage=store
	host.room_changed.connect(rebind)
	root.add_child(host)
	await ticks(8)
	if not await visit_shops() and failures==0:failures+=1
	if host.active!=null:await host.active.audio_service.shutdown()
	host.free()
	await ticks(3)
	for suffix in ["", ".backup", ".tmp"]:
		if FileAccess.file_exists(slot+suffix):DirAccess.remove_absolute(slot+suffix)
	print("P08 MILL DOORS checks=",checks," failures=",failures)
	quit(1 if failures else 0)
