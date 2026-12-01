extends "res://tests/plains_roof_driver.gd"
## The fixture starts on P10's crown after acquiring H on a return visit.
## All steps across d595, the battle, and collection use the ordinary touch pad.
var fight: WorldRoomEncounter
var boss: WindkeeperPressureEncounter
var took_perch := false

func hook_return_loadout() -> bool:
	var state:=host.active.state
	var saved:=state.candidate()
	saved.flags.append("H")
	saved.inventory["attack_rank"]=3
	saved.inventory["health_shard"]=8
	return state.commit(saved,state.revision)

func _initialize() -> void:
	run.call_deferred()

func climb_court() -> bool:
	for p: Vector2 in [Vector2(784,1532), Vector2(890,1440), Vector2(995,1348), Vector2(1110,1256), Vector2(1350,1152)]:
		if not await jump(p.x,p.y): return false
	return true

func descend_court() -> bool:
	for p: Vector2 in [Vector2(1100,1256),Vector2(995,1348),Vector2(892,1440),Vector2(790,1532),Vector2(585,1620)]:
		if not await walk(p.x) or not await stand(p.y): return false
	return true

func battle() -> bool:
	var room:=host.active
	var entered_phases:={}
	var thorn_time:=0
	for i in 8200:
		await physics_frame
		if host.active!=room or room.controller.actor_resources.health.terminal:break
		if boss.health.terminal:break
		var at:=room.player.position
		var delta_x:=boss.motor.position.x-at.x
		var side:=signf(delta_x)
		var axis:=side if absf(delta_x)>235 else -side if absf(delta_x)<140 else 0.0
		if boss.stage_phase<3 and at.y>1090 and room.player.is_on_floor():
			for x:float in [1740.,2060.,2380.]:
				if absf(x-at.x)<70:
					touch.jump(true)
					break
		if at.x<1605 and delta_x>0:axis=1.
		if at.x>2520 and delta_x<0:axis=-1.
		if boss.stage_phase>=3:
			var target_x:=1740.0 if boss.motor.position.x<1960.0 else 2060.0 if boss.motor.position.x<2280.0 else 2380.0
			if absf(target_x-boss.motor.position.x)<110: target_x=2060.0 if target_x!=2060.0 else 1740.0
			axis=signf(target_x-at.x) if absf(target_x-at.x)>45 else 0.0
			if room.player.is_on_floor() and (at.y>1080 or absf(target_x-at.x)>130):
				touch.jump(true)
		elif room.player.is_on_floor() and (boss.mode in [&"lunge",&"stomp_warning"] or absf(delta_x)<125):
			touch.jump(true)
		touch.move(axis)
		if boss.thorns_ready():thorn_time+=1
		# Leave a full attack in each later phase. A player with an upgraded
		# gun can otherwise finish the guardian during the preceding combo.
		var wait_for_mount:=boss.health.current<=boss.health.capacity*.28 and thorn_time<65
		if i%16==0 and not wait_for_mount and boss.accepts_combat_damage():
			var target:=boss.motor.position+Vector2(0,-10)
			var sight:=at.direction_to(target)
			var muzzle:Vector2=room.player.get_node("CourierVisual").muzzle_position(sight)
			touch.fire(muzzle.direction_to(target))
		if boss.stage_phase>=3 and room.player.is_on_floor() and at.y<1040:took_perch=true
		entered_phases[boss.stage_phase]=true

	touch.move(0)
	touch.jump(false)
	print("P22 fight result ",boss.health.current," hits ",boss._accepted_hits," phases ",entered_phases," perch ",took_perch)
	return boss.health.terminal and room.controller.active and entered_phases.size()==3

func route() -> void:
	if not await prepare("P10","d595"):return
	working_room="P22"
	if not proof(hook_return_loadout() and await walk(567) and await stand(58),"stand at the P10 crown with H and an alloy-upgraded service pistol"):return
	touch.jump(true)
	if not proof(await cross("P22","d595") and await stand(1620),"jump from P10 to the shelter's eastern receiving board"):return
	if not proof(await walk(685) and await stand(1620),"walk to the sheltered resting bench"):return
	await use_chest()
	var room:=host.active
	if not proof(room.equipment_menu.visible and room.equipment_menu.rest.visible,"the resting bench offers its normal rest service"):return
	touch.tap(room.equipment_menu.rest.get_global_rect().get_center())
	for frame in 550:
		await physics_frame
		if not paused and room.controller.active and room.state.value.rest.room=="P22":break
	if not proof(room.state.value.rest.room=="P22" and room.controller.actor_resources.health.current==7,"rest on the actual bench with eight recovered life fragments"):return
	if not proof(await climb_court(),"take the five ordinary stair jumps from the resting bench to the arena"):return
	fight=host.active.encounters.front()
	boss=fight.boss.encounter
	if not proof(boss != null and boss._supports_bound and boss.reward_stands.size()==3 and not boss.active,"original Windkeeper waits over three measured maintenance decks"):return
	if not proof(await walk(1670) and await stand(1152) and not fight.battle_active(),"enter the arena without obliging the returning player to fight"):return
	await use_chest()
	for i in 200:
		await physics_frame
		if boss.active:break
	if not proof(boss.active and not fight.arena.entry_gate.active and not fight.arena.exit_gate.active,"accept the challenge and see both real shutters seal"):return
	var before:int=host.active.services.ledger().gold
	if not proof(await battle(),"fight through three phases with the actual service pistol"):return
	for i in 300:
		await physics_frame
		if fight.arena.cleared:break
	if not proof(fight.arena.cleared and host.active.services.ledger().gold==before and host.active.state.has("encounter_P22_clear"),"the last bell impact persists victory and opens both gates without the legacy twenty coins"):return
	if not proof(not host.active.services.ledger().owned.has("B28") and not host.active.state.value.receipts.has("wr20_equipment_B28"),"the alcove's loot stays unclaimed after victory"):return
	if not proof(await walk(2715) and await stand(1152),"walk through the open east shutter to the spring alcove"):return
	await use_chest()
	if host.active.acquisition.active:await host.active.acquisition.finished
	if not proof(host.active.state.value.receipts.has("wr20_equipment_B28") and host.active.services.ledger().owned.has("B28") and not host.active.services.active("B28"),"take B28 by a separate deliberate interaction"):return
	if not proof(await walk(1350) and await descend_court(),"return down the lee stair to the P10 mouth"):return
	touch.move(-1)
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
	await route()
	await finish()
