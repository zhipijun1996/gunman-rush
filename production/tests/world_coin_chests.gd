extends SceneTree
## Exercise the shipped crate in a real room, including an old directly paid purse.
const CHEST := "interaction.coin_chest"
const MONEY := "coin20_P16"
const SOURCE := "income:"+MONEY
const Slot = preload("res://tests/p01_loft_chest.gd").Storage
var catalog:=WorldContentCatalog.new()
var checks:=0
var failures:=0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> bool:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL coin chest ",label)
	return ok

func frames(n: int) -> void:
	for _frame in n: await physics_frame

func enter(doc: Dictionary, slot: WorldSaveService, entry: String="d009") -> OrdinaryRoomSession:
	var session:=OrdinaryRoomSession.new()
	root.add_child(session)
	var error:=session.open(doc,slot,null,catalog,entry)
	if not check(error.is_empty(),"open "+str(doc.room_id)+" "+error):
		session.free()
		return null
	await frames(5)
	return session

func leave(session: OrdinaryRoomSession) -> void:
	await session.audio_service.shutdown()
	session.free()
	await frames(2)

func fan_from_mouth(chest: WorldCoinChest, drops: Dictionary) -> bool:
	if drops.is_empty(): return false
	var mouth: Vector2=chest.position+chest.chest_sprite.coin_mouth()
	for coin: Dictionary in drops.values():
		if not FixedWorldProvider.point(coin.position).is_equal_approx(mouth): return false
	return true

func dawn_poses() -> void:
	const sheet := preload("res://assets/objects/chests/coin_chest_dawn.png")
	const amounts := [5,20,40]
	const ages := [0.0,.025,.065,.115,.166,.215,.26]
	const foot := Vector2(101,118)
	check(sheet.get_size()==Vector2(560,240),"seven poses in three rows")
	for row in amounts.size():
		var sprite:=WorldCoinChest.Art.new()
		var tier:=WorldCoinChest.tier(amounts[row])
		sprite.configure(tier,foot)
		check(sprite.texture==sheet and sprite.region_enabled and not sprite.centered,"dawn sheet for "+tier)
		var elapsed:=0.0
		for frame in ages.size():
			if frame==1: sprite.play_open()
			if frame>0:
				sprite._process(ages[frame]-elapsed)
				elapsed=ages[frame]
			check(sprite.region_rect==Rect2(frame*80,row*80,80,80) and sprite.position==foot and sprite.offset==Vector2(-40,-76),"%s grounded frame %d"%[tier,frame])
		sprite._process(1.0)
		var opened:=Rect2(480,row*80,80,80)
		check(not sprite.is_processing() and sprite.region_rect==opened,"settled lid for "+tier)
		sprite.set_open(false)
		sprite.set_open(true)
		check(not sprite.is_processing() and sprite.region_rect==opened,"restored open lid for "+tier)
		sprite.free()

func authored_sources() -> void:
	for region: String in WorldElementCatalog.catalog().mechanism_regions:
		check(CHEST in WorldElementCatalog.mechanism_palette(region).common,"placeable through the common editor palette in "+region)
	for value: int in [1,9,10,39,40,200]:
		var tier:=WorldCoinChest.tier(value)
		check(tier==(&"small" if value<10 else &"large" if value>=40 else &"medium"),"art tier for "+str(value))
	var doc:=WorldRoomDocument.read("res://rooms/world/P16.json")
	var duplicate:=doc.duplicate(true)
	duplicate.sites[MONEY]={"at":[243,285]}
	check(not WorldContentRoomBridge.prepare(duplicate,catalog).ok,"a paired legacy site cannot duplicate its canonical chest")
	var wrong:=doc.duplicate(true)
	wrong.entities[MONEY].properties.cache_id="scatter22_P17"
	check(not WorldContentRoomBridge.prepare(wrong,catalog).ok,"a cache from a different room cannot be issued")
	var new_cache:=doc.duplicate(true)
	var old:Dictionary=new_cache.entities[MONEY]
	new_cache.sites[MONEY]={"at":old.properties.position}
	new_cache.entities.erase(MONEY)
	var legacy:=await enter(new_cache,Slot.new())
	if legacy:
		check(legacy.room.physical_action(MONEY) is WorldCoinChest,"legacy site coordinates use the common mechanism")
		await leave(legacy)
	var standalone:=doc.duplicate(true)
	standalone.entities[MONEY].properties={"position":old.properties.position,"amount":17}
	var session:=await enter(standalone,Slot.new())
	if session:
		var local:=session.room.physical_action(MONEY) as WorldCoinChest
		session.player.reset_at(local.position)
		await frames(4)
		check(local.open_chest(session.state.revision),"place an independently priced chest with no map row or extra action")
		var total:=0
		for unit: Dictionary in session.services.ledger().drops.values(): total+=int(unit.amount)
		check(total==17,"the local medium chest issues the configured value")
		check(fan_from_mouth(local,session.services.ledger().drops),"the medium fan starts at the drawn open rim")
		await leave(session)

