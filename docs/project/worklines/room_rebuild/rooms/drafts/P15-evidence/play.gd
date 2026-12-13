extends "../P13-evidence/driver.gd"

func collect_cache(id: String, amount: int) -> bool:
	var position := FixedWorldProvider.point(host.active_doc.entities[id].properties.position)
	if not await land(position.x, position.y, "stand at " + id):
		return false
	var coin_start: int = host.active.services.ledger().gold
	await use_chest()
	await ticks(68)
	for offset in [48, -48, 0]:
		if not await walk(position.x + offset):
			return proof(false, "collect " + id)
	await ticks(8)
	var earnings: int = host.active.services.ledger().gold - coin_start
	return proof(earnings == amount, "%s wallet +%d, expected %d" % [id, earnings, amount])

func west() -> void:
	if not await land(696,60,"read the two open sides of the sunlit shelf"):return
	if not await land(431,291,"drop left to the foraging perch"):return
	if not await collect_cache("picker_supplies", 2):return
	if not await land(83,536,"go around the end into the west gallery"):return
	if not await land(246,536,"step up to the rooted thorn strip"):
		return
	if not await leap(456,536,Vector2.ZERO,"clear the tile-grown thorns and land on their far side"):return
	if not await land(632,715,"leave the west rock at its broken end; lower cap catches the descent"):return
	if not await land(553,715,"look down from the cap"):return
	if not await land(496,851,"drop to the forager's lower bank"):return
	if not await fire_at("root_forager"):return
	if not await land(282,851,"follow the patrol back to the west end"):return
	if not await leap(207,831,Vector2.ZERO,"hop onto the raised root"):return
	if not await collect_cache("root_cache", 3):return
	if not await land(651,851,"reach the lip of the fungus floor"):return
	touch.move(1)
	await leave("M01","d225",0)

func east(shortcut:=false) -> void:
	if not await land(696,60,"find the intact bridge below the entry"):return
	if not await land(927,297,"descend onto the closed stone cover"):return
	if not await land(1200,297,"move to fixed ground before waking the moth"):return
	touch.fire(Vector2.RIGHT)
	await ticks(220)
	var n=host.active.room.element_runtime.nodes
	if not proof(n.lamp_bud.accepted and n.moth_cocoon.phase=="docked","moth lights the flower and opens the stone cover"):return
	if shortcut:
		if not await land(942,546,"return to the open lid and stand on the previously hidden dry deck"):return
		if not await land(761,546,"escape through the western end beneath the bridge gunner"):return
		if not await land(706,715,"fall onto the low bypass cap"):return
		if not await land(797,715,"line up the open fungal hatch"):return
		if not proof(await walk(848),"release lateral steering over the opening"):return
		await leave("M01","d225",0)
		return
	if not await land(1381,297,"close the distance on the wide timber by the lamp"):return
	if not await fire_at("lamp_keeper"):return
	if not await land(1537,561,"drop from the guarded end to the right-hand gallery"):return
	if not await land(1735,561,"follow the gallery above the lower thorn bed"):return
	if not await land(1431,809,"descend beside the gallery and turn under the bridge"):return
	if not await land(1492,809,"read the east niche from the near lip"):return
	if not await leap(1698,847,Vector2.ZERO,"clear the thorns for the sheltered east cache"):return
	if not await collect_cache("wet_hollow_cache", 4):return
	if not await land(1668,847,"turn back at the edge of the low pocket"):return
	if not await leap(1470,809,Vector2.ZERO,"return over the thorns and regain the upper lip"):return
	if not await land(1210,910,"drop from the lower shelf towards the mushroom entrance"):return
	if not await land(918,910,"stop on the dry threshold; inspect both luminous walls before committing"):return
	var still:=OS.get_environment("P15_MOUTH_STILL")
	if not still.is_empty():
		await ticks(12)
		await RenderingServer.frame_post_draw
		if not proof(root.get_texture().get_image().save_jpg(still,.92)==OK,"capture the real opening before crossing, normal camera"):return
	touch.move(-1)
	await leave("M01","d225",0)

func returning() -> void:
	if not await land(942,910,"M01 sends the player to the dry shore"):return
	if not await land(1285,910,"approach the higher eastern floor"):return
	if not await leap(1385,809,Vector2.ZERO,"jump onto the low fungus sill"):return
	if not await land(1345,809,"turn toward the high underside of the old trestle"):return
	if not await leap(1234,546,Vector2(.10,1),"recoil onto the one-way return deck from the fungal sill",17):return
	if not await land(1210,546,"use the pier to aim up through the flower bridge"):return
	if not await leap(1295,297,Vector2(-.12,1),"rise through the upper deck to the sentry's flank",17):return
	if not await land(1382,297,"close on the inner half of the gunner's bank"):return
	if not await fire_at("lamp_keeper"):return
	if not await land(925,297,"cross the sleeping iris from the other side"):return
	if not await leap(805,60,Vector2(.18,1),"draw level with the opening to the plains",17):return
	if not await land(700,60,"line up with the real north hatch"):return
	touch.jump(true)
	await leave("P13","d019",0)

func verify_return() -> void:
	var wallet: int = host.active.services.ledger().gold
	await stop_host()
	var store := PlayableWorldSave.new()
	store.configure_world(slot, false)
	host = CandidateHost.new()
	host.storage = store
	host.room_changed.connect(rebind)
	root.add_child(host)
	await ticks(10)
	if not proof(host.active != null and host.active.room.room_id == "M01", "reload in M01"):
		return
	touch.jump(true)
	if not proof(await cross("P15", "d225"), "climb back into P15 after loading the same save"):
		return
	for id: String in ["picker_supplies", "root_cache", "wet_hollow_cache"]:
		var box := host.active.room.physical_action(id) as WorldCoinChest
		var claimed := (id == "wet_hollow_cache") == (mode == "east")
		proof(box != null and box.opened() == claimed, "%s opened=%s after return" % [id, claimed])
	proof(host.active.services.ledger().gold == wallet, "wallet still holds %d after return" % wallet)

func run() -> void:
	var reverse:=OS.get_cmdline_user_args()[0]=="return"
	if await begin("P15","M01" if reverse else "P13","d225" if reverse else "d019","d019" if reverse else "d225"):
		match mode:
			"west": await west()
			"east": await east()
			"light": await east(true)
			"return": await returning()
		if failures == 0 and mode in ["west", "east"] and capture_dir.is_empty():
			await verify_return()
	await finish()
