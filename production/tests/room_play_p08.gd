extends "res://tests/plains_p08_interiors.gd"
## Stage-only persistent slots. The late-game mix and shop balance below are
## controlled fixtures. See room_play_p08_seams for the actual P07 purse.
const Stage = preload("res://game/room_play/stage/host.gd")
const RESIDENTS := ["npc.freight_worker","npc37_town_apprentice","npc37_town_trader","npc37_town_archivist"]
var profile := "town_%d_%d" % [OS.get_process_id(),Time.get_ticks_usec()]

func start_host() -> void:
	var stage := Stage.new()
	stage.start_room = "P08"
	stage.slot = profile
	host = stage
	host.room_changed.connect(rebind)
	root.add_child(host)
	slot = stage.storage.path
	await ticks(10)

func stop_host() -> void:
	if host.active: await host.active.audio_service.shutdown()
	host.free()
	await ticks(2)

func mixed_fixture() -> void:
	var s := host.active
	var sites := s.content_sites
	var latch := s.room.get_node("Latch_d008")
	var shutter := s.get_node("CourtyardShutter") as StaticBody2D
	verify(latch.wall.collision_layer==1 and shutter.collision_layer==1 and not s.state.has("town_arrival"),"closed eastern and southern paths")
	for id in RESIDENTS: verify(not sites.markers[id].visible,"absent "+id)
	for flag in ["heart_inspected","freight_worker_rescued","smith","core_T","core_R"]:
		verify(await gain(flag),"late fixture "+flag)
	verify(shutter.collision_layer==1,"inspection alone does not open the yard")
	for id in RESIDENTS:
		verify(sites.markers[id].visible==(id==RESIDENTS[0]),"service requires separate W check "+id)
	verify(await gain("W"),"late equipment eligibility")
	for id in RESIDENTS: verify(sites.markers[id].visible,"eligible "+id)
	verify(await walk(800) and await use_site("town_arrival") and shutter.collision_layer==0,"Mira and inspection together")
	verify(host.catalog.shortcut_candidate(s.state,"P08","d008").is_empty(),"no latch on town side")
	verify(await gain("town_east_wicket_open") and latch.wall.collision_layer==0,"east unlock fixture releases native wall")
	check_view()
	verify(s.checkpoint(),"save late-game fixture")
	save_review_arrival("P08")
	print("Fixture slot ",profile," flags ",s.state.value.flags)
	await stop_host()
	await start_host()
	verify(host.active.state.has("heart_inspected") and host.active.get_node("CourtyardShutter").collision_layer==0,"mixed fixture reload")
	await stop_host()
	for suffix in ["",".backup",".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+suffix))

func run() -> void:
	working_room = "P08 services"
	var blocked := Stage.new()
	blocked.start_room = "P08"
	blocked.start_edge = "d400"
	root.add_child(blocked)
	proof(blocked.active==null and blocked.last_error=="passage_requirements_unmet","fresh profile cannot appear behind the shutter")
	blocked.free()
	await start_host()
	await mixed_fixture()
	profile += "_home"
	await start_host()
	await services()
	await finish()

func reload_at(id: String, point: Vector2) -> bool:
	var old := FileAccess.get_file_as_bytes(slot)
	await stop_host()
	await start_host()
	if host.active==null:
		failures += 1
		printerr("Reload failed ",host.last_error)
		return false
	return await after_restart(id,point) and verify(not old.is_empty() and FileAccess.get_file_as_bytes(slot)==old,"read-only restart "+id)

func check_layers(study: bool, panel: Control = null) -> void:
	var stage := host as Stage
	var s := stage.active
	var view := stage.town_view
	verify(stage.geometry==study and view.study.is_visible_in_tree()==study and
		view.setting.is_visible_in_tree()!=study and not stage.plane.is_visible_in_tree(),"one town view, no geometry overlay")
	verify(s.player.is_visible_in_tree() and (not panel or panel.is_visible_in_tree()),"player and active menu remain visible")
	var current := view.study if study else view.setting
	var cast := current.get_children().filter(func(node): return node is Stage.TownView.People and node.is_visible_in_tree())
	verify(cast.size()==1 and cast[0].session==s,"one cast follows the live visit")
	if not s.interior_id.is_empty():
		var inside := s.room_dressing.get_node_or_null("InteriorElevation") as Sprite2D
		verify(inside and inside.is_visible_in_tree() and inside.texture.resource_path.ends_with(s.interior_id+"_interior.webp"),"native background "+s.interior_id)
		return
	var lift: WorldMovingPlatform = s.room.element_runtime.nodes.observation_lift
	var cars := current.get_children().filter(func(node): return "lift" in node and node.is_visible_in_tree())
	verify(cars.size()==1 and cars[0].lift==lift and lift.modulate.a==0,"one basket follows the live lift")
	for child in lift.get_children():
		if child is Node2D and child.top_level: verify(not child.is_visible_in_tree(),"no floating native rail")
	verify(not s.room.get_node("Latch_d008").arch.is_visible_in_tree() and
		not s.room.get_node("TerrainComposer").is_visible_in_tree(),"no native grille or street overlay")
	verify(cast.size()==1 and cast[0].south_open==(s.get_node("CourtyardShutter").collision_layer==0),"gatekeeper follows shutter")

func check_view(panel: Control = null) -> void:
	var stage := host as Stage
	var s := stage.active
	var before := [s.player.position,s.player.velocity,s.state.revision,s.camera.position,s.camera.zoom]
	var ledger := s.state.value.duplicate(true)
	var live_state := s.state.candidate()
	if s.interior_id.is_empty():
		var live := stage.plane._live_bodies()
		var stairs := live.filter(func(body): return body.has_meta(&"stair_flight"))
		verify(not stairs.is_empty() and live.has(s.room.get_node("Latch_d008").wall)
			and live.has(s.get_node("CourtyardShutter")) and live.has(s.room.element_runtime.nodes.observation_lift),"actual treads, gates and car")
	var initial := stage.geometry
	check_layers(initial,panel)
	for study in [not initial,initial]:
		stage.select(study)
		check_layers(study,panel)
		verify(s.state.value==ledger and s.state.candidate()==live_state and
			before==[s.player.position,s.player.velocity,s.state.revision,s.camera.position,s.camera.zoom],"view toggle preserves the running session")

func observe(label: String) -> void:
	super.observe(label)
	if label=="west_station_service": check_view(host.active.equipment_menu.panel)
	if label.begins_with("mira_shop_"): check_view(host.active.content_sites.menu.panel)

func leave(id: String) -> bool:
	check_layers(false)
	var street := FixedWorldProvider.point(host.canonical_doc.buildings[id].at)
	if not verify(await walk(DOOR.x) and await stand(DOOR.y) and await enter_or_leave(""),"leave "+id): return false
	return verify(host.active.player.position.distance_to(street)<4 and not host.active.get_meta("town_return"),"same street door, no regional return")

func services() -> void:
	var stage := host as Stage
	var s := host.active
	check_view()
	for entry in ["building/west_station/rest","building/mira_shop/inside","building/west_station/street","tp_P08"]:
		verify(stage._known_entry(host.canonical_doc,entry),"valid arrival "+entry)
	var sample := s.state.candidate()
	for entry in ["building/mira_shop/rest","town_arrival","read_sign_p08","npc20_town"]:
		sample.entry = entry
		verify(stage._check_saved_rooms(sample)=="room_entry_unknown","reject "+entry)
	sample.entry = "d007"
	sample.content_version = "stale"
	verify(stage._check_saved_rooms(sample)=="room_content_save_version_mismatch","reject old active layout")
	sample = s.state.candidate()
	sample.visited_states = {"P07":{"content_version":"stale"}}
	verify(stage._check_saved_rooms(sample)=="room_content_save_version_mismatch","reject old cached layout")
	for i in 2:
		if not verify(await walk(125) and await use_site("read_sign_p08"),"reread the sign"): return
	if not verify(not s.state.has("travel_P08") and not s.state.has("town_arrival"),"sign is not arrival or station"): return
	var funded := s.state.candidate()
	funded.services.gold = 35
	if not verify(s.state.commit(funded,s.state.revision),"shop balance fixture"): return
	stage.select(true)
	if not verify(await walk(345) and await enter_or_leave(WEST),"west door"): return
	check_layers(true)
	check_view()
	stage.select(false)
	if not await reload_at(WEST,DOOR) or not await do_rest(): return
	if not await reload_at(WEST,CHARGER) or not await leave(WEST): return
	if not await reload_at("",Vector2(345,850)) or not await street_death_after_rest(): return
	if not verify(not host.active.state.has("travel_P08") and not host.active.state.has("town_arrival"),"rest and respawn do not advance the town"): return
	if not verify(await walk(230) and await use_site("tp_P08") and host.active.state.has("travel_P08") and not host.active.state.has("town_arrival"),"bell alone"): return
	if not verify(await walk(1260) and await enter_or_leave(MIRA),"shop door"): return
	if not await reload_at(MIRA,DOOR) or not await do_shop() or not await leave(MIRA): return
	if not await reload_at("",Vector2(1260,850)): return
	s = host.active
	var receipt: Dictionary = s.state.value.receipts.wr_P08_primary.duplicate(true)
	if not verify(await walk(800) and await use_site("town_arrival") and receipt==s.state.value.receipts.wr_P08_primary,"shared single story receipt"): return
	if not verify(await walk(891) and await stand(850),"outside counter"): return
	funded = s.state.candidate()
	funded.services.gold = 500
	if not verify(s.state.commit(funded,s.state.revision),"funded sale fixture"): return
	s.state.storage.blocked = true
	verify(not s.content_sites.buy("npc20_town","shop20_EQ_LAMP",s.state.revision) and s.services.ledger().gold==500,"rejected sale")
	s.state.storage.blocked = false
	if not verify(s.content_sites.buy("npc20_town","shop20_EQ_LAMP",s.state.revision) and s.services.ledger().gold==260,"outdoor sale"): return
	if s.acquisition.active: await s.acquisition.finished
	if not verify(await walk(1260) and await enter_or_leave(MIRA) and await walk(550) and await stand(366),"inside counter"): return
	s = host.active
	verify(s.content_sites.near("npc20_town") and not s.content_sites.buy("npc20_town","shop20_EQ_LAMP",s.state.revision) and s.services.ledger().gold==260,"same item sold out inside")
	if not await leave(MIRA): return
	if not verify(await walk(735) and await stand(850),"green bridge"): return
	await descend()
	await ticks(36)
	if not verify(await walk(851) and await stand(1022) and await walk(620) and await stand(1022),"dinner bench"): return
	s = host.active
	if not verify(s.equipment_transaction("equip","EQ_LAMP",s.state.revision),"fit purchased lamp at bench"): return
	touch.interact()
	for i in 8: await process_frame
	var menu := s.equipment_menu
	if not verify(menu.panel.visible and menu.mode=="rest" and await tap_button(menu.rest),"sit at the street bench"): return
	for frame in 330:
		await physics_frame
		if not paused and (not is_instance_valid(s.rest_sequence) or not s.rest_sequence.active): break
	verify(not paused and s.state.value.rest.entry=="" and s.services.ledger().gold==260,"street rest preserves wallet")
	if await reload_at("",Vector2(620,1022)):
		verify(host.active.services.active("EQ_LAMP"),"bench equipment survives restart")
