extends "driver.gd"

func collect_safe(x: float, y: float, amount: int) -> bool:
	if not await land(x, y, "stand by the optional chest"): return false
	var cash: int = host.active.services.ledger().gold
	touch.tap(touch.controls.interact_center)
	await ticks(80)
	if not proof(await walk(x - 48) and await walk(x + 48) and await walk(x), "gather coins on the shelf"): return false
	var received: int = host.active.services.ledger().gold - cash
	if not proof(received == amount, "wallet gained %d of %d coins" % [received, amount]): return false
	touch.tap(touch.controls.interact_center)
	await ticks(18)
	return proof(host.active.services.ledger().gold == cash + amount, "second interaction leaves the wallet unchanged")

func east() -> void:
	if not await land(343,750,"approach the old portal abutment from the west road"):return
	if not await leap(527,750,Vector2.ZERO,"clear the backing block; stand on the launch shoulder"):return
	if not await land(618,750,"walk to the mouth of the upper quarry"):return
	if not await leap(843,595,Vector2(-.37,1),"vault to the brake bridge from the west road",15):return
	if not await land(1090,595,"take cover below the high gate coast"):return
	if not await leap(1350,425,Vector2(-.45,1),"recoil into the guard's firing lane",15):return
	if not await land(1389,425,"brace on the inland half of the gate apron"):return
	if not await fire_at("causeway_watch"):return
	await leave("P14","d018",1)

func quarry() -> void:
	if not await land(1517,425,"cross the gate apron towards its watched lip"):return
	if not await fire_at("causeway_watch"):return
	if not await land(1230,987,"take the sheltered descent under the gate"):return
	if not await land(1015,987,"approach the traveling saw from the upper sorting floor"):return
	if not await land(854,987,"stand at the edge of the vertical saw stroke"):return
	if not await leap(674,987,Vector2.ZERO,"jump west through the upper saw crossing"):return
	if not await land(475,1144,"catch the west sorting face below the bridge"):return
	if not await collect_safe(180, 1144, 2): return
	if not await land(575,1430,"step down to the long weighing bridge"):return
	if not await land(895,1430,"cross the cavity above the lower portal berth"):return
	if not await land(968,2042,"descend between the right sling and the portal dock onto the mushroom road"):return
	touch.move(-1)
	await leave("P15","d019",0)

func returning(recover:=false) -> void:
	if not await land(939,2042,"receive from the fungus hatch on the low loading bank"):return
	if not await land(1120,2042,"get below the cargo sling"):return
	if not await leap(1124,1803,Vector2.DOWN,"recoil through the one-way lower sling",17):return
	if not await land(1015,1803,"approach the portal bay across the open lower well"):return
	if not await leap(835,1700,Vector2(-.12,1),"cross to the mouth of the west loading dock"):return
	if not await land(564,1700,"walk beneath the weighing bridge into the freight receiver"):return
	touch.move(-1)
	var p=host.active.player
	var reached:=false
	for i in 100:
		await physics_frame
		if p.position.y<900:
			reached=true
			break
	touch.move(0)
	if not proof(reached,"low side mouth turns the westward approach onto the old upper road"):return
	if not await land(567,750,"settle on the upper apron's outgoing side"):return
	if recover:
		var before:int=host.active.controller.actor_resources.health.current
		if not await land(707,987,"step off short of the high board; the sheltered left end of the sorting bridge catches the miss"):return
		if not proof(host.active.controller.actor_resources.health.current==before,"miss does not send the player back to the fungus threshold"):return
		if not await land(498,1144,"retreat to the protected west shelf underneath the high road"):return
		if not await land(575,1430,"take the weighing bridge to rejoin the lower route"):return
		if not await land(895,1430,"follow the bridge past the freight receiver"):return
		if not await land(968,2042,"regain the fungus access from underneath"):return
		touch.move(-1)
		await leave("P15","d019",0)
		return
	if not await leap(329,750,Vector2.ZERO,"return over the abutment to the west passage"):return
	await leave("P03","d017",-1)

