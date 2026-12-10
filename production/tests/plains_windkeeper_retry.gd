extends "res://tests/plains_windkeeper.gd"
## Separate supplied-fixture probe: arrive equipped for the hook return, then
## sustain real guardian pressure without clearing its health.
func rejects_marker(destination: String, signature: String, marker: Dictionary) -> bool:
	var prior:=host.active
	var original:=prior.state.value
	var staged:=prior.state.candidate()
	staged.content_version=signature
	staged.rest.room=destination
	staged.visited_states[destination]=marker
	prior.state.value=staged
	var before:=FileAccess.get_sha256(slot)
	var probe:=OrdinaryRoomSession.new()
	root.add_child(probe)
	var error:=probe.open(host.read_destination(destination),null,prior,host.catalog,"",true)
	prior.state.value=original
	probe.free()
	var read_only:=FileAccess.get_sha256(slot)==before
	if error!="room_content_save_version_mismatch" or not read_only:printerr("unexpected restore result ",error," read-only=",read_only)
	return error=="room_content_save_version_mismatch" and read_only

func run() -> void:
	if not await prepare("P22","d595"):await finish();return
	if not proof(gain("H") and await walk(690) and await stand(1620),"reach the lee bench from the known hook-return board"):await finish();return
	await use_chest()
	touch.tap(host.active.equipment_menu.rest.get_global_rect().get_center())
	for frame in 550:
		await physics_frame
		if not paused and host.active.controller.active and host.active.state.value.rest.room=="P22":break
	if not proof(host.active.state.value.rest.room=="P22","persist the actual local bench"):await finish();return
	if not proof(await climb_court() and await walk(408) and await stand(1682),"choose a new trial after sitting at the bench"):await finish();return
	await use_chest()
	var old=host.active
	var mob:WindkeeperPressureEncounter=old.encounters[0].boss.encounter
	var fight: WorldRoomEncounter = old.encounters[0]
	for tick in 260:
		await physics_frame
		if fight.boss.engaged: break
	# Direct placement isolates interaction access at the exact station.
	# The separate route covers reaching this deck and charging via touch.
	old.player.reset_at(old.room.rest_point)
	await ticks(3)
	touch.tap(touch.controls.interact_center)
	await ticks(3)
	if not proof(fight.battle_active() and not old.equipment_menu.panel.visible and not old._equipment_access("rest",""),"sealed combat keeps the live charge station unavailable even at its socket"): await finish();return
	for i in 8000:
		await physics_frame
		if host.active!=old or old.controller.actor_resources.health.terminal:break
		if mob.active:
			touch.move(signf(mob.motor.position.x-old.player.position.x))
	touch.move(0)
	var signed: String=host.active.state.value.content_version
	var foreign:=WorldRoomDocument.save_identity(host.read_destination("P10"),host.catalog.bundle_sha256)
	if not proof(rejects_marker("P10",foreign,{"refresh_on_leave":true}),"a marker in a different room cannot restore the local rest even with its current signature"):await finish();return
	if not proof(rejects_marker("P22","unknown fixture".sha256_text(),{"refresh_on_leave":true}),"an unauthenticated same-room marker cannot overwrite the disk slot"):await finish();return
	if not proof(rejects_marker("P22",signed,{"refresh_on_leave":true,"content_version":"unknown layout".sha256_text()}),"a real foreign layout cannot be mistaken for the bare rest marker"):await finish();return
	for i in 650:
		await physics_frame
		if host.active!=old and host.active.controller.active and not host.crossing:break
	proof(host.active!=old and host.active.room.room_id=="P22" and host.active.player.position.distance_to(Vector2(690,1620))<6 and not host.active.state.has("encounter_P22_clear") and not host.active.services.ledger().owned.has("B28") and not host.active.encounters[0].boss.engaged,"real death returns to the sheltered bench with a fresh idle guardian and no loot")
	await finish()
