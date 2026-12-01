extends SceneTree
var catalog:=WorldContentCatalog.new()
var failures:=0
var checks:=0

class Storage extends WorldSaveService:
	var writable:=true
	var saved:={}
	var revision:=0
	func commit(candidate: Dictionary, next_revision: int)->bool:
		if not writable: return false
		saved=candidate.duplicate(true)
		revision=next_revision
		return true
	func load_profile()->Dictionary:
		return {"accepted":true,"payload":saved.duplicate(true),"revision":revision}

func check(result: bool, message: String)->void:
	checks+=1
	if not result:
		failures+=1
		printerr("FAIL ",message)

func grass_entrance_discovery() -> void:
	var room := OrdinaryRoomSession.new()
	var store := Storage.new()
	root.add_child(room)
	var doc := WorldRoomDocument.read("res://rooms/world/P02.json")
	var opened := room.open(doc,store,null,catalog)
	check(opened.is_empty(),"open the registered P02 grass approach")
	if opened.is_empty():
		var flag := "discover_p02_low_slope"
		room.player.reset_at(FixedWorldProvider.point(doc.exits.d001.spawn))
		await frames(6)
		check(not room.state.has(flag),"the lower approach preserves the secret")
		store.writable=false
		room.player.reset_at(FixedWorldProvider.point(doc.sites[flag].at))
		await frames(6)
		check(not room.state.has(flag),"an unrecorded discovery stays retryable")
		store.writable=true
		await frames(6)
		check(room.state.has(flag) and store.saved.receipts.has(flag),"the grass entrance records the locked discovery")
		await room.audio_service.shutdown()
	room.free()
	await frames(3)

func _initialize()->void: run.call_deferred()

func frames(count:int)->void:
	for i in count: await physics_frame

func enter(id: String, ids: Array, store: Storage, previous: OrdinaryRoomSession=null) -> OrdinaryRoomSession:
	if previous!=null and previous.acquisition.active: await previous.acquisition.finished
	var doc:=WorldRoomDocument.read("res://tests/content_channel_room.json")
	doc.room_id=id
	if id=="P18":
		doc.entities={"floor":doc.entities.floor,"patrol":doc.entities.patrol}
		doc.entities.patrol.properties.point=[280,366]
	else:
		doc.entities={"floor":doc.entities.floor}
		doc.erase("content_bindings")
	doc.sites={}
	if id in ["P08","P18"]:
		var world_room := WorldRoomDocument.read("res://rooms/world/%s.json" % id)
		doc.bounds = world_room.bounds
		doc.exits = world_room.exits.duplicate(true)
	if id == "P08":
		doc.zone_areas = {"P08_workshop":[40,250,320,170]}
	for key: String in ids: doc.sites[key]={"at":[160,366]}
	var room:=OrdinaryRoomSession.new()
	root.add_child(room)
	var err:=room.open(doc,store if previous==null else null,previous,catalog)
	check(err.is_empty(),"ordinary room %s opens: %s" % [id,err])
	await frames(8)
	return room

func prior_flags(room: OrdinaryRoomSession,flags: Array)->void:
	var next:=room.state.candidate()
	for flag: String in flags:
		if flag not in next.flags: next.flags.append(flag)
	check(room.state.commit(next,room.state.revision),"prepare earlier journey receipts")

func act(room: OrdinaryRoomSession,id:String)->bool:
	return room.content_sites.claim(id,room.state.revision)

func press_only_choice(panel: WorldContentMenu, detail: String) -> bool:
	var button: Button
	if panel!=null and panel.visible_panel() and panel.choices.get_child_count()==1:
		button=panel.choices.get_child(0) as Button
	check(button!=null,detail)
	if button==null: return false
	button.pressed.emit()
	return true

