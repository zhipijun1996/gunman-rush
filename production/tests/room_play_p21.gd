extends "res://tests/room_play_p08.gd"
## Real stage slot. Touch from the street, existing controller replay for
## the tower ascent, touch again for the inspection, cellar and entire fight.
const Replay = preload("res://game/room_play/replay.gd")
const Study = preload("res://game/room_play/views/p21.gd")
const Belfry = preload("res://game/room_play/views/belfry_dawn/room.gd")
const WON := "encounter_P21_clear"
const INCOME := "income:enc_P21"

func run() -> void:
	seed(86)
	working_room = "P21"
	var both := await hold_perch(true) and await hold_perch(false)
	await start_host()
	var ok := both and await street() and await tower_trip() and await cellar_trip()
	if ok:
		save_review_arrival("P21")
		ok = proof(await use_vertical_door("P08","d400") and await stand(1659),"reverse d400 landing") \
			and proof(await use_vertical_door("P21","d400") and await stand(187),"re-enter before combat") \
			and await defeat_and_retry() and await victory() and await revisit()
	proof(ok,"complete stage route")
	await finish()

func street() -> bool:
	if not proof(host.active.get_node("CourtyardShutter").collision_layer == 1,"fresh shutter"): return false
	if not await walk(345) or not await enter_or_leave(WEST) or not await walk(CHARGER.x): return false
	touch.interact()
	for i in 8: await process_frame
	if not await tap_button(host.active.equipment_menu.rest): return false
	await ticks(250)
	if not proof(host.active.state.value.rest.entry == "building/west_station/rest","west charger"): return false
	if not await walk(DOOR.x) or not await enter_or_leave(""): return false
	if not await walk(800) or not await use_site("town_arrival"): return false
	return proof(host.active.state.has("town_arrival") and host.active.get_node("CourtyardShutter").collision_layer == 1,"Mira alone leaves d400 closed")

func tower_trip() -> bool:
	if not await walk(1005) or not await jump(1005,782) or not await use_observation_lift(): return false
	if not proof(await use_vertical_door("P12","d016") and await stand(2226),"ascend to P12"): return false
	if not await walk(1126): return false
	var replay := Replay.new()
	var file := ProjectSettings.globalize_path("res://")+"../tools/room_play/p12/first.keys"
	if replay.setup(file,""): return false
	replay.commands.pop_back() # Stop in Z01, before the return interaction.
	while replay.segment < replay.commands.size()-1 or replay.remaining > 0:
		replay.drive(host.active.controller.router,host.active.controller.active)
		await physics_frame
	if not proof(host.active.room.room_id == "Z01" and not host.active.state.has("heart_inspected"),"tower reception"): return false
	if not await walk(640) or not await use_site("heart_inspected"): return false
	if not proof(host.active.state.has("heart_inspected"),"inspect axle"): return false
	if not await walk(170): return false
	await use_chest()
	if not await cross("P12","d246") or not await stand(1722): return false
	if not await walk(1160) or not await stand(2226): return false
	if not await walk(980) or not await cross("P08","d016") or not await stand(54): return false
	return proof(host.active.get_node("CourtyardShutter").collision_layer == 0 and await leave_north_apron(),"return with inspection")

func cellar_trip() -> bool:
	if not await walk(735) or not await stand(850): return false
	await descend()
	await ticks(36)
	if not await walk(1000) or not await stand(1128): return false
	await descend()
	await ticks(30)
	for at: Vector2 in [Vector2(1104,1267),Vector2(918,1448),Vector2(1084,1659)]:
		if not proof(await walk(at.x) and await stand(at.y),"cellar landing "+str(at)): return false
	return proof(await use_vertical_door("P21","d400") and await stand(187),"d400 landing")

func enter_yard() -> bool:
	return await walk(869) and await stand(325) and await walk(959) and await stand(557)

