extends "res://tests/plains_windkeeper.gd"
## Keep the ordinary touch driver and native battle. Only the two P10 fixtures
## supply the off-map return loadout and place the actor on the crown.
const Stage = preload("res://game/room_play/stage/host.gd")
const WON := "encounter_P22_clear"
const SPRING := "wr20_equipment_B28"
var viewed := {}
var muzzle_error := -1.0
var profile := "crest_%d_%d" % [OS.get_process_id(),Time.get_ticks_usec()]

func open_stage(id: String, edge: String, memory: Stage.Retry = null, disk := false) -> bool:
	var stage := Stage.new()
	stage.start_room = id
	stage.start_edge = edge
	stage.grapple = edge == "d595" and memory == null and not disk
	stage.storage = memory
	if disk: stage.slot = profile
	host = stage
	stage.room_changed.connect(rebind)
	root.add_child(stage)
	await ticks(10)
	if not stage.active:
		failures += 1
		printerr("FAIL stage ",id," ",stage.last_error)
		return false
	return proof(stage.last_error.is_empty() and stage.active.room.room_id == id,"stage opens "+id)

func restart() -> bool:
	var s := host.active
	var stage := host as Stage
	var memory := stage.retry_memory()
	var disk := not stage.slot.is_empty()
	var id := s.room.room_id
	var entry: String = s.state.value.entry
	var rev := s.state.revision
	var receipts := MetaSaveService.canonical_json(s.state.value.receipts)
	if not proof(disk == (memory == null),"F5 uses only the selected store"): return false
	await stop_host()
	if not await open_stage(id,entry,memory,disk): return false
	s = host.active
	return proof(s.state.revision == rev and s.state.has("H") and s.controller.traversal.hook_enabled
		and MetaSaveService.canonical_json(s.state.value.receipts) == receipts and s.controller.active,
		"read-only restart at "+id+" preserves H and every receipt")

func refused() -> bool:
	for id: String in ["P10","P22"]:
		for disk: bool in [false,true]:
			var probe := Stage.new()
			probe.start_room = id
			probe.start_edge = "d595"
			probe.wall_climb = true
			probe.double_jump = true
			probe.recoil_guard = true
			if disk:
				probe.slot = profile
				probe.grapple = true
			root.add_child(probe)
			var denied := probe.active == null and probe.last_error == "passage_requirements_unmet"
			probe.free()
			if not proof(denied and not FileAccess.file_exists(slot),id+" refuses "+("new slot" if disk else "WDQ")): return false
	# Remove H only in this disposable negative control. A stale save must
	# be refused even if a launch argument tries to supply the missing H.
	var s := host.active
	var bad := s.state.candidate()
	bad.flags.erase("H")
	if not proof(s.state.commit(bad,s.state.revision) and not s.controller.traversal.hook_enabled,"negative control"): return false
	var probe := Stage.new()
	probe.storage = (host as Stage).retry_memory()
	probe.grapple = true
	root.add_child(probe)
	var denied := probe.active == null and probe.last_error == "passage_requirements_unmet"
	probe.free()
	if not proof(denied,"loaded P22 still needs H"): return false
	s.controller.router.request_action(&"drop_through")
	await ticks(90)
	return proof(host.active == s and host.passage_attempts == 1 and not host.crossing
		and host.last_error == "passage_requirements_unmet" and s.controller.active
		and s.player.is_on_floor() and s.player.position.distance_to(Vector2(585,1620)) < 1,
		"reverse refusal restores the east deck")

func ascend() -> bool:
	touch.jump(true)
	await ticks(17)
	touch.fire(Vector2.DOWN)
	touch.jump(false)
	return proof(await cross("P22","d595") and await stand(1620)
		and host.active.controller.active and host.active.state.has("H"),"recoil to east platform")

func from_crown(disk: bool) -> bool:
	if not await open_stage("P10","d014",null,disk): return false
	# Use the same rank-one pistol and eight life fragments as the native
	# return test for combat. The bench/death probe needs only H.
	if not proof(hook_return_loadout() if disk else gain("H"),"return fixture"): return false
	host.active.player.reset_at(Vector2(490,170))
	await ticks(7)
	return await ascend()

