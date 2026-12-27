extends SceneTree
## Exercise the installation boundary without booting a campaign or profile.
const Setup = preload("res://game/room_play/library/setup.gd")
const Bell = preload("res://game/room_play/library/bell.gd")
const Views = preload("res://game/room_play/views/setup.gd")
const Dive = preload("res://game/room_play/library/fixed_dive.gd")
const Sentry = preload("res://game/room_play/library/interruptible_sentry.gd")
class Room extends FixedWorldRoom:
	func _ready() -> void: pass
	func _draw() -> void: pass

var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func source(id: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://rooms/play/" + id + ".json"))

func build(data: Dictionary, entry: String, setup: Setup, visible := false) -> OrdinaryRoomSession:
	var session := OrdinaryRoomSession.new()
	root.add_child(session)
	session.set_physics_process(false)
	var room := Room.new()
	session.room = room
	session.state.value = {"services":WorldServices.empty_ledger(), "story_hosts":{}}
	session.services.state = session.state
	room.services = session.services
	room.room_id = data.id
	room.region_id = "windchime_plains"
	room.set_meta("entry",entry)
	room.set_meta("capture",visible)
	room.set_meta("tick",0)
	session.add_child(room)
	check(setup.before_terrain(session,data,func(_name): pass,"") == "", "placement validation")
	var player: PlayerMotor = load("res://game/player/player.tscn").instantiate()
	player.position = FixedWorldProvider.point(data.entrance[entry])
	room.add_child(player)
	session.player = player
	session.controller = player.get_node("Controller")
	check(setup.bind_player() == "", "bind player")
	var policy := FrameDamagePolicy.new()
	session.policy = policy
	policy.lifetime = session.lifetime
	room.element_policy = policy
	room.add_child(policy)
	policy.register_player_controller(session.controller)
	policy.register_target(&"player", session.controller.actor_resources.health, true)
	check(setup.install() == "", "room install")
	return session

func damage(session: OrdinaryRoomSession, actor: EnemyActor, token: String) -> void:
	var context := {"event_id":token,"amount":1,"source_faction":&"player","target_actor_id":actor.damageable.actor_id,
		"target_epoch":actor.damageable.damage_epoch,"hit_direction":Vector2.RIGHT}
	check(actor.damageable.receive_damage(context), "damage was proposed")
	check(session.policy.resolve_batch().size() == 1, "one committed hit")

func run() -> void:
	for id in ["P01", "P02", "P03"]:
		check(Setup.validate(source(id)) == "", "valid room " + id)
	var mismatch := source("P03")
	mismatch.enemies[0].id = "plains_sentry"
	check(not Setup.validate(mismatch).is_empty(), "wrong base")
	mismatch = source("P03")
	mismatch.enemies[0].skin = "bell"
	check(not Setup.validate(mismatch).is_empty(), "wrong skin")
	mismatch = source("P03")
	mismatch.enemies[1].uid = mismatch.enemies[0].uid
	check(not Setup.validate(mismatch).is_empty(), "duplicate uid")
	mismatch = source("P03")
	mismatch.enemies[0].params.below = -1
	check(not Setup.validate(mismatch).is_empty(), "negative range")
	mismatch = source("P02")
	mismatch.enemies[0].params.patrol.reverse()
	check(not Setup.validate(mismatch).is_empty(), "backwards patrol")
	mismatch = source("P02")
	mismatch.enemies[0].params.typo = true
	check(not Setup.validate(mismatch).is_empty(), "unknown tuning")
	mismatch = source("P01")
	mismatch.devices[0].closed_on = ["absent"]
	check(not Setup.validate(mismatch).is_empty(), "invalid gate entry")
	var opening := Setup.new()
	var session := build(source("P01"), "wake", opening)
	var screen := opening.shutter
	check(screen == session.room.element_runtime.nodes[screen.element_id], "registered breakable")
	check(not opening.drive(0) and opening.drive(300), "real wake duration")
	var packet := {"controller":session.controller,"collider":screen.pieces[0],"hit_point":screen.bounds.get_center(),
		"attack_kind":"explosion","source_faction":"player","packet_id":"proof"}
	check(not screen.mechanism_shot(packet), "no explosion")
	packet.attack_kind = "shot"
	check(screen.mechanism_shot(packet) and screen.pieces[0].collision_layer == 0, "accepted hit opens")
	check(not screen.mechanism_shot(packet), "no double commit")
	session.room.element_runtime.reset_section("main")
	check(screen.pieces[0].collision_layer == 1, "attempt reset")
	session.free()
	opening = Setup.new()
	session = build(source("P01"), "right", opening)
	check(opening.observe().screen and opening.observe().gun, "re-entry policy")
	session.free()
	var combined := source("P02")
	var dive: Dictionary = source("P03").enemies[1]
	dive.uid = "relocated"
	dive.params.speed = 300
	dive.params.warning_frames = 42
	dive.skin = "native"
	combined.enemies.append(dive)
	combined.enemies.append({"uid":"plain","id":"plains_sentry","x":150,"y":300})
	session = build(combined,"left",Setup.new())
	var bird: EnemyActor = session.room.enemies.relocated
	var guard: EnemyActor = session.room.enemies.bell
	var native: EnemyActor = session.room.enemies.plain
	check(bird.attack_behavior is Dive and bird.motor.visible, "same diver behavior in another room and skin")
	check(guard.attack_behavior is Sentry and not guard.motor.visible, "sentry skin")
	check(native.definition.projectile_speed == 240 and native.health.capacity == 14 and not native.attack_behavior is Sentry, "unchanged native defaults")
	check(bird.definition.attack_speed == 300 and is_equal_approx(bird.definition.telegraph_duration,.7), "instance tuning")
	check(EnemyFactory.definition_for_behavior(&"diver").attack_speed == 620, "resource unchanged")
	session.player.position = guard.motor.position
	guard.physics_tick(1./60)
	check(guard.attack_behavior.state == &"telegraph", "engaged")
	damage(session,guard,"interrupt")
	check(guard.attack_behavior.state == &"ruffled" and guard.attack_behavior.interrupted == 1, "accepted interrupt")
	damage(session,bird,"wound")
	check(bird.attack_behavior.state == &"rest", "rest after wound")
	damage(session,bird,"defeat")
	check(bird.attack_behavior.state == &"down" and bird.motor.collision_layer == 0, "defeated")
	session.free()
	test_defaults()
	await test_devices()
	await test_bells("P02", false)
	await test_bells("P02", true)
	await test_bells("P03", true)
	await test_pickup_cue()
	print("Room play library checks ",checks,", failures ",failures)
	quit(1 if failures else 0)

func test_devices() -> void:
	var sample := source("P03")
	sample.enemies = []
	sample.devices = []
	for i in Setup.Devices.SUPPORTED.size():
		var definition: String = Setup.Devices.SUPPORTED[i]
		sample.devices.append({"uid":"fixture_%s"%i,"id":definition,"x":120+i%4*300,"y":450+floori(i/4.)*320})
	var problem := Setup.validate(sample)
	check(problem == "", "official device catalog " + problem)
	if problem: return
	var setup := Setup.new()
	var session := build(sample,"p02",setup)
	for row in sample.devices:
		check(setup.devices.has(row.uid), "installed " + row.id)
	session.free()
	for id in ["P02","P03"]:
		var data := source(id)
		data.enemies = []
		var entry := "left" if id == "P02" else "p02"
		var origin := FixedWorldProvider.point(data.entrance[entry])
		data.devices = [
			{"uid":"pad","id":"switch.pressure","x":origin.x,"y":origin.y+26,"params":{
				"release_hold_s":.05,"links":[{"output":"active","target":"spikes","input":"set_active"}]}},
			{"uid":"spikes","id":"hazard.retracting_spikes","x":600,"y":origin.y,"params":{"mode":"signal","w":144}},
			{"uid":"updraft","id":"zone.environment","x":150,"y":origin.y-60,"params":{"wind_acceleration":800}},
			{"uid":"seed","id":"platform.windchime_dandelion","x":800,"y":origin.y-100}
		]
		var bad := data.duplicate(true)
		bad.devices[0].params.links[0].input = "open"
		check(Setup.validate(bad).contains("signal_port_invalid"),"wrong signal port")
		bad = data.duplicate(true)
		bad.devices[1].params.w = -1
		check(not Setup.validate(bad).is_empty(),"invalid dimensions")
		bad = data.duplicate(true)
		bad.devices[2].params.id = "bad"
		check(not Setup.validate(bad).is_empty(),"overridden ID")
		setup = Setup.new()
		session = build(data,entry,setup)
		var spikes: WorldRetractingSpikes = setup.devices.spikes
		var pad: WorldPressurePlate = setup.devices.pad
		var wind: WorldEnvironmentZone = setup.devices.updraft
		var deck: WorldDandelionPlatform = setup.devices.seed
		check(not spikes.target and not pad.active and spikes.bounds.size.x == 144,"rest state " + id)
		check(wind.wind_at(wind.bounds.get_center()) == Vector2.UP*800 and wind.wind_at(origin) == Vector2.ZERO,"wind field " + id)
		for i in 16: await physics_frame
		check(pad.sent_occupied and spikes.target and spikes.phase == "warning","real player on pressure plate " + id)
		check(deck.motion_clock > 0 and setup.observe().devices.has("seed"),"moving carrier " + id)
		session.controller.router.set_jump_held(&"keyboard_mouse",true)
		for i in 12: await physics_frame
		check(not pad.sent_active and not spikes.target,"release " + id)
		session.room.element_runtime.reset_section("main")
		check(not pad.active and spikes.phase == "retracted" and deck.motion_clock == 0,"reset " + id)
		session.free()

func test_defaults() -> void:
	var data := source("P02")
	data.enemies = []
	for id in EnemyBehaviorRegistry.behavior_ids():
		if EnemyBehaviorRegistry.validation_family(id) != &"base": continue
		data.enemies.append({"uid":"spawn-"+String(id),"id":String(id),"x":400+80*data.enemies.size(),"y":500})
	var session := build(data,"left",Setup.new())
	for row in data.enemies:
		var actors := session.room.creatures if row.id == "shell_beetle" else session.room.enemies
		check(actors.has(row.uid) and actors[row.uid].definition.behavior_id == row.id,"native spawn " + row.id)
	session.free()
	data.enemies = [{"uid":"unknown","id":"made_up","x":150,"y":100}]
	check(not Setup.validate(data).is_empty(), "unregistered behavior")
	data.enemies[0].id = "gear_overseer"
	check(not Setup.validate(data).is_empty(), "boss is not a point-placement enemy")
	data.enemies[0].id = "shell_beetle"
	data.enemies[0].escape_path = [[1,2]]
	check(not Setup.validate(data).is_empty(), "invalid shell path")

func test_bells(id: String, pair: bool) -> void:
	var data := source(id)
	if pair:
		data.enemies = []
		for side in [-1,1]:
			var row: Dictionary = source("P02").enemies[0]
			row.uid = "early" if side < 0 else "late"
			row.x = 400 + 100 * side
			row.y = 200
			row.params = {"patrol":[row.x-80,row.x+80],"track":.2 if side < 0 else .8,"warning":.6 if side < 0 else 1.6}
			data.enemies.append(row)
	var session := build(data,"left" if id=="P02" else "p02",Setup.new(),true)
	var room := session.room
	var scenery = Views.DETAILS[data.view].new()
	room.add_child(scenery)
	scenery.setup(room,session.player,session.controller,data)
	if id == "P02":
		var previous := root.canvas_transform
		root.canvas_transform = Transform2D(0.0, Vector2(-1800, -650))
		scenery.t = 0
		check(scenery._visible_field() == FixedWorldProvider.rect(data.bounds),"first draw ignores stale exit camera")
		scenery.t = 1
		check(scenery._visible_field().position.x >= 1800,"later frames respect camera")
		root.canvas_transform = previous
	var skins := {}
	var rendered := {}
	for node in room.find_children("*","Node2D",true,false):
		if node is Bell:
			var key := String(node.attack.source_id)
			skins[key] = node
			node.draw.connect(func(): rendered[key] = true)
			check(not node.dawn,"unmounted scenery enabled the finished sentry " + id + key)
			check(node.is_visible_in_tree() and node.adult == room.enemies[key],"visible owner " + id + key)
			if id == "P02":
				check(node.get_parent() == scenery and node.get_index() < scenery.foreground.get_index(),"behind muzzle flash")
			else:
				check(node.get_parent() == room,"no canal dependency")
	check(skins.size() == data.enemies.size(),"one skin per sentry in " + id)
	session.player.position = Vector2(400,200) if pair else room.enemies.bell.motor.position
	for actor: EnemyActor in room.enemies.values():
		actor.physics_tick(1./60.)
		check(actor.attack_behavior.state == &"telegraph","real warning " + id)
		actor.physics_tick(.4 if pair else .975)
	if pair:
		check(is_equal_approx(skins.early.charge_progress(),2./3.) and is_equal_approx(skins.late.charge_progress(),.25),"independent warning durations")
		check(is_equal_approx(skins.early.lock_progress(),.5) and skins.late.lock_progress() < 0,"independent aim locks")
	else:
		check(is_equal_approx(skins.bell.charge_progress(),.975/1.1) and is_equal_approx(skins.bell.lock_progress(),.5),"original P02 timing")
	await process_frame
	await process_frame
	check(rendered.size() == data.enemies.size(),"drawn sprites " + id)
	if pair:
		damage(session,room.enemies.early,"interrupt_one")
		check(skins.early.lock_progress() < 0 and skins.early.hurt_at == 0 and skins.late.hurt_at < 0,"per-instance interruption")
	session.free()

func test_pickup_cue() -> void:
	var setup := Setup.new()
	var session := build(source("P01"),"wake",setup)
	var pickup := setup.opening
	ProjectileImpact.box(session.room,Rect2(700,1004,180,10),1)
	session.player.position = pickup.position
	check(setup.drive(300),"wake before reminder")
	for i in 5: await physics_frame
	check(pickup.prompt and pickup.attention == 0,"pickup at rest")
	var router := session.controller.router
	router.set_aim(&"keyboard_mouse", Vector2.RIGHT)
	router.request_action(&"jump")
	var release_cue: Setup.Pickup.ReleaseCue
	for child in pickup.get_children():
		if child is Setup.Pickup.ReleaseCue: release_cue = child
	release_cue._physics_process(1./60.)
	check(pickup.attention == 0 and pickup.prompt,"jump after aiming is not a release")
	await physics_frame
	check(session.player.velocity.y < 0 and pickup.attention == 0,"real controller still receives the jump")
	router.set_jump_held(&"keyboard_mouse",false)
	for i in 110:
		await physics_frame
		if pickup.prompt: break
	check(pickup.prompt and pickup.attention == 0,"return to pickup after jump")
	router.primary_release(Vector2.RIGHT)
	release_cue._physics_process(1./60.)
	check(pickup.attention == .32 and pickup.gesture_age == .08,"release pulse before controller tick")
	await physics_frame
	check(pickup.attention > 0 and not session.controller.shoot_ability.enabled and not setup.observe().screen,"unarmed release only pulses prompt")
	session.free()
