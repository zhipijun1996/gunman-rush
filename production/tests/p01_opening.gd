extends SceneTree
## Exercise the native wake poses and actual touch/weapon/state paths on the authored room.
const P01 := "res://rooms/world/P01.json"
const TouchInput := preload("res://tests/plains_touch_driver.gd")
var failures := 0
var checks := 0
var shots := 0
var retired_playbacks: Array[WeakRef] = []
var catalog := WorldContentCatalog.new()

class Storage extends WorldSaveService:
	var payload := {}
	var revision := 0
	var writable := true
	func commit(data: Dictionary, rev: int) -> bool:
		if not writable: return false
		payload=data.duplicate(true)
		revision=rev
		return true
	func load_profile() -> Dictionary:
		return {"accepted":true,"payload":payload.duplicate(true),"revision":revision}

# Use the registered shipping documents and real passage controller, with an
# isolated fresh slot for every run.
class OpeningHost extends WorldGameHost:
	func startup_destination() -> Dictionary:
		storage = Storage.new()
		return {"ok":true,"room":"P01"}

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, detail: String) -> void:
	checks+=1
	if not condition:
		failures+=1
		printerr("FAIL P01 opening ",detail)

func frames(count: int) -> void:
	for i in count: await physics_frame

func watch_shot(_direction: Vector2, _packet: int) -> void:
	shots+=1

func open_room(store: Storage) -> OrdinaryRoomSession:
	var session:=OrdinaryRoomSession.new()
	root.add_child(session)
	var error:=session.open(WorldRoomDocument.read(P01),store,null,catalog)
	check(error.is_empty(),"load authored P01 with its native actors: "+error)
	return session

func close_session(session: OrdinaryRoomSession) -> void:
	if session.audio_service!=null:
		check(await session.audio_service.shutdown(),"standalone room releases its audio")
	session.free()
	await frames(2)

# A previous room can be gone before the separate audio thread finishes its
# final mix. Keep the service's existing weak playback handles across handoffs.
func observe_room_audio(node: Node) -> void:
	if node is GameAudio or node is GameAmbience:
		retired_playbacks.append_array(node._playbacks)

func wait_for_room_audio() -> bool:
	var deadline:=Time.get_ticks_msec()+2000
	while retired_playbacks.any(func(track: WeakRef) -> bool: return track.get_ref()!=null):
		if Time.get_ticks_msec()>=deadline: return false
		await process_frame
	return true

func cross_latch(pilot: WorldGameHost, side: float, destination: String) -> bool:
	var source:=pilot.active
	source.controller.router.set_move_axis(side)
	for frame in 180:
		await physics_frame
		if pilot.active!=source and not pilot.crossing: break
	pilot.active.controller.router.set_move_axis(0)
	await frames(4)
	return pilot.active.room.room_id==destination and pilot.active.player.is_on_floor() and pilot.last_error.is_empty()

func visit_forest_latch(pilot: WorldGameHost) -> void:
	var meadow:=pilot.active
	meadow.controller.router.set_move_axis(-1)
	await frames(160)
	meadow.controller.router.set_move_axis(0)
	meadow.controller.router.request_action(&"interact")
	await frames(4)
	var gate:=meadow.room.get_node("ForestShortcutGate") as Node2D
	check(pilot.active==meadow and meadow.player.position.distance_to(gate.position+Vector2.UP*18)<45 and not meadow.state.has("forest_slope_return_open"),"following the downhill grass reaches the physical gate but its latch cannot be operated from P01")
	# Begin a separate return trip at the registered forest-side receiving area.
	pilot.enter_room("F08","")
	await frames(8)
	if pilot.active.room.room_id!="F08":
		check(false,"the v29 forest-side receiving area loads")
		return
	var forest:=pilot.active
	var lever:=FixedWorldProvider.point(pilot.active_doc.sites.d223.at)
	var heading:=signf(lever.x-forest.player.position.x)
	forest.controller.router.set_move_axis(heading)
	for frame in 90:
		await physics_frame
		if (lever.x-forest.player.position.x)*heading<=1: break
	forest.controller.router.set_move_axis(0)
	await frames(3)
	forest.controller.router.request_action(&"interact")
	await frames(5)
	check(forest.state.has("forest_slope_return_open"),"interacting on the registered forest side opens the latch")
	check(await cross_latch(pilot,1,"P01"),"enter P01 west through the open gate and regain control on supported grass")
	check(await cross_latch(pilot,-1,"F08"),"walk back through the open forest gate while retaining its receipt")
	if not await cross_latch(pilot,1,"P01"):
		check(false,"the forest remains linked to the meadow")
		return
	var home:=pilot.active
	var start_at:=home.room.start_point
	check(await preload("plains_start_input.gd").follow_steps(home,start_at.x),"climb the two visible forest treads")
	await frames(28)
	check(home.player.is_on_floor() and home.player.position.distance_to(start_at)<12,"a returning player reaches the original training field from the forest tread with ordinary jumps")