func old_purse_and_pending_coins() -> void:
	var doc:=WorldRoomDocument.read("res://rooms/world/P16.json")
	var slot:=Slot.new()
	var session:=await enter(doc,slot)
	if not session: return
	var receipt:=session.services.earned_candidate(session.state.candidate(),MONEY,40)
	check(session.state.commit(receipt,session.state.revision),"record the former directly-paid purse")
	await leave(session)
	session=await enter(doc,slot)
	if not session: return
	var chest:=session.room.physical_action(MONEY) as WorldCoinChest
	session.player.reset_at(chest.position)
	await frames(4)
	check(chest.opened() and not chest.open_chest(session.state.revision) and session.services.ledger().gold==40 and session.services.ledger().drops.is_empty(),"a previously paid purse becomes an open chest without new drops")
	await leave(session)
	slot=Slot.new()
	session=await enter(doc,slot)
	if not session: return
	chest=session.room.physical_action(MONEY)
	session.player.reset_at(chest.position)
	await frames(4)
	var revision:=session.state.revision
	slot.writable=false
	check(not chest.open_chest(revision) and not chest.opened() and session.services.ledger().drops.is_empty(),"failed write preserves a closed chest and an empty drop ledger")
	slot.writable=true
	check(chest.open_chest(revision) and not chest.open_chest(revision),"one valid opening rejects a stale second attempt")
	var ledger:=session.services.ledger()
	var ids: Array=ledger.drops.keys()
	var total:=0
	for unit: Dictionary in ledger.drops.values(): total+=int(unit.amount)
	check(fan_from_mouth(chest,ledger.drops),"the large fan starts at the drawn open rim")
	check(total==40 and ledger.gold==0 and ids.size()>5 and session.state.value.receipts.has(SOURCE),"large fan holds forty physical coins' worth before wallet credit")
	session.player.reset_at(session.room.start_point)
	await leave(session)
	session=await enter(doc,slot)
	if not session: return
	chest=session.room.physical_action(MONEY)
	var restored_ids: Array=session.services.ledger().drops.keys()
	ids.sort()
	restored_ids.sort()
	check(chest.opened() and restored_ids==ids and session.services.ledger().gold==0,"reload restores the same unit IDs from the open chest")
	await leave(session)

func mill_lids_clear_the_roof() -> void:
	var session:=await enter(WorldRoomDocument.read("res://rooms/world/P06.json"),Slot.new(),"d005")
	if not session: return
	var art:=WorldCoinChest.Art
	for id: String in ["coin20_P06","scatter22_P06"]:
		var chest:=session.room.physical_action(id) as WorldCoinChest
		if not check(chest!=null,"locate the mill chest "+id): continue
		var image: Image=chest.chest_sprite.texture.get_image()
		var foot: Vector2=chest.chest_sprite.global_position
		var row: int=art.ROWS[chest.tier(chest.amount)]
		var strikes:=0
		for x in int(art.CELL.x):
			var top:=int(art.CELL.y)
			for frame in art.LAST_FRAME+1:
				for y in top:
					if image.get_pixel(frame*int(art.CELL.x)+x,row*int(art.CELL.y)+y).a>.45:
						top=y
						break
			if top>=art.PIVOT.y-4: continue
			var edge:=foot+Vector2(x+.5,top+.5)-art.PIVOT
			var start:=Vector2(edge.x,foot.y-4)
			var ray:=PhysicsRayQueryParameters2D.create(start,edge,1,[session.player.get_rid()])
			if not session.get_world_2d().direct_space_state.intersect_ray(ray).is_empty(): strikes+=1
		check(strikes==0,"all seven real lid silhouettes fit below the mill roof at "+id)
	await leave(session)

func run() -> void:
	var ready:=catalog.load_locked()
	if ready.ok: ready=catalog.load_bindings("res://config/imported_world/bindings.json")
	if check(ready.ok,"load the production content catalog"):
		dawn_poses()
		await authored_sources()
		await old_purse_and_pending_coins()
		await mill_lids_clear_the_roof()
	print("WORLD COIN CHESTS failures=",failures," checks=",checks)
	quit(1 if failures else 0)
