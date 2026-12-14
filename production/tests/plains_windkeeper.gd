extends "res://tests/plains_roof_driver.gd"
## The fixture starts on P10's crown after acquiring H on a return visit.
## All steps across d595, the battle, and collection use the ordinary touch pad.
var fight: WorldRoomEncounter
var boss: WindkeeperPressureEncounter
var took_perch := false
var rank := 1
var whole_room_frames := 0
var whole_room_held := true

func observe_frame() -> void:
	if not is_instance_valid(host) or not is_instance_valid(host.active) or host.active.room.room_id != "P22" or host.crossing: return
	var canvas := host.get_viewport()
	var visible: Rect2 = canvas.get_canvas_transform().affine_inverse()*canvas.get_visible_rect()
	var area := FixedWorldProvider.rect(host.active_doc.bounds)
	whole_room_frames += 1
	whole_room_held = whole_room_held and visible.position.distance_to(area.position)<.01 and visible.end.distance_to(area.end)<.01

func hook_return_loadout() -> bool:
	var state:=host.active.state
	var saved:=state.candidate()
	saved.flags.append("H")
	saved.inventory["attack_rank"]=rank
	saved.inventory["health_shard"]=8
	return state.commit(saved,state.revision)

func _initialize() -> void:
	run.call_deferred()

func climb_court() -> bool:
	return await walk(585) and await jump(422,1578) and await walk(309) and await stand(1682)

func descend_court() -> bool:
	return await walk(450) and await stand(1682)

func deck_crossings(deck: Rect2, middle: Rect2) -> bool:
	var gap := (deck.end.x + middle.position.x) * 0.5
	var foot := deck.position.y - 18
	if not await walk(deck.get_center().x) or not await jump(deck.get_center().x, foot):
		return false
	if not await walk(gap) or not await stand(1682):
		return false
	if not await jump(deck.get_center().x, foot):
		return false
	return await jump(middle.position.x + 38,middle.position.y-18)

func visible_duel() -> bool:
	var viewport := host.get_viewport()
	var frame: Rect2 = viewport.get_canvas_transform().affine_inverse() * viewport.get_visible_rect()
	# Planted toes extend through the turf. Only their above-ground contact
	# shape is visible or reachable by the player.
	var hull := boss.body_contact_rect()
	hull.end.y = minf(hull.end.y, boss._floor_y)
	var player_shape: CollisionShape2D = host.active.player.get_node("CollisionShape2D")
	hull = hull.merge(player_shape.global_transform * player_shape.shape.get_rect())
	if frame.position.distance_to(fight.boss.bounds.position) > .01 or frame.end.distance_to(fight.boss.bounds.end) > .01:
		printerr("P22 bounds ",frame," target ",fight.boss.bounds," phase ",boss.stage_phase)
		return false
	if boss.stage_phase > 1:
		var rotor := boss.motor.position + PlainsBossViewPose.windmill_origin(boss.rig_pose())
		hull = hull.merge(Rect2(rotor - Vector2(65,65), Vector2(130,130)))
	# Check the actual canvas, including impact shake and player recoil.
	var same_scale := frame.size.distance_to(viewport.get_visible_rect().size / 1.6) < 0.1
	if not same_scale or not frame.grow(.15).encloses(hull):
		printerr("P22 screen ",frame," hull ",hull," phase ",boss.stage_phase," action ",boss.mode)
		return false
	return true

func battle() -> bool:
	var room:=host.active
	var entered_phases:={}
	var thorn_time:=0
	var live_floor:=0
	var early_warning:=false
	for i in 8200:
		await physics_frame
		if host.active!=room or room.controller.actor_resources.health.terminal:break
		if boss.health.terminal:break
		if not visible_duel():return false
		var at:=room.player.position
		var delta_x:=boss.motor.position.x-at.x
		var side:=signf(delta_x)
		var axis:=side if absf(delta_x)>235 else -side if absf(delta_x)<140 else 0.0
		if boss.stage_phase<3 and at.y>1600 and room.player.is_on_floor():
			for x:float in [182.,416.,654.]:
				if absf(x-at.x)<70:
					touch.jump(true)
					break
		if at.x<104 and delta_x>0:axis=1.
		if at.x>720 and delta_x<0:axis=-1.
		if boss.stage_phase>=3:
			var target_x:=182.0 if boss.motor.position.x<310.0 else 416.0 if boss.motor.position.x<535.0 else 654.0
			if absf(target_x-boss.motor.position.x)<110: target_x=416.0 if target_x!=416.0 else 182.0
			axis=signf(target_x-at.x) if absf(target_x-at.x)>45 else 0.0
			if room.player.is_on_floor() and (at.y>1600 or absf(target_x-at.x)>130):
				touch.jump(true)
		elif room.player.is_on_floor() and (boss.mode in [&"lunge",&"stomp_warning"] or absf(delta_x)<125):
			touch.jump(true)
		touch.move(axis)
		if boss.thorns_ready():thorn_time+=1
		if boss.stage_phase==2 and boss.thorns_ready() and room.room.hazards.is_empty():
			early_warning=true
		if not room.room.hazards.is_empty():live_floor+=1
		if i%16==0 and boss.accepts_combat_damage():
			var target:=boss.motor.position+Vector2(0,-10)
			var sight:=at.direction_to(target)
			var muzzle:Vector2=room.player.get_node("CourierVisual").muzzle_position(sight)
			touch.fire(muzzle.direction_to(target))
		if boss.stage_phase>=3 and room.player.is_on_floor() and at.y<1620:took_perch=true
		entered_phases[boss.stage_phase]=true

	touch.move(0)
	touch.jump(false)
	print("P22 fight result ",boss.health.current," hits ",boss._accepted_hits," phases ",entered_phases," perch ",took_perch)
	print("P22 rank ",rank," thorn frames ",thorn_time," live ",live_floor)
	return boss.health.terminal and room.controller.active and early_warning and live_floor>0