func walk_to(room: OrdinaryRoomSession, x: float) -> bool:
	var direction:=signf(x-room.player.position.x)
	room.controller.router.set_move_axis(direction)
	for frame in 350:
		await physics_frame
		if (x-room.player.position.x)*direction<2:
			room.controller.router.set_move_axis(0)
			return true
	room.controller.router.set_move_axis(0)
	return false

func jump_onto_bank(room: OrdinaryRoomSession) -> bool:
	var verge:=FixedWorldProvider.point(WorldRoomDocument.read(P01).sites.east_gate_approach.at)
	if not await preload("plains_start_input.gd").follow_steps(room,verge.x): return false
	await frames(60)
	return room.player.is_on_floor() and absf(room.player.position.y-verge.y)<2

func missed_crossing(room: OrdinaryRoomSession) -> void:
	var hp:=room.controller.actor_resources.health.current
	check(await walk_to(room,917),"walk underneath the chest without opening it")
	room.controller.router.request_action(&"jump")
	await frames(7)
	room.controller.router.request_action(&"shoot_release",Vector2.DOWN)
	await frames(65)
	room.controller.router.request_action(&"jump_release")
	check(room.player.is_on_floor() and absf(room.player.position.y-693)<2,"the downshot settles the player on the chest loft")
	check(await walk_to(room,1064),"walk off the loft without making the optional crossing jump")
	await frames(48)
	check(room.player.is_on_floor() and absf(room.player.position.y-928)<2 and room.controller.actor_resources.health.current==hp,"the first furrow catches the missed upper takeoff without damage")
	check(await jump_onto_bank(room),"normal jumps from the furrow pass along the open grass banks and reach the eastern verge")
	check(not room.state.value.receipts.has("p01_loft_coin_chest") and room.services.ledger().gold==0,"the chest stays optional throughout the recovery")

# Only the launch position is supplied by this fixture. The touch adapter owns
# the full jump, aim, shot and first collision, including failed landings.
func cut_flight(room: OrdinaryRoomSession, launch_x: float, shot_tick: int, direction: Vector2) -> Vector2:
	var input:=TouchInput.new()
	input.attach(room)
	room.player.reset_at(Vector2(launch_x,719))
	await frames(50)
	input.move(1)
	input.jump(true)
	var airborne:=false
	for tick in 125:
		if tick==shot_tick: input.fire(direction)
		await physics_frame
		if not room.player.is_on_floor(): airborne=true
		elif airborne: break
	input.jump(false)
	input.move(0)
	return room.player.position

func eastern_cut_envelope(room: OrdinaryRoomSession) -> void:
	var deck:=FixedWorldProvider.rect(WorldRoomDocument.read(P01).entities.east_crest.properties.rect)
	var plain:=await cut_flight(room,1520,-1,Vector2.ZERO)
	check(plain.x<deck.position.x and plain.y>deck.position.y+60,"a full ordinary jump at the last safe foot position drops into the real channel")
	for release: Vector2 in [Vector2(1518,14),Vector2(1510,21),Vector2(1518,34)]:
		var landing:=await cut_flight(room,release.x,int(release.y),Vector2(-1,.52))
		check(landing.x>=deck.position.x-6 and landing.x<=deck.end.x and absf(landing.y+18-deck.position.y)<2,"backwards shot at tick %d from %.0f reaches the upper trestle on its first landing"%[release.y,release.x])