func charge() -> bool:
	if not await walk(690) or not await stand(1620): return false
	var s := host.active
	var revision := s.state.revision
	await use_chest()
	if not proof(s.equipment_menu.rest.is_visible_in_tree(),"east bench offers rest"): return false
	touch.tap(s.equipment_menu.rest.get_global_rect().get_center())
	for frame in 550:
		await physics_frame
		if not paused and s.controller.active and s.state.revision > revision: break
	return proof(s.controller.active and not paused and s.state.revision > revision
		and s.state.value.rest.room == "P22" and FixedWorldProvider.point(s.state.value.rest.point) == Vector2(690,1620)
		and not s.encounters.front().battle_active(),"rest commits without a challenge")

func approach_bell() -> bool:
	if not await climb_court() or not await walk(408) or not await stand(1682): return false
	fight = host.active.encounters.front()
	boss = fight.boss.encounter
	return proof(fight.awaiting_challenge and not fight.battle_active() and not boss.active
		and not host.active.state.has(WON),"walk into the arena without starting a fight")

func switch_views() -> bool:
	var stage := host as Stage
	var s := stage.active
	var plane := stage.plane
	var view := stage.world_view as Stage.CrestView
	var revision := s.state.revision
	var bodies := plane._ground_bodies()
	var native := boss.motor.get_node("Presentation") as WindkeeperPressurePresentation
	var bed := boss.get_children().filter(func(n): return n is Stage.CrestView.Bed).front() as Stage.CrestView.Bed
	var state := [boss.rig_pose(),boss.health.current,fight.arena.drop_warning,fight.arena.screen_seal.collision_layer,
		bed.growth,bed.contact.enabled,bed.art.visible,s.room.hazards.duplicate()]
	var old := plane.scenery.keys()
	stage.select(true)
	var flat: bool = plane.is_visible_in_tree() and not view.finished.is_visible_in_tree() and not old.is_empty() \
		and stage.game_hud.location.self_modulate.a == 1.0 and s.content_sites.hint.get_parent().visible \
		and old.all(func(piece): return not piece.visible) and native.body.is_visible_in_tree() \
		and not view.keeper.is_visible_in_tree() and bed.art.is_visible_in_tree() == bed.art.visible
	stage.select(false)
	return proof(flat and not plane.visible and view.finished.is_visible_in_tree() and old.all(func(piece): return not piece.visible)
		and stage.game_hud.location.self_modulate.a == float(not fight.battle_active())
		and not s.content_sites.hint.get_parent().visible
		and not native.body.is_visible_in_tree() and view.keeper.is_visible_in_tree() and not bed.art.is_visible_in_tree()
		and stage.active == s and s.state.revision == revision and not bodies.is_empty() and bodies == plane._ground_bodies()
		and boss == s.encounters[0].boss.encounter and s.camera.is_current()
		and state == [boss.rig_pose(),boss.health.current,fight.arena.drop_warning,fight.arena.screen_seal.collision_layer,
			bed.growth,bed.contact.enabled,bed.art.visible,s.room.hazards],
		"F6 swaps only the summit, guardian and thorn paint at "+str(boss.mode))

func visible_duel() -> bool:
	if not super.visible_duel(): return false
	# At the next physics boundary both samples still belong to the last draw.
	var mask := host.game_hud.map_card.material as ShaderMaterial
	if mask:
		var anchor := host.active.player.get_node("CourierVisual") as CourierVisual
		var point := anchor.get_canvas_transform() * anchor.visible_muzzle_position()
		muzzle_error = maxf(muzzle_error,point.distance_to(mask.get_shader_parameter("muzzle")))
	var key := str(boss.stage_phase)
	if boss.thorns_ready():
		key = "warning" if host.active.room.hazards.is_empty() else "live"
	if boss.stage_phase == 3 and not viewed.has("3"): key = "3"
	if not viewed.has(key):
		viewed[key] = true
		return switch_views()
	return true

