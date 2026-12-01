extends SceneTree
## The actual N02 counter and shop on the content-channel test floor until N02 ships.
const Touch := preload("res://tests/plains_touch_driver.gd")
const MERCHANT := "npc20_mine"
const OFFER := "shop20_collectible_RES04"
const ITEM := "RES04"
const KIND := "resonance_fragment"
const INVENTORY := "resonance_shard"
const STARTING_GOLD := 145
var touch := Touch.new()
var session := OrdinaryRoomSession.new()
var failed := false

func _initialize() -> void:
	run.call_deferred()

func wait_ticks(count: int) -> void:
	for i in count: await physics_frame

func check(ok: bool, detail: String) -> bool:
	if not ok:
		failed = true
		printerr("SHOP_FAIL ",detail)
	return ok

func mark(label: String) -> void:
	print("V29_FRAME ",label," ", Engine.get_process_frames()," N02 ",session.player.position)
	var folder := OS.get_environment("ROOM_REVIEW_STILLS")
	if folder.is_empty(): return
	RenderingServer.frame_post_draw.connect(func():
		check(root.get_texture().get_image().save_png(folder.path_join("SHOP-"+label+".png"))==OK,"capture "+label)
	,CONNECT_ONE_SHOT)

func tap_at(point: Vector2) -> void:
	touch.finger(Touch.USE,point,true)
	await wait_ticks(3)
	touch.lift(Touch.USE)
	await wait_ticks(5)

func find_offer(menu: WorldContentMenu, title: String) -> Button:
	for button: Control in menu.choices.get_children():
		if button is Button and button.text.begins_with(title): return button
	return null

func visit() -> void:
	var catalog := WorldContentCatalog.new()
	if not check(catalog.load_locked().ok,"load the published world"): return
	var doc := WorldRoomDocument.read("res://tests/content_channel_room.json")
	doc.room_id="N02"
	doc.entities={"floor":doc.entities.floor}
	doc.erase("content_bindings")
	doc.sites={MERCHANT:{"at":[335,366]}}
	root.add_child(session)
	if not check(session.open(doc,null,null,catalog).is_empty(),"open a production session on the shop test floor"): return
	touch.attach(session)
	var budget := session.state.candidate()
	budget.services.gold=STARTING_GOLD
	for flag in ["W","H","D"]: budget.flags.append(flag)
	if not check(session.state.commit(budget,session.state.revision),"fund the test wallet"): return
	var quote:=catalog.shop_quote(OFFER)
	if not check(quote.ok and quote.npc_id==MERCHANT and quote.price==140,"select the world catalogue offer"): return
	var reward: Dictionary=catalog.lookup("rewards",quote.reward_id).row
	if not check(reward.formal_item_id==ITEM and reward.reward_kind==KIND,"match the actual resource in the offer"): return
	var title := WorldContentSites.title(reward)
	var before_count := int(session.state.value.inventory.get(INVENTORY,0))
	var menu:=session.content_sites.menu
	var received: Array = []
	session.acquisition.started.connect(func(kind: StringName,id: String): received.append([str(kind),id]))
	await wait_ticks(16)
	mark("shop_arrival")
	touch.move(1)
	for i in 90:
		await physics_frame
		if session.player.position.x>=306: break
	touch.move(0)
	await tap_at(touch.controls.interact_center)
	if not check(menu.visible_panel() and menu.active_npc==MERCHANT,"open the merchant by talking at the counter"): return
	var button:=find_offer(menu,title)
	if not check(button!=null and not button.disabled,"the catalogue offer is selectable"): return
	var at := button.get_global_rect().get_center()
	if not check(button.text.contains(str(int(quote.price))),"the quoted item can be bought"): return
	await wait_ticks(24)
	mark("quote")
	await wait_ticks(16)
	await tap_at(at)
	var remainder:=STARTING_GOLD-int(quote.price)
	if not check(session.acquisition.active and received==[[KIND,ITEM]] and session.services.ledger().gold==remainder,"buy once through the real shop button"): return
	if not check(session.state.value.receipts.has(quote.reward_id) and int(session.state.value.inventory.get(INVENTORY,0))==before_count+1,"record the purchase and item once"): return
	# A second touch at the previous checkout position during the reveal cannot charge the player.
	await tap_at(at)
	await wait_ticks(33)
	if not check(session.acquisition.active and received==[[KIND,ITEM]] and session.services.ledger().gold==remainder,"double tap keeps the paid balance"): return
	if not check(session.acquisition.presentation.held_texture != null,"display the resonance fragment in the player’s hands"): return
	mark("item_raised")
	for tick in 180:
		if not session.acquisition.active: break
		await physics_frame
	if not check(not session.acquisition.active and session.controller.active,"finish the reveal and restore inputs"): return
	touch.move(1)
	await wait_ticks(4)
	touch.move(0)
	await wait_ticks(5)
	mark("control_returned")
	await tap_at(touch.controls.interact_center)
	if not check(menu.visible_panel(),"revisit the counter"): return
	button=find_offer(menu,title)
	if not check(button!=null and button.disabled and button.text.contains("已售出"),"the resonance fragment is sold out"):return
	await tap_at(button.get_global_rect().get_center())
	if not check(received.size()==1 and session.services.ledger().gold==remainder and int(session.state.value.inventory.get(INVENTORY,0))==before_count+1,"tapping sold out cannot duplicate the item or charge again"): return
	mark("sold_out")
	await wait_ticks(30)
	await tap_at(menu.dismiss.get_global_rect().get_center())
	if not check(not menu.visible_panel(),"close the shop and resume"): return
	touch.move(-1)
	await wait_ticks(12)
	touch.move(0)
	mark("shop_end")
	print("SHOP_PAYMENT ",STARTING_GOLD," - ",int(quote.price)," = ",remainder,"; receipts=1; held=",received)

func run() -> void:
	await visit()
	await wait_ticks(10)
	if session.audio_service!=null: await session.audio_service.shutdown()
	session.queue_free()
	await process_frame
	await process_frame
	if not failed: print("SHOP_PLAY N02 failures=0")
	quit(1 if failed else 0)