func ground_contact(room: OrdinaryRoomSession) -> void:
	room.player.reset_at(Vector2(2120,918))
	await frames(12)
	var hp:=room.controller.actor_resources.health
	var before:=hp.current
	room.controller.router.set_move_axis(1)
	for tick in 150:
		await physics_frame
		if hp.current<before: break
	room.controller.router.set_move_axis(0)
	check(hp.current==before-1 and not room.room.enemies.well_grub.health.terminal,
		"walking into the live pasture patrol costs one heart")

func route_and_respawn() -> void:
	var pilot:=OpeningHost.new()
	node_removed.connect(observe_room_audio)
	root.add_child(pilot)
	var source:=pilot.active
	await frames(110)
	var gun_x:=source.opening.position.x
	source.controller.router.set_move_axis(1)
	await frames(75)
	source.controller.router.set_move_axis(0)
	check(source.opening.can_reach() and not source.state.has("gun"),"holding right stops at the item without auto-claiming it")
	check(await walk_to(source,source.room.start_point.x),"can still walk back from the gun")
	source.controller.router.set_move_axis(1)
	source.controller.router.request_action(&"jump")
	await frames(20)
	check(not source.player.is_on_floor(),"running jump leaves the ground")
	await frames(55)
	source.controller.router.request_action(&"jump_release")
	source.controller.router.set_move_axis(0)
	check(source.opening.can_reach() and not source.state.has("gun"),"jumping past the gun lands within reach")
	source.controller.router.request_action(&"interact")
	await frames(5)
	check(source.state.has("gun"),"pick up to continue")
	if source.acquisition.active: await source.acquisition.finished
	check(await walk_to(source,1066),"an armed player reaches the broad level bed from the spawning field")
	await frames(12)
	check(source.player.is_on_floor() and absf(source.player.position.y-928)<2,"armed approach rests on the dry bed, a full bank lower than the crest")
	source.controller.router.set_move_axis(1)
	await frames(40)
	source.controller.router.set_move_axis(0)
	check(source.player.is_on_floor() and source.player.position.x<1114 and absf(source.player.position.y-928)<2,"merely holding right stops against the shoulder of the eastern bank")
	check(await jump_onto_bank(source),"the armed player can jump from the foot of the grass bank onto its wide crown")
	source.controller.router.set_move_axis(1)
	for i in 460:
		await physics_frame
		if pilot.active.room.room_id=="P02" and not pilot.crossing: break
	check(pilot.active.room.room_id=="P02" and pilot.active.controller.shoot_ability.enabled,"walk across d001 after pickup")
	pilot.active.controller.router.set_move_axis(0)
	await frames(4)
	pilot.active.controller.router.set_move_axis(-1)
	for i in 250:
		await physics_frame
		if pilot.active.room.room_id=="P01" and not pilot.crossing: break
	pilot.active.controller.router.set_move_axis(0)
	check(pilot.active.room.room_id=="P01" and pilot.active.opening==null and pilot.active.controller.shoot_ability.enabled,"armed return has no pickup stop")
	source=pilot.active
	check(await preload("plains_start_input.gd").follow_steps(source,gun_x),"backtrack to the starting field")
	await frames(2)
	await missed_crossing(source)
	await eastern_cut_envelope(source)
	var health:=source.controller.actor_resources.health
	var lethal:=DamageRequest.new()
	lethal.token=source.lifetime.token()
	lethal.source_id=&"regression_lethal"
	lethal.event_id=&"opening_death"
	lethal.target_id=&"player"
	lethal.health_epoch=health.epoch
	lethal.actor_epoch=source.lifetime.actor_epoch
	lethal.amount=health.current
	check(source.policy.submit(lethal),"accepted lethal damage through normal frame policy")
	for i in 240:
		await physics_frame
		if pilot.active!=source and not pilot.crossing: break
	check(pilot.active!=source and pilot.active.state.value.cycle==2 and pilot.active.state.has("gun") and pilot.active.controller.shoot_ability.enabled and pilot.active.opening==null,"real death returns to standing armed spawn without another pickup")
	await visit_forest_latch(pilot)
	check(await pilot.active.audio_service.shutdown(),"last room releases its audio")
	pilot.free()
	node_removed.disconnect(observe_room_audio)
	check(await wait_for_room_audio(),"previous P01 and P02 room playbacks have left the mixer")
	await frames(3)

