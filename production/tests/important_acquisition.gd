extends SceneTree
## Committed pickups use the same ceremony in the actual shell, even with a hostile alive.
var failures := 0
var shown: Array = []
var finished_frames: Array = []

class Slot extends PlayableWorldSave:
	var reject := false
	func commit(data: Dictionary, revision: int) -> bool:
		return not reject and super.commit(data,revision)

func _initialize() -> void: run.call_deferred()
func ticks(count: int) -> void:
	for frame in count: await physics_frame
func check(result: bool, description: String) -> void:
	if not result:
		failures += 1
		printerr("FAIL important pickup ",description)

func run() -> void:
	var slot := Slot.new()
	slot.configure_world("user://acquisition_test_%d.json"%OS.get_process_id(),false)
	var shell := WorldShell.new()
	shell.storage = slot
	root.add_child(shell)
	shell.request_new_game()
	var host := shell.world
	var gun: Array=[]
	host.active.acquisition.started.connect(func(kind: StringName,id: String):gun.append([kind,id]))
	check(await preload("plains_start_input.gd").take_ground_gun(host) and gun==[[&"weapon_unlock","gun"]],"the first pulse gun uses the same grant and returns to its recoil lesson")
	host.enter_room("P03","d002")
	await ticks(10)
	var room := host.active
	var source := "wr_TG02"
	var prior := room.state.candidate()
	prior.flags.append("W")
	check(room.state.commit(prior,room.state.revision) and shown.is_empty(),"prepare the eastern alcove's prior wall-climb right")
	var site := room.room_dressing as WorldRoomDressing
	var enemy: EnemyActor = room.room.enemies.ravine_floor_grub
	var gear: WorldSpriteAnimation = site.objects[source].get_child(0)
	check(gear.scale.x>1.4 and gear.is_visible_in_tree(),"the unclaimed gear uses enlarged native artwork")
	room.acquisition.started.connect(func(kind: StringName,id: String): shown.append([kind,id]))
	room.acquisition.finished.connect(func(): finished_frames.append([room.camera.zoom,room.camera.global_position]))
	room.player.reset_at(site.points[source])
	await ticks(20)
	check(room.player.is_on_floor() and shown.is_empty() and site.in_reach(source),"standing inside the collection radius leaves the gear untouched")
	slot.reject=true
	room.controller.router.request_action(&"interact")
	await ticks(4)
	check(shown.is_empty() and gear.is_visible_in_tree() and not room.state.value.receipts.has(source),"a failed write leaves the gear on its plinth and allows a retry")
	slot.reject=false
	room.controller.router.request_action(&"interact")
	await ticks(3)
	if not room.acquisition.active:
		check(false,"normal grounded input starts the gear ceremony")
	else:
		var zoom_before:=room.acquisition._zoom
		var center_before:=room.acquisition._center
		var before:=room.player.position
		var hostile:=enemy.motor.position
		var shots: Array=[]
		room.controller.shoot_ability.shot_fired.connect(func(_aim: Vector2,_packet: int):shots.append(true))
		check(shown==[[&"gear","TG02"]] and not gear.is_visible_in_tree() and slot.load_profile().payload.receipts.has(source),"receipt, ground object and a single presentation agree")
		check(not room.controller.active and paused,"gameplay is locked during the accepted reward")
		room.controller.router.set_move_axis(1)
		room.controller.router.request_action(&"shoot_release",Vector2.RIGHT)
		host.transfer("d017","P13")
		await ticks(32)
		check(not host.crossing and host.active==room and enemy.motor.position==hostile and room.player.position==before and shots.is_empty(),"a roaming enemy, a pending shot, the player and passage stay frozen")
		check(room.camera.zoom.x>zoom_before.x*1.1 and root.get_visible_rect().has_point(room.player.get_global_transform_with_canvas().origin),"the active camera zooms in without losing the player")
		shell.handle_back()
		var held:=room.acquisition.elapsed
		await ticks(30)
		check(shell.page==&"pause" and room.acquisition.elapsed==held,"opening pause holds the actual presentation clock")
		shell.handle_back()
		check(shell.page==&"play" and paused and room.acquisition.active,"returning from pause resumes only the ceremony")
		await room.acquisition.finished
		check(finished_frames==[[zoom_before,center_before]] and room.controller.active and not paused,"normal framing and the controller return together")
		await ticks(10)
		check(room.player.position.distance_to(before)<1 and shots.is_empty() and enemy.motor.position!=hostile,"hostile movement restarts without replaying input acquired during the ceremony")
		room.controller.router.request_action(&"interact")
		await ticks(4)
		check(shown.size()==1 and room.state.value.gear_ids.carried.count("TG02")==1,"repeat interaction has no second reward or ceremony")
	host.enter_room("P17","d010")
	await ticks(10)
	room=host.active
	room.acquisition.started.connect(func(kind: StringName,id: String):shown.append([kind,id]))
	var id:="wr_P17_primary"
	room.player.reset_at(room.content_sites.positions[id])
	await ticks(12)
	room.controller.router.request_action(&"interact")
	await ticks(4)
	check(room.acquisition.active and shown.back()==[&"equipment","G02"] and not room.content_sites.menu.visible_panel(),"the actual equipment pickup uses the same sequence without an extra dialogue")
	shell.handle_back()
	shell.return_title()
	check(shell.page==&"title" and not paused and shell.world==null,"save and title can tear down a suspended ceremony")
	shell.continue_game()
	await ticks(12)
	room=shell.world.active
	check(room.room.room_id=="P17" and not room.acquisition.active and room.controller.active and not paused and room.state.value.services.owned.has("G02") and "TG02" in room.state.value.gear_ids.carried,"continue restores both receipts without replay")
	await room.audio_service.shutdown()
	shell.free()
	for suffix: String in ["",".backup",".tmp"]:
		if FileAccess.file_exists(slot.path+suffix): DirAccess.remove_absolute(slot.path+suffix)
	await content_and_resources()
	print("IMPORTANT ACQUISITION failures=",failures)
	quit(1 if failures else 0)