func verify_endings(room: OrdinaryRoomSession, store: Storage) -> OrdinaryRoomSession:
	var ordinary: Dictionary=catalog.lookup("endings","ordinary").get("row",{})
	var true_ending: Dictionary=catalog.lookup("endings","true").get("row",{})
	var harbor: Dictionary=catalog.lookup("events","core_R").get("row",{})
	var terminal: Dictionary=catalog.lookup("rewards","wr_Z08_primary").get("row",{})
	if ordinary.is_empty() or true_ending.is_empty() or harbor.is_empty() or terminal.is_empty():
		check(false,"the pinned content defines both endings, the harbor repair and the terminal")
		return room
	var earlier: Array=ordinary.requires.duplicate()
	earlier.erase(harbor.id)
	room=await enter(ordinary.target,[terminal.id],store,room)
	prior_flags(room,earlier)
	check(room.content_sites.available_endings(terminal.id).is_empty() and not room.content_sites.confirm_ending(terminal.id,ordinary.id,room.state.revision),"three cores and the final boss still cannot end the v34 journey")
	room=await enter(harbor.room,[harbor.id],store,room)
	check(not room.state.has(harbor.id) and not act(room,harbor.id),"the harbor clock requires its encounter before the player can repair it")
	prior_flags(room,harbor.requires)
	room.controller.router.request_action(&"interact")
	await frames(2)
	check(room.state.has(harbor.id) and room.state.value.receipts.has(harbor.reward_key),"repairing the harbor clock commits its fourth core and reward receipt")
	if room.content_sites.menu!=null: room.content_sites.menu.close()
	room=await enter(terminal.room,[terminal.id],store,room)
	var site:=room.content_sites
	var available:=site.available_endings(terminal.id)
	check(available.size()==1 and available[0].id==ordinary.id and not act(room,terminal.id),"the terminal offers the ordinary branch for explicit confirmation")
	site.interact_site(terminal.id)
	var panel:=site.menu
	if press_only_choice(panel,"the ending menu offers one selectable branch"):
		check(not room.state.value.receipts.has("ending:ordinary"),"choosing a branch displays a second confirmation")
		if press_only_choice(panel,"the selected ending displays one confirm button"):
			check(room.state.value.receipts.has("ending:ordinary") and panel.message.text.contains(ordinary.aftermath[0]) and room.state.value.story_hosts.ending==ordinary.id,"ending prose and aftermath follow confirmed save")
	if panel!=null: panel.close()
	var before_memory: Array=true_ending.requires.duplicate()
	before_memory.erase("clock_memory_witnessed")
	prior_flags(room,before_memory)
	check(not site.confirm_ending(terminal.id,true_ending.id,room.state.revision),"the calibrated gate alone cannot confirm the true ending")
	prior_flags(room,["clock_memory_witnessed"])
	check(site.available_endings(terminal.id).size()==2 and site.confirm_ending(terminal.id,true_ending.id,room.state.revision) and room.state.value.receipts.has("ending:ordinary") and room.state.value.receipts.has("ending:true"),"return and independently witness the true ending")
	return room

func practice_target_trial() -> void:
	var official:=WorldContentCatalog.new()
	check(official.load_locked().ok and official.load_bindings("res://config/imported_world/bindings.json").ok,"locked catalog and production bindings for the reward test")
	var room:=OrdinaryRoomSession.new()
	root.add_child(room)
	var doc:=preload("system_room_fixture.gd").flat("P18")
	doc.sites["intro_active_skill"]={"at":[350,585]}
	doc.entities.floor_tuning_dummy={"id":"floor_tuning_dummy","definition_id":"enemy.chime_target","definition_version":1,"properties":{"point":[534,585]}}
	var loaded:=room.open(doc,Storage.new(),null,official)
	check(loaded.is_empty(),"isolated reward and practice target room: "+loaded)
	if not loaded.is_empty(): room.free(); return
	await frames(6)
	var at: Vector2=room.content_sites.positions.intro_active_skill
	room.controller.router.set_move_axis(1)
	for tick in 210:
		await physics_frame
		if room.player.position.x>=at.x: break
	room.controller.router.set_move_axis(0)
	await frames(10)
	prior_flags(room,["encounter_P21_clear"])
	check(act(room,"intro_active_skill"),"walk to the bound active-skill site and take the pulse")
	if room.acquisition.active: await room.acquisition.finished
	var target: EnemyActor=room.room.enemies.floor_tuning_dummy
	var hits: Array=[]
	target.health.changed.connect(func(result: ActorResourceResult):
		if result.operation==&"damage" and result.amount_applied<0: hits.append(result.amount_applied))
	var direction:=(target.motor.global_position-room.player.global_position).normalized()
	room.controller.router.request_action(&"weapon_skill",direction)
	await frames(100)
	check(not hits.is_empty(),"P18 practice dummy takes an actual aimed pulse")
	room.free()
	await frames(3)

