extends "res://tests/world_content_sites.gd"
## Exercise the live shop transaction for every offer in the locked world.
## Each seller uses a grounded test counter in its own catalog room.

var successful_sales := 0

func visit_seller(npc: Dictionary, offers: Array) -> void:
	var store := Storage.new()
	var session := await enter(npc.room,[npc.id],store)
	if not is_instance_valid(session) or not is_instance_valid(session.content_sites):
		check(false,"open "+str(npc.name)+"’s shop")
		if is_instance_valid(session): session.free()
		return
	var sites := session.content_sites
	for offer: Dictionary in offers:
		var product: Dictionary = catalog.lookup("rewards",offer.reward_key).row
		var price := int(offer.price)
		var available := session.state.candidate()
		for requirements: Array in [npc.requires,npc.get("presence",{}).get("requires",[]),offer.requires,product.requires]:
			for flag: String in requirements:
				if flag not in available.flags: available.flags.append(flag)
		available.services.gold = price-1
		check(session.state.commit(available,session.state.revision),"prepare the buyer for "+offer.id)
		var revision := session.state.revision
		check(not sites.buy(npc.id,offer.id,revision) and session.state.revision==revision and not session.acquisition.active,"insufficient balance leaves "+offer.id+" on the counter")
		var wallet := session.state.candidate()
		wallet.services.gold = price+5
		check(session.state.commit(wallet,revision),"fund the buyer")
		revision = session.state.revision
		store.writable = false
		check(not sites.buy(npc.id,offer.id,revision) and session.services.ledger().gold==price+5 and not session.acquisition.active,"a rejected sale can be retried: "+offer.id)
		store.writable = true
		var purchased := sites.buy(npc.id,offer.id,revision)
		check(purchased,"buy "+offer.id)
		if purchased: successful_sales+=1
		check(session.acquisition.active and store.saved.receipts.has(product.id) and store.saved.services.gold==5,"commit price and product together before presenting "+offer.id)
		if session.acquisition.active:
			var view := session.acquisition.presentation
			check(view.held_texture!=null and view.held_region.has_area() and view.caption.text.contains(product.display_name),"hold the actual purchased item and show its name: "+offer.id)
			await session.acquisition.finished
		# Give the buyer enough to buy it again, so only the sold-out receipt blocks the second sale.
		var replenished := session.state.candidate()
		replenished.services.gold = price+5
		check(session.state.commit(replenished,session.state.revision),"prepare a funded return visit")
		var paid := session.state.revision
		check(not sites.buy(npc.id,offer.id,paid) and paid==session.state.revision and not session.acquisition.active,"sold-out item cannot charge or replay: "+offer.id)
	await session.audio_service.shutdown()
	session.free()
	await frames(2)

func check_environment_tools() -> void:
	var doc:=preload("system_room_fixture.gd").flat("P08")
	doc.sites={"npc20_town":{"at":[160,585]}}
	doc.entities.station=preload("service_chamber.gd").entity("station","recovery.station",{"position":[350,585]})
	doc.entities.gas=preload("service_chamber.gd").entity("gas","zone.environment",{"mode":"gas","bounds":[485,465,105,138]})
	doc.entities.water=preload("service_chamber.gd").entity("water","zone.environment",{"mode":"water","bounds":[720,465,105,138]})
	doc.entities.pillar=preload("service_chamber.gd").entity("pillar","platform.solid",{"rect":[402,420,32,183]})
	var room:=OrdinaryRoomSession.new()
	root.add_child(room)
	var err:=room.open(doc,Storage.new(),null,catalog)
	check(err.is_empty(),"bind the tool shop and environment test chamber: "+err)
	if not err.is_empty(): room.free();return
	await frames(8)
	var stock:=room.state.candidate()
	stock.services.gold=catalog.shop_quote("shop20_EQ_LAMP").price+catalog.shop_quote("shop20_EQ_FILTER").price
	check(room.state.commit(stock,room.state.revision),"fund both P08 tools at the locked prices")
	for id: String in ["EQ_LAMP","EQ_FILTER"]:
		check(room.content_sites.buy("npc20_town","shop20_"+id,room.state.revision) and not room.services.active(id),"buy "+id+" without equipping")
		if room.acquisition.active: await room.acquisition.finished
	check(room.services.ledger().gold==0 and not room.equipment_transaction("equip","EQ_FILTER",room.state.revision),"spend the exact price and require a rest point to fit the filter")
	var network:=WorldLightNetwork.of(room.room)
	network.controller=room.controller
	check(network.sample(room.player.global_position,["equipped_light"])==0,"a purchased, unmounted lamp casts no light")
	var hp:=room.controller.actor_resources.health.current
	room.player.reset_at(Vector2(535,585))
	await frames(6)
	check(room.controller.actor_resources.health.current==hp-1,"a purchased, unmounted filter admits real gas damage")
	room.player.reset_at(Vector2(350,585))
	await frames(75)
	for id: String in ["EQ_LAMP","EQ_FILTER"]:
		check(room.equipment_transaction("equip",id,room.state.revision),"fit "+id+" at the rest point")
	check(network.sample(Vector2(375,585),["equipped_light"])>0 and network.sample(Vector2(460,585),["equipped_light"])==0,"the mounted lamp lights the near bank and the stone pillar masks the far bank")
	hp=room.controller.actor_resources.health.current
	room.player.reset_at(Vector2(535,585))
	await frames(80)
	check(room.controller.actor_resources.health.current==hp,"equipped filter protects through multiple gas ticks")
	room.player.reset_at(Vector2(775,585))
	await frames(8)
	check(room.controller.actor_resources.health.current==hp-1,"water still damages the player wearing the filter")
	await room.audio_service.shutdown()
	room.free()
	await frames(3)

func run() -> void:
	check(catalog.load_locked().ok,"load current offers")
	check(catalog.load_bindings("res://tests/content_channel_bindings.json",true).ok,"bind the ordinary shop room fixture")
	await check_environment_tools()
	var sellers := {}
	var offers: Array = catalog.table("shops").rows
	for offer: Dictionary in offers:
		if not sellers.has(offer.npc_id): sellers[offer.npc_id]=[]
		sellers[offer.npc_id].append(offer)
	for seller: String in sellers:
		var npc: Dictionary = catalog.lookup("npcs",seller).row
		await visit_seller(npc,sellers[seller])
	check(successful_sales==offers.size() and successful_sales>0,"completed every sale in the locked catalog")
	print("SHOP ACQUISITION failures=",failures," checks=",checks," offers=",offers.size()," sellers=",sellers.size())
	quit(1 if failures else 0)