func content_and_resources() -> void:
	var catalog:=WorldContentCatalog.new()
	check(catalog.load_locked().ok and catalog.load_bindings("res://config/imported_world/bindings.json").ok,"load the formal map for item grants")
	# These figures are not authored stages yet. Use their real reward/quest rows on a test floor.
	var cases := [
		["C06","castle_key",&"key","castle_key",["W","crypt_inscription_aligned","encounter_C06_clear"]],
		["C06","wr_C08_primary",&"attack_alloy","ATK02",["W","encounter_C06_clear"]],
		["A06","wr_A06_primary",&"skill_core","skill_core_sky",["W","H","D"]],
		["R12","quest22_meal_marks",&"quest_item","qi_harbor_rubbing",["W"]],
		["S11","wr_I11_primary",&"attack_alloy","ATK07",["quest37_wayfarer_complete"]],
		["S11","wr37_wayfarer_clock",&"exploration_tool","TOOL_WAYFARER_CLOCK",["quest37_wayfarer_free_tick"]]]
	for test: Array in cases:
		var doc:=preload("system_room_fixture.gd").flat(test[0])
		doc.sites[test[1]]={"at":doc.root.properties.start_point}
		var s:=OrdinaryRoomSession.new()
		root.add_child(s)
		check(s.open(doc,null,null,catalog).is_empty(),"open the "+str(test[0])+" reward floor")
		await ticks(5)
		var stock:=s.state.candidate()
		for flag: String in test[4]:
			if flag not in stock.flags: stock.flags.append(flag)
		check(s.state.commit(stock,s.state.revision),"prepare pre-existing rights without presenting a gift")
		var events: Array=[]
		s.acquisition.started.connect(func(kind: StringName,id: String):events.append([kind,id]))
		s.controller.router.request_action(&"interact")
		await ticks(4)
		check(events==[[test[2],test[3]]] and s.acquisition.active,"actual grounded claim presents "+str(test[3]))
		if s.acquisition.active:
			check(s.acquisition.presentation.held_texture!=null and not s.content_sites.menu.visible_panel(),"the granted item has a visible object and owns the interaction")
			await s.acquisition.finished
		if test[2]==&"exploration_tool": check(s.state.value.inventory.get(test[3])==1,"the portable clock remains in the bag")
		var revision:=s.state.revision
		check(not s.content_sites.claim(test[1],revision) and s.state.revision==revision and events.size()==1,"replay cannot present "+str(test[3]))
		await s.audio_service.shutdown()
		s.free()
	await authored_bundle()
	await physical_resources()