func verify_workbench_purses() -> void:
	var store := Storage.new()
	var room := await enter("S12",["quest37_reed_found"],store)
	check(act(room,"quest37_reed_found"),"collect the reed from its own mapped source")
	room=await enter("F10",["quest37_fiber_found"],store,room)
	check(act(room,"quest37_fiber_found"),"collect the fallen fibre")
	room=await enter("S11",["quest37_wayfarer_first_bell","quest37_wayfarer_free_tick"],store,room)
	prior_flags(room,["quest37_wayfarer_accept"])
	var before: int=room.services.ledger().gold
	store.writable=false
	check(not act(room,"quest37_wayfarer_first_bell") and room.services.ledger().gold==before and room.state.value.inventory.has("qi37_reed_heart"),"an unwritable delivery preserves both materials and currency")
	store.writable=true
	check(act(room,"quest37_wayfarer_first_bell") and not act(room,"quest37_wayfarer_first_bell") and room.services.ledger().gold==before+100 and not room.state.value.inventory.has("qi37_forest_fiber"),"repairing the meal bell consumes the materials and pays the 100-coin stage once")
	room=await enter("N19",["quest37_quartz_found"],store,room)
	check(act(room,"quest37_quartz_found") and not room.services.active("EQ_LAMP"),"retrieve the quartz without a lamp")
	room=await enter("S11",["quest37_wayfarer_first_bell","quest37_wayfarer_free_tick"],store,room)
	check(act(room,"quest37_wayfarer_free_tick") and not act(room,"quest37_wayfarer_free_tick") and room.services.ledger().gold==before+260 and not room.state.value.inventory.has("qi37_quiet_quartz"),"the later 160-coin stage persists alongside the first 100 coins")
	await room.audio_service.shutdown()
	room.free()
	await frames(3)