func route() -> void:
	if not await prepare("P10","d595"):return
	working_room="P22"
	if not proof(hook_return_loadout() and await walk(567) and await stand(58),"stand at the P10 crown with H and an alloy-upgraded service pistol"):return
	touch.jump(true)
	if not proof(await cross("P22","d595") and await stand(1620),"jump from P10 to the shelter's eastern receiving board"):return
	if not proof(await walk(685) and await stand(1620),"walk to the charging station"):return
	await use_chest()
	var room:=host.active
	if not proof(room.equipment_menu.visible and room.equipment_menu.rest.visible,"the station offers its normal rest service"):return
	touch.tap(room.equipment_menu.rest.get_global_rect().get_center())
	for frame in 550:
		await physics_frame
		if not paused and room.controller.active and room.state.value.rest.room=="P22":break
	if not proof(room.state.value.rest.room=="P22" and room.controller.actor_resources.health.current==7,"rest at the native charging station with eight recovered life fragments"):return
	if not proof(await climb_court(),"cross the hatch from the charge station and descend to the challenge bell"):return
	fight=host.active.encounters.front()
	boss=fight.boss.encounter
	if not proof(boss != null and boss._supports_bound and boss.reward_stands.size()==3 and not boss.active,"original Windkeeper waits over three measured maintenance decks"):return
	if not proof(await walk(408) and await stand(1682) and not fight.battle_active(),"enter the arena without obliging the returning player to fight"):return
	await use_chest()
	for i in 200:
		await physics_frame
		if boss.active:break
	if not proof(boss.active and not fight.arena.entry_gate.active and not fight.arena.exit_gate.active,"accept the challenge and see both real shutters seal"):return
	var before:int=host.active.services.ledger().gold
	if not proof(await battle(),"continuous fire sees both a phase-two warning and a live thorn bed before victory"):return
	if rank==1 and not proof(took_perch,"reach a safe deck in phase three with the player, guardian and rotor in view"):return
	for i in 300:
		await physics_frame
		if fight.arena.cleared:break
	if not proof(fight.arena.cleared and host.active.services.ledger().gold==before and host.active.state.has("encounter_P22_clear"),"the last bell impact persists victory and opens both gates without the legacy twenty coins"):return
	if not proof(not host.active.services.ledger().owned.has("B28") and not host.active.state.value.receipts.has("wr20_equipment_B28"),"the alcove's loot stays unclaimed after victory"):return
	if not proof(room.room.hazards.is_empty(),"defeat retracts the thorn bed"):return
	if rank==3:return
	var deck:=boss._support_rects[0]
	var middle:=boss._support_rects[1]
	if not proof(await walk(770) and await stand(1682),"reach the floor beside the east wall"):return
	touch.move(-1)
	if not proof(await cross("P10","d595") and await stand(58),"walk left through the east side of the hatch without an obstructed arrival"):return
	if not proof(await walk(567),"line up below the hatch before collecting the reward"):return
	touch.jump(true)
	if not proof(await cross("P22","d595") and await stand(1620) and await climb_court(),"return to collect the outstanding spring after victory"):return
	if not proof(await deck_crossings(deck,middle),"walk off a real maintenance-deck gap onto the grass, then jump from the same deck to the next"):return
	if not proof(await walk(114) and await jump(114,1610),"return to the west perch after the floor thorns retract"):return
	await use_chest()
	if host.active.acquisition.active:await host.active.acquisition.finished
	if not proof(host.active.state.value.receipts.has("wr20_equipment_B28") and host.active.services.ledger().owned.has("B28") and not host.active.services.active("B28"),"take B28 by a separate deliberate interaction"):return
	if not proof(await descend_court(),"approach the reopened lower hatch beneath the centre perch"):return
	touch.move(1)
	if not proof(await cross("P10","d595") and await stand(58),"drop back onto the same P10 crown and regain control"):return
	if not proof(await walk(568),"return to the crown after claiming B28"):return
	touch.jump(true)
	if not proof(await cross("P22","d595") and await stand(1620),"revisit through the same actual mouth"):return
	var restored:WorldRoomEncounter=host.active.encounters.front()
	if not proof(restored.boss==null and restored.arena.cleared and host.active.services.ledger().gold==before and host.active.state.value.receipts.has("wr20_equipment_B28"),"revisit keeps the vanquished guardian away and the owned spring unequipped"):return
	await stop_host()
	await start_host()
	var resumed:=host.active
	if not proof(resumed.room.room_id=="P22" and resumed.state.has("encounter_P22_clear") and not resumed.services.active("B28") and int(resumed.services.ledger().owned.get("B28",0))==1 and resumed.encounters.front().boss==null,"restart the actual disk slot with the guardian cleared and the spring owned exactly once"):return

func run() -> void:
	physics_frame.connect(observe_frame)
	rank=3
	await route()
	if failures==0:
		await stop_host()
		for suffix in ["",".bak",".backup",".tmp"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+suffix))
		rank=1
		took_perch=false
		await route()
	physics_frame.disconnect(observe_frame)
	proof(whole_room_frames>0 and whole_room_held,"the native viewport covers the entire room through charge, fight, pickup animation and revisit")
	await finish()
