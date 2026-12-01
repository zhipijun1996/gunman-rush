extends SceneTree
## Exercise the authored P21 arena, both sweeps, impact admission, actual sidearm
## completion and the verified save after a failed claim and a fresh session.
const ROOM := "res://rooms/world/P21.json"
var catalog := WorldContentCatalog.new()
var room: OrdinaryRoomSession
var fight: WorldRoomEncounter
var machine: BellstriderEncounter
var failures := 0
var checks := 0
var store: FaultSlot

class FaultSlot extends PlayableWorldSave:
	var refuse_purse := false
	func commit(payload: Dictionary, revision: int) -> bool:
		if refuse_purse and payload.receipts.has("encounter_P21_clear"): return false
		return super.commit(payload,revision)

func _initialize() -> void: run.call_deferred()

func check(value: bool, detail: String) -> bool:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL P21 boss ",detail)
	return value

func frames(n: int) -> void:
	for i in n: await physics_frame

func open() -> bool:
	room=OrdinaryRoomSession.new()
	root.add_child(room)
	var error:=room.open(WorldRoomDocument.read(ROOM),store,null,catalog)
	if not check(error.is_empty(),"open authored world room: "+error): return false
	fight=room.encounters.front()
	return true

func retire() -> void:
	if is_instance_valid(room.audio_service): await room.audio_service.shutdown()
	room.queue_free()
	await frames(4)

func approach() -> bool:
	machine=fight.boss.encounter
	var displayed:=machine.motor.get_node("Presentation").get_child(0)
	check(displayed.is_visible_in_tree() and not machine.active and not machine._core_receiver.can_receive_effects(),"the real rig is parked before either gate closes")
	room.player.reset_at(Vector2(634,557))
	room.controller.router.set_move_axis(1)
	for i in 75:
		await physics_frame
		if room.player.position.x>=800:break
	room.controller.router.set_move_axis(0)
	for i in 320:
		await physics_frame
		if machine.active: break
	return check(fight.boss.encounter==machine and machine.active and not fight.arena.entry_gate.active and not fight.arena.exit_gate.active,"same rig starts only behind both closed gates")

func defeat_player() -> void:
	var seen := {}
	var braked := false
	var reached_edge := false
	var wheel_clear := true
	var before: int = room.services.ledger().gold
	# Remain on the west side long enough for a real roll to run into the
	# end of its authored lane. The body, ring and falling bells cause damage.
	room.controller.router.set_move_axis(-1)
	for i in 7000:
		await physics_frame
		seen[machine.mode]=true
		if machine.mode==&"roll":
			var half_width:=machine.definition.collision_size.x*.5
			wheel_clear = wheel_clear and machine.motor.position.x-half_width >= fight.arena.entry_gate.bounds.end.x-.01 and machine.motor.position.x+half_width <= fight.arena.exit_gate.bounds.position.x+.01
			if machine.motor.position.x<=machine.arena.left_x+20: reached_edge=true
		if reached_edge and machine.motor.velocity.is_zero_approx() and machine.mode!=&"roll":braked=true
		if room.controller.actor_resources.health.terminal:break
	room.controller.router.set_move_axis(0)
	check(wheel_clear and reached_edge and braked,"roll physically reaches the west end and brakes")
	check(seen.has(&"rings") and seen.has(&"lob") and seen.has(&"roll"),"live ring, aimed lob and rolling attacks all execute")
	check(room.controller.actor_resources.health.terminal and not room.lifetime.active,"actual enemy attacks kill the player")
	check(not fight.confirm() and not room.state.has("encounter_P21_clear") and room.services.ledger().gold==before,"death neither confirms nor pays")

func fight_with_sidearm() -> bool:
	var phase_two := false
	var saw_armour := false

	for i in 1700:
		await physics_frame
		if machine.health.terminal or room.controller.actor_resources.health.terminal:break
		var at:=room.player.position
		var gap:=machine.motor.position.x-at.x
		var shoulder:=signf(at.x-machine.motor.position.x)
		if machine.motor.position.x+shoulder*180<630 or machine.motor.position.x+shoulder*180>1370: shoulder = -shoulder
		var target:=clampf(machine.motor.position.x+shoulder*180,630,1370)
		room.controller.router.set_move_axis(signf(target-at.x) if absf(target-at.x)>14 else 0.0)
		if machine.mode in [&"roll",&"lob_lock"] and room.player.is_on_floor() and absf(gap)<170:room.controller.router.request_action(&"jump")
		if not machine.accepts_combat_damage() or absf(gap)>310:continue
		if not saw_armour:
			var full:=machine.health.current
			var armour:Vector2=machine.motor.position+Vector2(0,30)
			room.controller.router.request_action(&"shoot_release",at.direction_to(armour))
			await frames(21)
			saw_armour=true
			check(machine.health.current==full and machine._armour_hit_age<.6,"real shot on the iron hull deflects without damage")
			continue
		if machine.stage_phase==2: phase_two=true
		if machine.mode==&"rings" and room.player.is_on_floor():
			for projectile: BossProjectile in machine._projectiles:
				if is_instance_valid(projectile) and projectile is BellstriderRingProjectile and absf(projectile.global_position.x-at.x)<90:
					room.controller.router.request_action(&"jump")
					break
		if i%21==0:
			var sight:=at.direction_to(machine._core.global_position)
			var muzzle:= (room.player.get_node("CourierVisual") as CourierVisual).muzzle_position(sight)
			room.controller.router.request_action(&"shoot_release",muzzle.direction_to(machine._core.global_position))
	room.controller.router.set_move_axis(0)
	check(phase_two,"the health threshold switches the real rig into the second combat phase")
	return check(machine.health.terminal and room.controller.active and machine._accepted_hits>=2,"unmodified starting sidearm defeats the actual upper bell while the player survives")