func decks_match(battle: bool) -> bool:
	var rig := host.active.get_node("YardRig") as Stage.Yard.YardRig
	if rig.decks.size() != 4 or rig.folded != battle: return false
	for i in 4:
		var body := rig.decks[i]
		if body.collision_layer != (0 if battle and i < 2 else 1): return false
		var shape := body.get_node("CollisionShape2D") as CollisionShape2D
		var rect := shape.global_transform * shape.shape.get_rect()
		if not shape.one_way_collision or shape.disabled: return false
		if rect != body.get_meta(&"world_ground"): return false
		if battle and i >= 2:
			if rect != (Rect2(752,491,96,12) if i == 2 else Rect2(1152,479,96,12)): return false
		elif rect != rig.open[i]: return false
	return true

func switch_yard(label: String) -> bool:
	var stage := host as Stage
	var s := stage.active
	var fight := s.encounters[0]
	var view := stage.world_view as Stage.YardView
	var study := view.study as Study
	var dawn := view.finished as Belfry
	var saved := s.state.value.duplicate(true)
	var before := [s.state.revision,s.player.position,s.player.velocity,fight.hint.visible,
		fight.arena.screen_seal.collision_layer,study.rig.decks.duplicate(),study.echo,dawn.resonance.echo]
	var original := stage.geometry
	var intact := true
	for grey in [not original,original]:
		stage.select(grey)
		intact = intact and study.is_visible_in_tree() == grey and dawn.is_visible_in_tree() != grey \
			and view.patrol.is_visible_in_tree() != grey and not stage.plane.is_visible_in_tree() \
			and study.confirmed == s.state.has(WON) and dawn.resonance.confirmed == study.confirmed \
			and dawn.gallery.rig == study.rig and dawn.sealed == study.rig.folded and decks_match(study.rig.folded)
		if fight.hint.visible:
			var text := fight.hint.get_global_transform_with_canvas() * Rect2(Vector2.ZERO,fight.hint.size)
			var controls := s.touch_controls
			if grey: intact = intact and fight.hint.global_position == fight.position + Vector2(-125,-68)
			elif controls.enabled: intact = intact and text.end.y < controls.right_center.y - controls.radius
		if fight.boss:
			var native := study.boss.motor.get_node("Presentation") as BellstriderPresentation
			intact = intact and native.body.is_visible_in_tree() == grey and study.boss == view.patrol.boss
			for bone: Bone2D in study.bone_layers:
				intact = intact and bone.z_index == study.bone_layers[bone] + (-9 if grey else 0)
			if fight.arena.cleared and study.clearing >= .95:
				intact = intact and is_equal_approx(fight.boss.modulate.a,float(not grey))
			for piece in fight.boss.get_children():
				if piece is BossProjectile or piece is PlainsBossEffects:
					intact = intact and piece.visible == grey
		else:
			intact = intact and not view.patrol.boss and not view.patrol.pose.is_empty() \
				and not view.patrol.cues.visible and not view.patrol.is_physics_processing()
	return proof(intact and saved == s.state.value and before == [s.state.revision,s.player.position,
		s.player.velocity,fight.hint.visible,fight.arena.screen_seal.collision_layer,study.rig.decks,
		study.echo,dawn.resonance.echo],"same visit through F6 at "+label)

# Two independent direct starts. Walk underneath and jump through the actual
# one-way shape after the gates seat, then leave both sticks untouched.
func hold_perch(west: bool) -> bool:
	var stage := Stage.new()
	stage.start_room = "P21"
	host = stage
	host.room_changed.connect(rebind)
	root.add_child(host)
	await ticks(10)
	var at := Vector2(800,473) if west else Vector2(1220,461)
	var s := host.active
	var boss := s.encounters[0].boss.encounter as BellstriderEncounter
	var started := decks_match(false) and await enter_yard()
	await ticks(140)
	var reached := started and decks_match(true) and await walk(at.x) and await jump(at.x,at.y)
	var hp := s.controller.actor_resources.health.current
	var locked := false
	var hit := false
	var switched := false
	if reached:
		for frame in 420:
			await physics_frame
			if boss.mode == &"lob_lock" and (at+Vector2.DOWN*18).distance_to(boss.locked_point)<5:
				locked = true
			if locked and not switched and boss.mode == &"lob":
				switched = switch_yard("bell in flight above "+str(at))
				if not switched: break
			if s.controller.actor_resources.health.current < hp:
				hit = locked and boss.mode == &"lob" and decks_match(true)
				print("P21 hold ",at," lock ",boss.locked_point," health ",hp," -> ",s.controller.actor_resources.health.current)
				break
	var ok := proof(reached and switched and hit,"short deck "+str(at)+" receives a real locked bell")
	await stop_host()
	return ok