func crown() -> void:
	if not await land(1515,425,"advance under the crane crown"):return
	if not await fire_at("causeway_watch"):return
	if not await land(1311,425,"prepare to launch off the front of the gate apron"):return
	if not await leap(1095,244,Vector2(.30,1),"gain the upper crane rail and pass above the saw",16):return
	if not await land(796,244,"walk along the crown above the brake bridge"):return
	if not await leap(538,387,Vector2(.72,.5),"clear the wide gap to the west observation shelf",12):return
	if not await collect_safe(195, 387, 3):return
	if not await land(393,387,"turn back from the enclosed bluff"):return
	if not await land(590,750,"drop down the inner edge to the actual west apron"):return
	if not await leap(315,750,Vector2(.2,1),"clear the portal backing on the old road"):return
	await leave("P03","d017",-1)

func freight() -> void:
	if not await land(1515,425,"hold the coastal gate landing"):return
	if not await fire_at("causeway_watch"):return
	if not await land(1280,1361,"commit to the east drop, bypass the saw board and watch the dive lane"):return
	if not await leap(1466,1361,Vector2.ZERO,"jump the loaded thorn bed towards the watch shelf"):return
	if not await collect_safe(1535, 1361, 4):return
	if not await land(1450,1361,"turn towards the fungus road below the thorn deck"):return
	if not await leap(1286,1361,Vector2.ZERO,"jump over the thorns on the return before the next dive"):return
	if not await land(1161,1803,"drop past the loaded shelf to the low sling"):return
	if not await land(975,2042,"take the sheltered end down to the root apron"):return
	touch.move(-1)
	await leave("P15","d019",0)

func west_wall(expected := 2) -> void:
	if not await land(904,2042,"prepare to cross to the opposite side of the true fungus opening"):return
	if not await leap(640,2001,Vector2(1,.55),"reach the west bank across the open hatch",13):return
	if not await land(439,2001,"approach the raised west floor"):return
	if not await leap(300,1952,Vector2.ZERO,"gain the west floor and inspect the wall"):return
	if not await collect_safe(245, 1952, expected):return
	await ticks(32)
	var still:=OS.get_environment("QUARRY_WALL_STILL")
	if not still.is_empty():
		await RenderingServer.frame_post_draw
		if not proof(root.get_texture().get_image().save_jpg(still,.90)==OK,"capture former west seam at normal player camera"):return
	if not await land(600,2001,"come back to the long lower shore"):return
	touch.move(1)
	await leave("P15","d019",0)

func revisit() -> void:
	var before: int = host.active.services.ledger().gold
	await west_wall()
	if failures: return
	await ticks(45)
	if not await land(700, 60, "line up with d019 from the P15 shelf"): return
	touch.jump(true)
	if not proof(await cross("P13", "d019"), "re-enter P13 through d019 with the same save"): return
	var session := host.active
	for id in ["root_safe", "crane_safe", "sorting_safe", "freight_safe"]:
		var chest := session.room.physical_action(id) as WorldCoinChest
		var claimed: bool = session.state.value.receipts.has("income:chest:P13/" + id)
		var opened: bool = id == "root_safe"
		if not proof(chest != null and chest.opened() == opened and claimed == opened,
				"%s opened=%s and receipt=%s after re-entry" % [id, opened, claimed]): return
	if not proof(session.services.ledger().gold == before + 2, "two root coins counted exactly once after re-entry"): return
	await west_wall(0)
	if failures: return
	await ticks(12)
	proof(host.active.services.ledger().gold == before + 2, "second exit leaves the two coins intact")

func run() -> void:
	var choice:=OS.get_cmdline_user_args()[0]
	var origins:={"east":["P03","d017","d018"],"quarry":["P14","d018","d019"],"return":["P15","d019","d017"],"wall":["P15","d019","d019"],"miss":["P15","d019","d019"],"crown":["P14","d018","d017"],"freight":["P14","d018","d019"]}
	var args:Array=origins["wall" if choice == "reentry" else choice]
	if await begin("P13",args[0],args[1],args[2]):
		match choice:
			"east":await east()
			"quarry":await quarry()
			"crown":await crown()
			"miss":await returning(true)
			"freight":await freight()
			"return":await returning()
			"wall":await west_wall()
			"reentry":await revisit()
	await finish()