func run()->void:
	check(catalog.load_locked().ok,"load pinned world")
	check(catalog.load_bindings("res://tests/content_channel_bindings.json",true).ok,"use real enemy fixture binding")
	await verify_workbench_purses()
	var store:=Storage.new()
	var s:=await enter("G08",["W"],store)
	if s.controller==null: quit(1); return
	check(not s.controller.traversal.wall_enabled and not act(s,"W"),"entering G08 cannot bypass victory")
	prior_flags(s,["encounter_G07_clear"])
	store.writable=false
	check(not act(s,"W") and not s.controller.traversal.wall_enabled,"failed write leaves W inactive")
	store.writable=true
	s.controller.router.request_action(&"interact")
	await frames(2)
	check(s.state.has("W") and s.controller.traversal.wall_enabled and s.state.value.receipts.has("wr_G08_primary"),"real interaction grants W and unlocks the controller")
	check(s.acquisition.active and not s.content_sites.menu.visible_panel(),"the accepted wall-climb grant takes over the live view")
	if s.content_sites.menu.visible_panel(): s.content_sites.menu.close()
	check(not act(s,"W"),"unique W cannot repeat")
	s=await enter("T18",["H"],store,s)
	check(s.controller.traversal.wall_enabled and not act(s,"H"),"first visit restores W and preserves H gate")
	prior_flags(s,["encounter_T04_clear"])
	check(act(s,"H") and s.controller.traversal.hook_enabled,"H activates grapple")
	s=await enter("Y23",["D"],store,s)
	prior_flags(s,["encounter_Y20_clear"])
	check(act(s,"D") and s.controller.jump_ability.maximum_jumps()>=2,"D activates second jump")
	s=await enter("K12",["Q"],store,s)
	prior_flags(s,["castle_key","encounter_K11_clear"])
	check(act(s,"Q") and s.recoil_guard.owned and not s.recoil_guard.is_protecting(),"Q is owned but standing still gives no protection")
	if s.acquisition.active: await s.acquisition.finished
	var protected_once:=false
	s.controller.router.request_action(&"shoot_release",Vector2.RIGHT)
	for tick in 12:
		await physics_frame
		if s.recoil_guard.is_protecting():
			protected_once=true
			var hit:=DamageRequest.new()
			hit.kind=DamageRequest.Kind.MONSTER
			check(s.recoil_guard.protects(hit),"enemy contact is guarded")
			hit.hazard_category=&"machine_solid"
			check(not s.recoil_guard.protects(hit),"solid machine cannot be guarded")
			hit.kind=DamageRequest.Kind.ENVIRONMENT
			hit.hazard_category=&"phase_light"
			check(s.recoil_guard.protects(hit),"phase curtain is guarded")
	check(protected_once and not s.recoil_guard.is_protecting(),"Q protects real moving recoil then expires")
	s=await enter("F_IN01",["weapon_shuriken"],store,s)
	prior_flags(s,["encounter_F_IN01_clear"])
	var took:=act(s,"weapon_shuriken")
	check(took and s.controller.shoot_ability.weapon.id==&"shadow_shuriken","weapon source equips actual shuriken")
	if s.acquisition.active: await s.acquisition.finished
	check(s.select_world_weapon("gun",s.state.revision) and s.controller.shoot_ability.weapon.id==&"pulse_gun","can return to owned sidearm")
	check(not s.select_world_weapon("B",s.state.revision),"no access to unearned bomb")
	s=await enter("P08",["town_arrival","npc20_town","tp_P08"],store,s)
	check(not s.state.has("town_arrival") and not s.state.has("travel_P08"),"town story and station independent on entry")
	check(act(s,"town_arrival") and not s.state.has("town_east_wicket_open"),"talking to town resident never operates the gate")
	check(act(s,"tp_P08") and s.state.has("travel_P08"),"ringing the station requires actual local interaction")
	var cash:=s.state.candidate()
	var price: int=catalog.shop_quote("shop20_B01").price
	cash.services.gold=price+5
	check(s.state.commit(cash,s.state.revision),"fund equipment transaction")
	store.writable=false
	check(not s.content_sites.buy("npc20_town","shop20_B01",s.state.revision) and s.services.ledger().gold==price+5,"failed shop keeps currency")
	store.writable=true
	check(s.content_sites.buy("npc20_town","shop20_B01",s.state.revision) and s.services.ledger().gold==5 and s.services.ledger().owned.has("B01"),"merchant delivers owned equipment for pinned price")
	check(s.acquisition.active and s.acquisition.presentation.held_texture==EquipmentCatalog.ICONS.B01,"the shop purchase presents the actual acquired equipment")
	check(not s.content_sites.buy("npc20_town","shop20_B01",s.state.revision),"merchant never charges twice")
	s=await enter("R12",["quest22_meal_marks"],store,s)
	check(act(s,"quest22_meal_marks") and s.acquisition.active and int(s.state.value.inventory.get("qi_harbor_rubbing",0))==1,"investigation may precede quest acceptance")
	s=await enter("R_IN01",["npc.axi","wr20_equipment_P02"],store,s)
	check(not act(s,"quest22_meal_complete") and not act(s,"wr20_equipment_P02"),"cannot deliver or claim before accepting")
	check(act(s,"quest22_meal_accept") and act(s,"quest22_meal_complete") and not s.state.value.inventory.has("qi_harbor_rubbing") and not s.services.ledger().owned.has("P02") and s.services.ledger().gold==5,"delivery consumes the rubbing without gold or an automatic gift")
	s.content_sites.menu.shop("npc.axi")
	check(s.content_sites.menu.message.text.contains("任务回礼待领取") and s.content_sites.menu.message.text.contains("共鸣整流器"),"the quest giver identifies the unclaimed physical gift")
	s.content_sites.menu.close()
	check(act(s,"wr20_equipment_P02") and s.services.ledger().owned.has("P02") and not s.services.active("P02"),"separate source grants the unequipped rectifier")
	check(s.content_sites.pending_gift_names("npc.axi").is_empty(),"claiming the stable reward clears the giver’s reminder")
	s.free()
	await process_frame
	s=await enter("R_IN01",["npc.axi","wr20_equipment_P02"],store)
	check(s.services.ledger().gold==5 and s.controller.traversal.double_enabled and s.recoil_guard.owned and not act(s,"wr20_equipment_P02"),"save restores rights, receipts and balance")
	s=await enter("N08",["quest22_mine_trace"],store,s)
	check(act(s,"quest22_mine_trace") and s.state.value.inventory.has("qi_mine_notice"),"pick up the evacuation slip on the mine test floor")
	s=await enter("N_IN01",["npc.zhenshu","wr_A09_primary"],store,s)
	var capacity: int=s.state.value.inventory.get("capacity_upgrades",0)
	check(act(s,"quest22_mine_accept") and act(s,"quest22_mine_complete"),"deliver the slip to the mine worker")
	check(not s.state.value.inventory.has("qi_mine_notice") and s.services.ledger().gold==5 and s.state.value.inventory.get("capacity_upgrades",0)==capacity,"delivery leaves the capacity buckle unclaimed")
	check(s.content_sites.pending_gift_names("npc.zhenshu").size()==1 and act(s,"wr_A09_primary"),"collect the mine worker’s pending CAP06 independently")
	check(s.state.value.inventory.get("capacity_upgrades",0)==capacity+1 and not act(s,"wr_A09_primary") and s.content_sites.pending_gift_names("npc.zhenshu").is_empty(),"capacity increases once and the reminder clears")
	s=await enter("G12",["npc20_workshop"],store,s)
	var stash:=s.state.candidate()
	stash.gear_ids.carried=["TG01","TG02","TG03","TG04"]
	stash.inventory["time_gear"]=4
	check(s.state.commit(stash,s.state.revision),"earlier gear pickups carried")
	var sites:=s.content_sites
	check(not sites.exchange("npc20_workshop","exchange_EQ_GEAR01",s.state.revision),"possession alone is not delivery")
	check(sites.exchange_offers("npc20_workshop").is_empty(),"master accepts gears but offers none of the ten milestones")
	check(sites.deliver_gears("npc20_workshop",s.state.revision) and s.state.value.gear_ids.delivered.size()==4,"NPC receives exact carried identities")
	check(not sites.exchange("npc20_workshop","exchange_EQ_GEAR01",s.state.revision),"the city takes gears while the town issues the rewards")
	s=await enter("P08",["npc37_town_apprentice"],store,s)
	check(not s.content_sites.exchange("npc37_town_apprentice","exchange_EQ_GEAR01",s.state.revision),"the apprentice must arrive at the town workshop before issuing a reward")
	prior_flags(s,["smith","W"])
	sites=s.content_sites
	check(sites.exchange_offers("npc37_town_apprentice").size()==10,"all ten milestones have moved to the present town apprentice")
	check(sites.exchange("npc37_town_apprentice","exchange_EQ_GEAR01",s.state.revision) and s.services.ledger().owned.has("G01") and s.state.value.gear_ids.delivered.size()==4,"separate exchange gives accessory and preserves delivered total")
	check(s.acquisition.active and s.acquisition.presentation.held_texture==EquipmentCatalog.ICONS.G01,"the confirmed exchange presents its equipment")
	check(not sites.exchange("npc37_town_apprentice","exchange_EQ_GEAR01",s.state.revision),"exchange reward cannot duplicate")
	if s.acquisition.active: await s.acquisition.finished
	var thresholds:=s.state.candidate()
	for n in range(5,41): thresholds.gear_ids.carried.append("TG%02d"%n)
	thresholds.inventory["time_gear"]=36
	check(s.state.commit(thresholds,s.state.revision),"carry remaining gears after four earlier deliveries")
	var apprentice:="npc37_town_apprentice"
	sites.menu.shop(apprentice)
	var captions:=PackedStringArray()
	for button:Button in sites.menu.choices.get_children(): captions.append(button.text)
	for label:String in ["兑取装备容量扣　累计交付 8 枚","兑取生命碎片　累计交付 12 枚","兑取共鸣碎片　累计交付 28 枚","兑取齿轮回礼 · 终章　累计交付 40 枚"]:
		check(label in captions,"exchange menu shows player-facing reward name: "+label)
	sites.menu.close()
	check(not sites.exchange(apprentice,"exchange_EQ_GEAR03",s.state.revision),"unsubmitted gears cannot open a moved milestone")
	check(sites.deliver_gears(apprentice,s.state.revision) and s.state.value.gear_ids.delivered.size()==40,"eligible apprentice deposits exact remaining identities")
	for offer: Dictionary in sites.exchange_offers(apprentice):
		if offer.id=="exchange_EQ_GEAR01": continue
		check(sites.exchange(apprentice,offer.id,s.state.revision) and s.state.value.receipts.has(offer.reward_key),"town issues one durable reward for "+str(offer.id))
		if s.acquisition.active: await s.acquisition.finished
		check(not sites.exchange(apprentice,offer.id,s.state.revision) and s.state.value.gear_ids.delivered.size()==40,"moved reward cannot repeat or consume delivered identities "+str(offer.id))
	s=await verify_endings(s,store)
	s=await enter("P18",["intro_active_skill"],store,s)
	check(not s.controller.router.weapon_skill_available and not act(s,"intro_active_skill"),"early pulse cannot be activated before its award")
	prior_flags(s,["encounter_P21_clear"])
	check(act(s,"intro_active_skill") and int(s.state.value.inventory.get("skill_core",0))==0,"unlock pulse without consuming a shared skill core")
	if s.acquisition.active: await s.acquisition.finished
	s.touch_controls.set_enabled(true)
	s.controller.router.set_aim(&"touch",Vector2.RIGHT)
	await frames(4)
	for down: bool in [true,false]:
		var action:=InputEventScreenTouch.new()
		action.index=5
		action.position=s.touch_controls.skill_center
		action.pressed=down
		root.push_input(action,true)
		await frames(2)
	check(s.controller.shoot_ability.behavior().phase==&"intro_pulse","actual touch skill starts short charge")
	await frames(55)
	check(s.state.value.enemies.has("patrol") and s.state.value.enemies.patrol.health<=0,"released pulse kills a real enemy via normal damage and defeat commit")
	await frames(120)
	s.controller.router.request_action(&"weapon_skill",Vector2.RIGHT)
	await frames(2)
	check(s.controller.shoot_ability.behavior().phase==&"intro_pulse","pulse can recharge")
	var emissions: Array=[]
	s.controller.shoot_ability.shot_fired.connect(func(_d:Vector2,_i:int): emissions.append(true))
	s=await enter("P08",["town_arrival"],store,s)
	await frames(25)
	check(emissions.is_empty() and s.controller.shoot_ability.behavior().phase==&"idle","crossing during charge releases no projectile in either room")
	s.controller.router.request_action(&"weapon_skill",Vector2.RIGHT)
	await frames(2)
	check(s.controller.shoot_ability.behavior().phase==&"intro_pulse","acquired skill stays available after crossing")
	s.controller.die()
	check(s.controller.shoot_ability.behavior().phase==&"idle" and s.controller.shoot_ability.get_projectiles().is_empty(),"death cancels charge and clears shots")
	s.free()
	await frames(3)
	await practice_target_trial()
	await grass_entrance_discovery()
	print("WORLD CONTENT SITES failures=%d checks=%d" % [failures,checks]);quit(1 if failures else 0)