func defeat_and_retry() -> bool:
	var s := host.active
	var gold: int = s.services.ledger().gold
	var cycle := int(s.state.value.cycle)
	if not await enter_yard(): return false
	for frame in 3600:
		await physics_frame
		if host.active != s and not host.crossing: break
	if not proof(at_house(WEST) and await stand(CHARGER.y) and host.active.state.value.cycle == cycle+1 and host.active.services.ledger().gold == gold,"death returns to west station"): return false
	if not await walk(DOOR.x) or not await enter_or_leave("") or not await cellar_trip(): return false
	var fight := host.active.encounters[0]
	return proof(fight.boss != null and not fight.arena.started and not host.active.state.has(WON)
		and fight.boss.encounter.health.current == 200 and decks_match(false),"fresh attempt")

func victory() -> bool:
	var s := host.active
	var fight := s.encounters[0]
	var boss := fight.boss.encounter as BellstriderEncounter
	var overlay := (host as Stage).world_view as Stage.YardView
	var heal := s.touch_controls.healing_button
	var original_touch := s.touch_controls.material
	var covered := false
	var wallet: int = s.services.ledger().gold
	if not await enter_yard(): return false
	var warned := false
	var sealed := false
	var phase_two := false
	var stable := true
	# Stay on the ground for aimed shots, jump into an approaching charge
	# and move clear of the lock during flight. No changes to the controller.
	var hold_until := -1
	var boost_at := -1
	var fire_at := 0
	var patrol := overlay.patrol
	var first_hit := false
	for frame in 3900:
		await physics_frame
		if host.active != s or s.controller.actor_resources.health.terminal: return false
		# Read the completed physics step before switching views can refresh the pose.
		if not first_hit and boss._accepted_hits > 0:
			first_hit = true
			var bell_at := patrol.to_global(patrol.pose.bell_transform.origin)
			if not proof(is_equal_approx(patrol.pose.bell_flash,1.0) and bell_at.distance_to(boss._core.global_position) < .01,
				"first hit flashes at BellCore on the same tick"): return false
		if boss.health.terminal and not proof(patrol.state.terminal and patrol.pose.mode == &"dead"
			and not patrol.vulnerable,"fatal hit ends vulnerability on the same tick"): return false
		stable = stable and is_equal_approx(s.camera.zoom.x,1.6) and s.camera.get_screen_center_position().distance_to(Vector2(1000,350)) < .01
		stable = stable and decks_match(fight.arena.sealed and not fight.arena.cleared)
		warned = warned or fight.arena.drop_warning > 0
		sealed = sealed or fight.arena.screen_seal.collision_layer == 1
		phase_two = phase_two or boss.stage_phase == 2
		if s.touch_controls.material == overlay.labels.reveal:
			var center := boss.motor.get_global_transform_with_canvas() * boss.core_offset()
			var revealed: Vector2 = overlay.labels.reveal.get_shader_parameter("bell")
			stable = stable and center.distance_to(revealed) < .01 and s.touch_controls.healing_button == heal
			if not covered and heal.has_point(center) and not s.focus_heal.available():
				# The inactive button still owns its finger where the bell shows through.
				touch.finger(touch.USE,center,true)
				if not switch_yard("west bell behind healing control"): return false
				covered = s.touch_controls._captures.get(touch.USE) == &"heal" and s.touch_controls.material == overlay.labels.reveal
				touch.lift(touch.USE)
				if not proof(covered,"same heal contact after switching"): return false
		if boss.health.terminal: break
		var gap := boss.motor.position.x - s.player.position.x
		var side := signf(-gap)
		if boss.motor.position.x + side * 195 < 645 or boss.motor.position.x + side * 195 > 1355: side = -side
		var dx := clampf(boss.motor.position.x + side * 195,645,1355) - s.player.position.x
		var roll := boss.mode == &"roll" and gap * boss.direction < 0
		if roll: dx = gap
		touch.move(signf(dx) if absf(dx)>12 else 0.0)
		if not boss.accepts_combat_damage(): continue
		if frame == hold_until: touch.jump(false)
		if frame == boost_at:
			touch.fire(Vector2.DOWN)
			fire_at = frame + 26
		if not s.player.is_on_floor(): continue
		var evade := roll and absf(gap)<255
		if boss.mode == &"lob" and boss.clock < .51 and absf(boss.locked_point.x-s.player.position.x)<105: evade = true
		for shot: BossProjectile in boss._projectiles:
			if is_instance_valid(shot) and shot is BellstriderRingProjectile and not shot.spent and absf(shot.global_position.x-s.player.position.x)<85:
				evade = true
		if evade:
			touch.jump(true)
			hold_until = frame + 17
			if roll: boost_at = frame + 9
		elif boss.mode in [&"roll_warning",&"combo_warning"] and boss.clock<.4:
			continue # Keep a recoil shot for the high bell.
		elif frame >= fire_at and absf(gap)<350 and not roll:
			var bell := boss.motor.to_global(boss.core_offset())
			var muzzle := (s.player.get_node("CourierVisual") as CourierVisual).muzzle_position(s.player.position.direction_to(bell))
			touch.fire(muzzle.direction_to(bell))
			fire_at = frame + 26
	touch.move(0)
	touch.jump(false)
	if not proof(stable and warned and sealed and phase_two and boss.health.terminal,"single screen and both phases"): return false
	print("P21 hits ",boss._accepted_hits," total ",boss._accepted_damage," health ",s.controller.actor_resources.health.current)
	if not proof(boss._accepted_hits == 40 and boss._accepted_damage == 200
		and boss.health.capacity == 200 and not s.state.has(WON),"40 upper bell hits before settlement"): return false
	if not proof(covered and s.touch_controls.material == original_touch,"healing paint restored at shutdown"): return false
	if not switch_yard("final hit"): return false
	var original := load("res://resources/bosses/bellstrider.tres") as BellstriderDefinition
	if not proof(original.health_definition.max_health == 40 and original != boss.definition,"shared campaign unchanged"): return false
	await ticks(145)
	if not proof(decks_match(false) and fight.arena.cleared and not s.state.has(WON) and s.services.ledger().gold == wallet,"release before confirmation"): return false
	if not switch_yard("released wreck"): return false
	if await side("P18","d401",1) or not proof(host.last_error == "passage_requirements_unmet" and host.active == s,"d401 refused before confirmation"): return false
	touch.move(0)
	if not await walk(fight.position.x) or not await stand(557): return false
	var old := FileAccess.get_file_as_bytes(slot)
	host.storage.blocked = true
	touch.interact()
	await ticks(12)
	host.storage.blocked = false
	if not proof(s.state.error == "write_blocked" and not s.state.has(WON) and not s.state.value.receipts.has(INCOME) and s.services.ledger().gold == wallet and FileAccess.get_file_as_bytes(slot)==old,"failed purse is atomic"): return false
	if not proof(fight.hint.is_visible_in_tree(),"offer remains visible after refused write") or not switch_yard("blocked receipt"): return false
	touch.interact()
	await ticks(30)
	if not proof(s.state.has(WON) and s.state.value.receipts.has(INCOME) and s.services.ledger().gold == wallet+45,"retry confirms 45 once"): return false
	if not switch_yard("committed eastward response"): return false
	if not await walk(1310) or not await stand(557): return false
	return proof(await side("P18","d401",1) and await stand(437),"d401 to workshop")

func revisit() -> bool:
	save_review_arrival("P18")
	var receipt := MetaSaveService.canonical_json(host.active.state.value.receipts[INCOME])
	var gold: int = host.active.services.ledger().gold
	await stop_host()
	await start_host()
	if not proof(host.active.room.room_id == "P18" and not host.active.state.has("intro_active_skill"),"reopen before claim"): return false
	if not await side("P21","d401",-1) or not await stand(557): return false
	var fight := host.active.encounters[0]
	if not switch_yard("return from workshop"): return false
	return proof(decks_match(false) and fight.arena.cleared and not fight.boss and host.active.services.ledger().gold == gold and MetaSaveService.canonical_json(host.active.state.value.receipts[INCOME]) == receipt,"cleared return without second purse")