func authored_bundle() -> void:
	var doc:=preload("system_room_fixture.gd").flat("supply_test")
	var item_id:="courier_badge"
	var art:="res://assets/equipment/icons/G02.png"
	var action:={"id":"give_supplies","room_id":doc.room_id,"inventory_grants":{"notes":2,item_id:1}}
	doc.actions=[action]
	doc.entities.source={"id":"source","definition_id":"interaction.action","definition_version":1,"properties":{"position":doc.root.properties.start_point,"action_id":action.id,"visual":"clock_altar"}}
	check(WorldRoomDocument.view(doc).get("error")=="missing_grant_presentation:"+item_id,"unregistered goods require their own actual artwork")
	action.grant_presentation={item_id:{"title":"邮差证章","art_path":art}}
	var s:=OrdinaryRoomSession.new()
	root.add_child(s)
	var err:=s.open(doc)
	check(err.is_empty(),"open the physical multiple-item grant: "+err)
	if err!="": s.free(); return
	await ticks(10)
	var awarded: Array=[]
	var completions: Array=[]
	s.acquisition.started.connect(func(kind: StringName,id: String):
		awarded.append(id)
		if id==item_id: check(s.acquisition.presentation.held_texture!=null and s.acquisition.presentation.held_texture.resource_path==art and s.acquisition.presentation.caption.text.contains("邮差证章"),"custom reward consumes the specified title and texture")
		else: check(kind==&"inventory_item" and s.acquisition.presentation.caption.text.contains("2"),"the declared stack quantity is shown"))
	s.acquisition.finished.connect(func():completions.append(true))
	s.controller.router.request_action(&"interact")
	await ticks(7)
	check(s.acquisition.active and s.state.value.inventory.get("notes")==2 and s.state.value.inventory.get(item_id)==1,"one physical action grants its entire stack atomically")
	if s.acquisition.active: await s.acquisition.finished
	check(awarded.size()==2 and item_id in awarded and "notes" in awarded and completions.size()==1 and not paused,"all items are presented with a single return to control")
	var next:=s.state.candidate()
	next.inventory.notes=0
	next.flags.append("read_a_notice")
	next.services.gold+=20
	next.combat_energy+=1
	check(s.state.commit_grants(next,s.state.revision) and not s.acquisition.active,"flags, consumption, coins and combat recovery yield no material presentation")
	await s.audio_service.shutdown()
	s.free()

func physical_resources() -> void:
	var doc:=preload("system_room_fixture.gd").flat("resource_test")
	var kinds:=["health","time_energy","resonance"]
	for i in kinds.size():
		var id: String=kinds[i]
		doc.entities[id]={"id":id,"definition_id":"reward.resource","definition_version":1,
			"properties":{"resource_kind":id,"position":[340+220*i,585],"amount":2}}
	var s:=OrdinaryRoomSession.new()
	root.add_child(s)
	var err:=s.open(doc)
	check(err.is_empty(),"open the permanent supply pickup floor: "+err)
	if err!="": s.free(); return
	await ticks(5)
	var acquired: Array=[]
	s.acquisition.started.connect(func(kind: StringName,id: String):acquired.append([kind,id]))
	for i in kinds.size():
		var id: String=kinds[i]
		var health:=s.controller.actor_resources.health
		var stamina:=s.controller.actor_resources.stamina
		var energy:=s.controller.combat_energy
		health.restore_value(health.capacity)
		stamina.restore_value(stamina.capacity)
		energy.current=energy.capacity()
		s.player.reset_at(Vector2(340+220*i,585))
		await ticks(5)
		check(not s.acquisition.active and acquired.size()==i,"touching "+id+" with a full gauge leaves the pickup available")
		match id:
			"health":health.restore_value(health.capacity-1)
			"time_energy":stamina.restore_value(stamina.capacity-1)
			"resonance":energy.current=energy.capacity()-1
		await ticks(5)
		check(s.acquisition.active and acquired.size()==i+1 and acquired.back()==[&"resource",id],"positive "+id+" from a real collectible presents exactly once")
		if s.acquisition.active: await s.acquisition.finished
		check(s.state.value.receipts.has("pickup/resource_test/"+id),"the physical "+id+" pickup is saved")
	await s.audio_service.shutdown()
	s.free()
