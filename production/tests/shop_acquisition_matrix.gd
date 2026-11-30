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

func run() -> void:
	check(catalog.load_locked().ok,"load current offers")
	check(catalog.load_bindings("res://tests/content_channel_bindings.json",true).ok,"bind the ordinary shop room fixture")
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