func quiet_views(claimed: bool) -> bool:
	var stage := host as Stage
	var s := stage.active
	var view := stage.world_view as Stage.CrestView
	var marker: Node2D = s.content_sites.markers[SPRING]
	var revision := s.state.revision
	for geometry in [true,false]:
		stage.select(geometry)
		if not proof(view.keeper == null and view.finished.is_visible_in_tree() != geometry
			and stage.plane.is_visible_in_tree() == geometry and s.encounters[0].boss == null
			and stage.game_hud.location.self_modulate.a == 1.0
			and s.content_sites.hint.get_parent().visible == (geometry or not claimed)
			and marker.is_visible_in_tree() != claimed and s.state.revision == revision,
			"F6 after victory keeps the quiet court and single spring"): return false
	return true

func accept() -> bool:
	await use_chest()
	if not proof(fight.arena.drop_warning > 0 and not fight.arena.sealed,"unsealed warning"): return false
	if not switch_views(): return false
	for frame in 240:
		await physics_frame
		if boss.active: break
	return proof(boss.active and fight.arena.sealed and fight.arena.screen_seal.collision_layer == 1
		and not fight.arena.entry_gate.active and not fight.arena.exit_gate.active,"sealed challenge") and switch_views()

func bench_trial() -> bool:
	if not await from_crown(false) or not await charge() or not await charge(): return false
	if not await restart(): return false
	if not proof(not FileAccess.file_exists(slot)
		and host.active.player.position.distance_to(Vector2(690,1620)) < 2,"reload twice-used bench in memory"): return false
	if not await approach_bell(): return false
	if not await walk(114) or not await jump(114,1610): return false
	await ticks(2)
	var sites := host.active.content_sites
	var stage := host as Stage
	for geometry in [false,true,false]:
		stage.select(geometry)
		if not proof(sites.near(SPRING) and not sites.eligible(sites.rows[SPRING].data)
			and sites.hint.visible and sites.hint.is_visible_in_tree() == geometry
			and sites.markers[SPRING].is_visible_in_tree() and host.game_hud.location.self_modulate.a == 1.0,
			"locked spring keeps its marker and original study hint"): return false
	if not await walk(408) or not await stand(1682): return false
	await use_chest()
	if not proof(fight.arena.drop_warning > 0 and not boss.active and host.game_hud.location.self_modulate.a == 0.0,
		"withdraw during the warning"): return false
	if not proof(await side("P10","d595",1) and await stand(170)
		and host.game_hud.location.self_modulate.a == 1.0 and not host.active.state.has(WON),
		"escape through the open floor and restore mill label"): return false
	if not await restart() or not await ascend() or not await approach_bell() or not await accept(): return false
	var s := host.active
	var cycle: int = s.state.value.cycle
	for frame in 8000:
		await physics_frame
		if host.active != s and not host.crossing: break
		if host.active == s and s.controller.active: touch.move(signf(boss.motor.position.x-s.player.position.x))
	touch.move(0)
	s = host.active
	return proof(not host.crossing and s.room.room_id == "P22" and int(s.state.value.cycle) == cycle+1
		and s.controller.active and s.player.position.distance_to(Vector2(690,1620)) < 6
		and not s.state.has(WON) and not s.services.ledger().owned.has("B28") and host.game_hud.location.self_modulate.a == 1.0
		and not s.encounters[0].battle_active() and not s.encounters[0].boss.engaged,"death returns to the quiet bench")

