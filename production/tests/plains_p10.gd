extends "res://tests/plains_roof_driver.gd"

func _initialize() -> void:
	run.call_deferred()

func take_ring(point: Vector2) -> bool:
	var pad:Vector2=touch.controls.hook_center
	var origin:=host.active.player.position+Vector2.UP*6
	touch.finger(7,pad,true)
	touch.drag(7,pad+origin.direction_to(point)*touch.controls.hook_radius)
	touch.lift(7)
	for i in 86:
		await physics_frame
		if host.active.controller.traversal.state==&"hook_hang" and host.active.player.position.distance_to(point)<49:
			return true
	return false

func ordinary_attempt(double_allowed:bool) -> float:
	# The closest route starts at the real spindle ledge, above the public road.
	var room:=host.active
	room.player.reset_at(Vector2(680,1870))
	await ticks(12)
	touch.jump(true)
	var highest:=room.player.position.y
	for i in 130:
		if double_allowed and i==19:touch.jump(true)
		if i==(41 if double_allowed else 19):touch.fire(Vector2.DOWN)
		await physics_frame
		highest=minf(highest,room.player.position.y)
		if i>6 and room.player.is_on_floor():break
	touch.jump(false)
	return highest

func outside_eave(east:bool) -> bool:
	# Give the wall user the much higher contact just underneath each roof.
	# This is a stronger starting position than the unassisted axle trial.
	var player:=host.active.player
	var side_dir:=1 if east else -1
	var sill_y:=1529 if east else 1530
	player.reset_at(Vector2(1262 if east else 220,sill_y))
	await ticks(3)
	touch.move(side_dir)
	for frame in 40:
		await physics_frame
		if host.active.controller.traversal.state==&"wall_attach":break
	if host.active.controller.traversal.state!=&"wall_attach":
		touch.move(0)
		return false
	touch.jump(true)
	await ticks(5)
	touch.move(-side_dir)
	for frame in 130:
		if frame==14:touch.fire(Vector2(side_dir,.3))
		if frame==34:touch.jump(true)
		await physics_frame
		if player.is_on_floor() and frame>15:
			break
	touch.move(0)
	touch.jump(false)
	return player.position.y>1370 and host.active.room.room_id=="P10"

func without(flag: String) -> bool:
	var state:=host.active.state
	var progress:=state.candidate()
	progress.flags.erase(flag)
	return state.commit(progress,state.revision)

func route() -> void:
	if not await prepare("P10","d012"):return
	if not proof(await stand(2000) and await walk(922),"arrive at the mill axle from the wind-chime roofs"):return
	record("rings")
	if not proof(await jump(795,1894) and await jump(678,1870),"the service gun is sufficient to reach the millwright's bench"):return
	await use_chest()
	if host.active.acquisition.active:await host.active.acquisition.finished
	if not proof(host.active.state.value.receipts.has("wr_P12_primary"),"actually collect the original CAP01 on the axle"):return
	record("")
	if not proof(gain("W") and await ordinary_attempt(false)>1300,"climb and recoil cannot reach the broken upper eave"):return
	if not proof(without("W") and gain("D") and await ordinary_attempt(true)>1300,"a double jump and upward recoil fall back onto the axle"):return
	record("")
	if not proof(gain("W") and gain("Q") and await ordinary_attempt(true)>1300,"the fully protected non-hook loadout still misses the gallery"):return
	if not proof(await outside_eave(false) and await outside_eave(true),"a real wall kick, full air jump and aimed recoil from both exterior walls stay below the turned eaves"):return
	host.active.player.reset_at(Vector2(680,1870))
	await ticks(10)
	if not proof(without("W") and without("D") and without("Q") and gain("H"),"use the earned grappling hook on a return visit"):return
	record("rings")
	touch.jump(true)
	await ticks(13)
	if not proof(await take_ring(Vector2(685,1685)),"jump from the axle and catch the first signalled ring"):return
	touch.jump(false)
	await ticks(8)
	for point in [Vector2(739,1550),Vector2(782,1410),Vector2(754,1270)]:
		await ticks(5)
		if not proof(await take_ring(point),"chain to the next fixed inspection ring "+str(point)):return
	touch.move(-1)
	touch.jump(true)
	await ticks(13)
	touch.jump(false)
	if not proof(await walk(655) and await stand(1277),"release into the real maintenance gallery"):return
	if not proof(await walk(698) and await jump(869,1273),"board the crown winch from the protected gallery"):return
	record("")
	await use_chest()
	await ticks(82)
	if not proof(await stand(126),"ride past the tower's enclosed middle to the crown"):return
	if not proof(await walk(745) and await jump(702,58),"leave the hoist for the solid upper door apron"):return
	if not proof(await walk(567) and await stand(58),"stand directly beneath the single northern opening"):return

	touch.jump(true)
	if not proof(await cross("P22","d595") and await stand(1620),"the crown opens onto the P22 landing with H alone"):return
	if not proof(await walk(535),"step west clear of the short upper receiving plank"):return
	if not proof(await cross("P10","d595") and await stand(58),"drop down the same gap onto the fixed crown step"):return

	# The old lower outlet is a separate route from the same eastern public road.
	var road_spawn: Array = host.active_doc.exits.d012.spawn
	host.active.player.reset_at(Vector2(road_spawn[0],road_spawn[1]))
	await ticks(8)
	if not proof(await walk(895) and await stand(2000),"return to the grating above the public downshaft"):return
	var pad:Vector2=touch.controls.left_center
	touch.finger(touch.MOVE,pad,true)
	touch.drag(touch.MOVE,pad+Vector2.DOWN*touch.controls.radius)
	touch.jump(true)
	await ticks(8)
	touch.jump(false)
	touch.move(0)
	if not proof(await stand(2927),"drop through the grating onto the P06 receiving shoulder"):return
	if not proof(await walk(843) and await cross("P06","d014") and await stand(82),"follow the original downshaft back to the lower mill"):return

func run() -> void:
	await route()
	await finish()
