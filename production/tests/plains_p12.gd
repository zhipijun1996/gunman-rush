extends "res://tests/plains_roof_driver.gd"

func _initialize() -> void:
	run.call_deferred()

func route() -> void:
	if not await prepare("P12","d016"):return
	if not proof(await stand(2220),"arrive on the town-side east sill"):return
	record("terrace")
	if not proof(await jump(952,2152),"cross the open town hatch onto the counterweight"):return
	await use_chest()
	if not proof(await stand(1622),"ride from the town lantern to the lookout"):return
	if not proof(await jump(770,1550),"step off the moving cage on the west terrace"):return
	if not proof(await walk(530) and await stand(1550),"reach the sheltered observation seat without an ability"):return
	record("")
	if not proof(await walk(128) and await stand(1550),"reach the wind-chime road on the same level"):return
	if not proof(await walk(765) and await jump(938,1622) and await jump(1040,1622),"return to the tower footing"):return
	if not proof(await jump(1084,1550),"step up to the climbing face"):return
	var player:=host.active.player
	touch.move(1)
	touch.jump(true)
	await ticks(16)
	touch.fire(Vector2(0,1))
	await ticks(110)
	touch.jump(false)
	touch.move(0)
	if not proof(player.position.y>1150,"the initial gun cannot crest the clock tower"):return
	if not proof(gain("W"),"restore earned wall ability"):return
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