func clear_court() -> bool:
	if not await from_crown(true) or not await charge() or not await charge(): return false
	var old := FileAccess.get_file_as_bytes(slot)
	if not await restart(): return false
	var s := host.active
	var gold: int = s.services.ledger().gold
	if not proof(not old.is_empty() and FileAccess.get_file_as_bytes(slot) == old
		and s.controller.actor_resources.health.current == 7 and s.state.value.inventory.attack_rank == 1,"reload charged rank-one return"): return false
	if not await approach_bell() or not await accept(): return false
	if not proof(await battle() and took_perch and viewed.has("warning") and viewed.has("live") and viewed.has("3"),
		"touch combat spans thorn warning and live floor"): return false
	if not proof(muzzle_error >= 0.0 and muzzle_error < .05,"touch map tracks the same-frame muzzle, max error %f" % muzzle_error): return false
	if not switch_views(): return false
	old = FileAccess.get_file_as_bytes(slot)
	s.state.storage.blocked = true
	for frame in 300:
		await physics_frame
		if fight.victory_retry > 0: break
	var held := fight.victory_retry > 0 and not s.state.has(WON) and not fight.arena.cleared and fight.arena.screen_seal.collision_layer == 1
	s.state.storage.blocked = false
	if not proof(held and FileAccess.get_file_as_bytes(slot) == old and not s.content_sites.hint.get_parent().visible
		and host.game_hud.location.self_modulate.a == 0.0,"failed victory write keeps hatch and spring locked"): return false
	for frame in 150:
		await physics_frame
		if fight.arena.cleared: break
	return proof(fight.arena.cleared and s.state.has(WON) and s.state.value.receipts.has(WON)
		and s.content_sites.hint.get_parent().visible and host.game_hud.location.self_modulate.a == 1.0
		and s.services.ledger().gold == gold and not s.state.value.receipts.has("income:enc_P22")
		and s.room.hazards.is_empty() and not s.services.ledger().owned.has("B28")
		and not s.state.value.receipts.has(SPRING),"zero-coin victory leaves the spring unclaimed")

func collect() -> bool:
	if not await walk(770) or not await stand(1682): return false
	if not proof(await side("P10","d595",-1) and await stand(170),"leave before collection"): return false
	if not await restart() or not await ascend(): return false
	var s := host.active
	if not proof(s.encounters[0].boss == null and s.encounters[0].arena.cleared and not s.state.value.receipts.has(SPRING),
			"unclaimed return without a second battle"): return false
	if not quiet_views(false): return false
	if not await climb_court() or not await walk(114) or not await jump(114,1610): return false
	await ticks(2)
	if not proof(s.content_sites.hint.is_visible_in_tree() and s.content_sites.eligible(s.content_sites.rows[SPRING].data),
		"won return offers the original spring prompt"): return false
	var old := FileAccess.get_file_as_bytes(slot)
	s.state.storage.blocked = true
	await use_chest()
	s.state.storage.blocked = false
	var menu := s.content_sites.menu
	if not proof(s.state.error == "write_blocked" and s.content_sites.near(SPRING) and menu.visible_panel()
		and FileAccess.get_file_as_bytes(slot) == old
		and not s.services.ledger().owned.has("B28") and not s.state.value.receipts.has(SPRING),"failed pickup leaves the spring"): return false
	touch.tap(menu.dismiss.get_global_rect().get_center())
	await ticks(8)
	await use_chest()
	if not proof(s.acquisition.active and paused,"native spring presentation"): return false
	if not quiet_views(true): return false
	await s.acquisition.finished
	if not proof(s.state.value.receipts.has(SPRING) and not s.services.active("B28")
		and int(s.services.ledger().owned.get("B28",0)) == 1,"one deliberate B28 pickup"): return false
	if not await descend_court() or not await side("P10","d595",1) or not await stand(170): return false
	if not await ascend() or not await restart(): return false
	s = host.active
	return quiet_views(true) and proof(s.encounters[0].boss == null and s.state.has(WON) and s.state.value.receipts.has(SPRING)
		and not s.services.active("B28") and int(s.services.ledger().owned.get("B28",0)) == 1
		and not s.content_sites.markers[SPRING].visible,"F5 after round trip preserves a single unequipped spring")

func run() -> void:
	seed(86)
	working_room = "P22"
	slot = "user://plains_m13_%s.json"%profile
	if not await open_stage("P22","d595"): await finish(); return
	var ok := await refused()
	if ok:
		await stop_host()
		ok = await bench_trial()
	if ok:
		await stop_host()
		physics_frame.connect(observe_frame)
		ok = await clear_court() and await collect() and whole_room_frames > 0 and whole_room_held
		physics_frame.disconnect(observe_frame)
	if host.active:
		proof(ok,"complete stage route and whole-room camera")
		for frame in 600:
			if not host.crossing: break
			await physics_frame
	await finish()