func proof() -> void:
	if not await open():return
	var prior:=room.state.candidate()
	prior.flags.append("gun")
	check(room.state.commit(prior,room.state.revision),"prepare the opening sidearm")
	var parked:BellstriderEncounter=fight.boss.encounter
	var fired:=[false]
	room.controller.shoot_ability.shot_fired.connect(func(_aim:Vector2,_id:int): fired[0]=true,CONNECT_ONE_SHOT)
	room.player.reset_at(Vector2(900,557))
	await frames(8)
	room.controller.router.request_action(&"shoot_release",room.player.position.direction_to(parked._core.global_position))
	await frames(25)
	check(fired[0] and not parked.active and parked.health.current==parked.health.capacity,"a genuine sidearm shot cannot damage or wake the parked machine")
	room.player.reset_at(Vector2(634,557))
	prior=room.state.candidate()
	prior.flags.append("town_arrival")
	check(room.state.commit(prior,room.state.revision),"persist town rights independently of the encounter")
	if not await approach():return
	await defeat_player()
	await retire()
	if not await open():return
	if not await approach():return
	check(machine.health.current==machine.health.capacity and machine.stage_phase==1,"reload retries with fresh health and attacks")
	room.controller.router.set_move_axis(1)
	for i in 300:
		await physics_frame
		if room.player.position.x>=925: room.controller.router.set_move_axis(0)
		if machine.accepts_combat_damage():break
	var hp:=machine.health.current
	var remote:={"event_id":"outside_p21","source_faction":&"player","source_actor_id":room.player.get_instance_id(),"amount":5.0,"target_epoch":machine.health.epoch,"fired_from":Vector2(480,557)}
	check(not machine._core_receiver.receive_damage(remote) and machine.health.current==hp,"a projectile fired outside the fight cannot pierce its bell from the vestibule")
	var baseline:int=room.services.ledger().gold
	if not await fight_with_sidearm():return
	check(room.services.ledger().gold==baseline and not room.state.has("encounter_P21_clear"),"the physical death animation grants no old death coins")
	await frames(145)
	var audio:=machine.motor.get_node("Presentation/BellstriderAudio") as BellstriderAudio
	var accepted_cues:= {}
	for receipt:Dictionary in audio.receipts:
		if receipt.accepted: accepted_cues[receipt.stream]=true
	check(accepted_cues.has(&"weak_hit") and accepted_cues.has(&"death_impact"),"authored audio plays for a real bell hit and the wreck impact")
	var to_wreck := signf(fight.position.x-room.player.position.x)
	room.controller.router.set_move_axis(to_wreck)
	for frame in 320:
		await physics_frame
		if room.player.position.distance_to(fight.position)<38 and room.player.is_on_floor():break
	room.controller.router.set_move_axis(0)
	await frames(5)
	check(room.player.is_on_floor() and room.player.position.distance_to(fight.position)<60,"walk through the quiet yard to the victory site")
	store.refuse_purse=true
	fight.confirm()
	check(not room.state.has("encounter_P21_clear") and room.services.ledger().gold==baseline,"refused save preserves the entire unclaimed reward")
	store.refuse_purse=false
	room.controller.router.request_action(&"interact")
	await frames(5)
	check(room.state.has("encounter_P21_clear") and room.services.ledger().gold==baseline+45 and not fight.confirm(),"a deliberate victory confirmation commits exactly 45 once")
	await retire()
	if not await open():return
	check(fight.boss==null and fight.arena.cleared and room.services.ledger().gold==baseline+45 and room.state.value.receipts.has("income:enc_P21") and not fight.confirm(),"disk reopen leaves the yard clear and the one-time purse intact")

func run() -> void:
	catalog.load_locked()
	store=FaultSlot.new()
	store.configure_world("user://bellstrider_%d.json"%OS.get_process_id(),false,"bellstrider")
	await proof()
	if is_instance_valid(room):await retire()
	print("PLAINS BELLSTRIDER failures=%d checks=%d"%[failures,checks])
	quit(1 if failures else 0)