func run() -> void:
	check(catalog.load_locked().ok and catalog.load_bindings("res://config/imported_world/bindings.json").ok,"load the locked world and bindings")
	var store:=Storage.new()
	var s:=open_room(store)
	if s.room==null:
		await close_session(s)
		quit(1)
		return
	var input:=TouchInput.new()
	input.attach(s)
	var wake:=s.opening
	var floor_point:=s.player.position
	check(wake!=null and wake.waking and not s.controller.active and not s.controller.shoot_ability.enabled and not s.state.has("gun"),"fresh player is prone, input locked, genuine shooting switched off")
	s.controller.shoot_ability.shot_fired.connect(watch_shot)
	input.fire(Vector2.DOWN)
	check(not s.controller.shoot_ability.try_fire(Vector2.DOWN,true),"unarmed direct shot rejected")
	var seen: Dictionary={}
	for i in 115:
		await physics_frame
		if wake.waking: seen[wake.body.authored_pose.frame]=true
	check(seen.size()>=5 and seen.has(0) and seen.has(7) and not wake.waking and s.controller.active,"original down, rising and final canonical idle poses run in sequence")
	check(shots==0 and s.player.position.distance_to(floor_point)<2 and store.payload.receipts.has(PlainsOpening.WAKE) and not store.payload.receipts.has(PlainsOpening.TAKE),"wake does not grant weapon or buffer a recoil")
	input.interact()
	await frames(3)
	check(not s.state.has("gun"),"interact at spawn cannot collect distant item")
	await close_session(s)
	s=open_room(store)
	input.attach(s)
	await frames(4)
	check(s.opening!=null and not s.opening.waking and s.controller.active and not s.controller.shoot_ability.enabled and s.opening.prompt.text!="我在哪？","profile saved before weapon returns to standing actor and unclaimed gun")
	s.controller.shoot_ability.shot_fired.connect(watch_shot)
	input.fire(Vector2.RIGHT)
	await frames(3)
	check(shots==0,"shoot input after rising but before claim remains inert")
	input.move(1)
	for i in 45:
		await physics_frame
		if s.player.position.x>=s.opening.position.x-5: break
	input.move(0)
	await frames(3)
	check(s.opening.can_reach() and "左杆 ↑" in s.opening.prompt.text and not s.sign_reader.hint.visible,"mobile approach exposes device-specific pickup near actual gun")
	store.writable=false
	var before:=store.revision
	input.interact()
	await frames(3)
	check(not s.state.has("gun") and not s.controller.shoot_ability.enabled and not s.acquisition.active and store.revision==before,"failed pickup save leaves weapon in the grass")
	input.move(1)
	await frames(35)
	input.move(0)
	check(s.opening.can_reach() and s.opening.prompt.visible,"save failure keeps the player in reach to retry")
	store.writable=true
	input.interact()
	await frames(3)
	check(s.state.has("gun") and s.controller.shoot_ability.enabled and store.payload.receipts.has(PlainsOpening.TAKE) and store.revision==before+1,"real touch interaction atomically grants ownership and unlocks shooting")
	check(s.acquisition.active and not s.controller.active,"after waking and taking the gun, the victory pose owns input")
	input.fire(Vector2.RIGHT)
	await frames(3)
	check(shots==0 and not s.opening.interact() and store.revision==before+1,"ceremony blocks firing and a second ground-weapon claim")
	if s.acquisition.active: await s.acquisition.finished
	check(s.controller.active and shots==0,"control returns without buffering the shot")
	input.fire(Vector2.RIGHT)
	await frames(3)
	check(shots==1,"right-thumb release emits a real projectile after pickup")
	before=store.revision
	await close_session(s)
	s=open_room(store)
	await frames(3)
	check(s.opening==null and not s.acquisition.active and s.controller.active and s.controller.shoot_ability.enabled and store.revision==before,"armed profile skips wake and ground item without writing another claim")
	await ground_contact(s)
	await close_session(s)
	await route_and_respawn()
	print("P01 OPENING failures=",failures," checks=",checks)
	quit(1 if failures else 0)
