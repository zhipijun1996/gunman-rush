extends SceneTree
## Component probes in the live stage. Positioning is explicit for individual
## interactions. Crossings and route replay are covered by the host suite.
const Host = preload("res://game/room_play/stage/host.gd")
const Visit = preload("res://game/room_play/stage/session.gd")
const Straw = preload("res://game/room_play/library/straw_screen.gd")
const RewardView = preload("res://game/room_play/views/rewards.gd")
var host: Host
var s: Visit
var failures := 0
var checks := 0
var slots := {}

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func frames(count: int) -> void:
	for _i in count: await physics_frame

func open(id: String, entry: String, profile := "") -> void:
	if host:
		s.room.loot.set_physics_process(false)
		await s.audio_service.shutdown()
		host.free()
		await physics_frame
	host = Host.new()
	host.start_room = id
	host.start_edge = entry
	host.scripted = true
	var key := id if profile.is_empty() else profile
	if not slots.has(key): slots[key] = "parts_%s_%s" % [key,Time.get_ticks_usec()]
	host.slot = slots[key]
	root.add_child(host)
	s = host.active
	if s == null:
		push_error(id + " failed to open: " + host.last_error)
		quit(1)
		return
	await frames(4)
	print(id," ",s.state.value.entry," revision ",s.state.revision," drops ",s.content_enemy_gold)

func stand(point: Vector2) -> void:
	s.player.reset_at(point)
	await frames(4)
	check(s.player.grounded_contact(),"stand at %s, got %s" % [point,s.player.position])

func use(also_fire := false) -> void:
	var router := s.controller.router
	if also_fire: router.request_action(&"shoot_release",Vector2.RIGHT)
	router.request_action(&"interact")
	await frames(2)

func damage(uid: String, amount: int) -> void:
	var actor: EnemyActor = s.room.enemies[uid]
	check(actor.damageable.receive_damage({"event_id":"hit_%d"%checks,"amount":amount,"source_faction":&"player",
		"target_actor_id":actor.damageable.actor_id,"target_epoch":actor.damageable.damage_epoch,"hit_direction":Vector2.RIGHT}),uid+" damage")
	check(s.policy.resolve_batch().size()==1,uid+" accepted")

func opening() -> void:
	await open("P01","wake")
	var lessons := s.room.get_children().filter(func(node): return node is Straw)
	check(lessons.size()==1,"one straw lesson")
	if lessons.size()!=1: return
	var lesson := lessons[0] as Straw
	check(lesson.porch_selected and lesson.actor==s.player and lesson.shutter_body==s.parts.parts.shutter,"loft on live lesson")
	check(s.opening.waking and not s.controller.active and not s.controller.shoot_ability.enabled,"unarmed wake")
	var gate := s.parts.parts.west
	check(gate.arch.visible and gate.wall.collision_layer==1 and not s.state.has("forest_slope_return_open"),"west locked")
	await frames(130)
	check(s.controller.active and s.state.has("p01_awake") and s.state.value.receipts.has("p01_wake"),"wake receipt")
	await stand(Vector2(790,986))
	s.state.storage.blocked = true
	await use(true)
	check(not s.state.has("gun") and not s.acquisition.active and not s.controller.shoot_ability.enabled,"gun write failure")
	s.state.storage.blocked = false
	await use(true)
	check(s.state.has("gun") and s.acquisition.active and not host.events.has("shot"),"gun and no same-frame shot")
	host.select(true)
	await frames(2)
	check(paused and not lesson.porch_selected and lesson.art.is_visible_in_tree() and not lesson._target_lit,
		"study keeps the unlit target during pickup")
	check(not gate.arch.visible and gate.wall.collision_layer==1,"study keeps the west gate shut")
	await frames(118)
	check(s.controller.active and s.controller.shoot_ability.enabled,"gun enabled")
	check(lesson._target_lit,"target lights when the lesson resumes")
	s.controller.router.request_action(&"shoot_release",Vector2.RIGHT)
	await frames(12)
	var progress := lesson.age
	host.select(false)
	check(gate.arch.visible and gate==s.parts.parts.west and gate.lift==0,"west gate unchanged on F6")
	check(lesson.porch_selected and lesson.age==progress and progress>0 and progress<.28,"F6 during live roll-up")
	check(lesson.actor==s.player and lesson.shutter_body==s.parts.parts.shutter and lesson.effects.is_visible_in_tree(),
		"same straw, sparks and actor after F6")
	await frames(18)
	check(host.events.count("shot")==1 and s.parts.parts.shutter.hp[0]==0,"live shot opens straw")
	await open("P01","wake")
	check(not is_instance_valid(lesson),"old lesson released on reload")
	check(s.opening==null and s.state.has("gun") and s.state.value.receipts.has("p01_take_sidearm"),"reload sidearm")
	check(s.parts.parts.shutter.hp[0]==1,"attempt screen reset")
	await open("P01","left","P01West")
	gate = s.parts.parts.west
	check(s.player.position.distance_to(Vector2(92,942))<1 and gate.arch.visible,"arrived inside the west recess")
	s.controller.router.set_move_axis(-1)
	await frames(26)
	s.controller.router.set_move_axis(0)
	await use()
	check(absf(s.player.position.x-42)<1 and gate.wall.collision_layer==1 and gate.lift==0
		and not s.state.has("forest_slope_return_open"),"plains side cannot release d223")
	# The low camera in the hollow used to put the west sign behind resonance.
	await stand(Vector2(344,1078))
	await frames(90)
	var plate := Rect2(gate._plains_caption()-Vector2(8,20),Vector2(112,28))
	var screen := gate.get_global_transform_with_canvas()*plate
	check(gate.get_viewport_rect().encloses(screen)
		and not host.game_hud.rows.get_global_rect().grow(8).intersects(screen),"west sign clears HUD in hollow")

func discovery() -> void:
	await open("P02","left")
	var id := "discover_p02_low_slope"
	check(not s.state.has(id) and s.passage_discoveries.size()==2,"hidden before approach")
	s.state.storage.blocked = true
	await stand(Vector2(290,1248))
	check(not s.state.has(id) and not s.room.get_meta("discovered"),"discovery write refused")
	s.state.storage.blocked = false
	await frames(2)
	check(s.state.has(id) and s.room.get_meta("discovered") and s.room.get_meta("tick_found")>0,"discovery receipt")
	var revision := s.state.revision
	await stand(Vector2(464,1248))
	check(s.state.revision==revision,"second approach no repeat")
	damage("bell",1)
	check(s.checkpoint(),"save injured bell")
	await open("P02","left")
	var bell: EnemyActor = s.room.enemies.bell
	check(bell.health.current==1 and bell.attack_behavior.state==&"ruffled","bell restored mid-interruption")
	check(s.state.has(id) and s.room.get_meta("tick_found")==-100,"discovery restored")
	s.state.storage.blocked = true
	damage("bell",1)
	check(not s.pending_defeats.is_empty() and s.services.ledger().drops.is_empty(),"defeat pending")
	s.state.storage.blocked = false
	await frames(65)
	check(s.pending_defeats.is_empty() and s.services.ledger().drops.size()==1 and s.services.ledger().drops.values()[0].amount==5,"cycle 1 bell award")
	await open("P02","left")
	check(s.room.enemies.bell.health.terminal and s.services.ledger().drops.size()==1,"defeat restored once")

func coins(id: String, entry: String, amount: int) -> void:
	await open(id,entry)
	var chest := s.parts.chest
	var view := reward_view()
	check(view.coin!=Vector2.ZERO and view.coin_amount==amount,"authored coin cue "+id)
	check(s.room.interaction_hosts.size()==1 and chest.amount==amount and not chest.visible,"single scatter")
	# Protect the approach from crossfire while isolating the wallet transaction.
	s.policy.spawn_protection = 3
	s.policy.protect_player()
	await stand(chest.position)
	s.state.storage.blocked = true
	await use()
	check(not chest.opened() and s.services.ledger().drops.is_empty() and s.room.get_meta("coins")==0
		and view.arrived<0,"blocked scatter retains coin cue")
	s.state.storage.blocked = false
	await use()
	check(chest.opened() and s.services.ledger().gold==0 and s.services.ledger().drops.size()==amount,"coins issued before pickup")
	s.state.storage.blocked = true
	await frames(58)
	check(s.services.ledger().gold==0 and s.services.ledger().drops.size()==amount,"blocked pickup")
	s.state.storage.blocked = false
	for unit: Dictionary in s.room.loot.pickups:
		if s.room.loot.can_collect(unit.id):
			s._collect(unit.id)
			break
	check(s.services.ledger().gold==1 and s.services.ledger().drops.size()==amount-1,"one coin committed")
	await open(id,entry)
	chest = s.parts.chest
	check(reward_view().coin==Vector2.ZERO,"no duplicate coin cue "+id)
	check(chest.opened() and s.room.get_meta("coins")==amount and s.services.ledger().gold==1 and s.services.ledger().drops.size()==amount-1,"partial purse restored")
	# Protect the approach from crossfire while isolating the wallet transaction.
	s.policy.spawn_protection = 3
	s.policy.protect_player()
	await stand(chest.position)
	await stand(chest.position + Vector2(-21,0))
	await stand(chest.position + Vector2(21,0))
	await stand(chest.position)
	await frames(15)
	check(s.services.ledger().gold==amount and s.services.ledger().drops.is_empty(),"whole purse")
	await use()
	check(s.services.ledger().gold==amount and s.services.ledger().drops.is_empty(),"no second payout")

func reward_view() -> RewardView:
	for child in s.room.get_children():
		if child is RewardView: return child
	return null

func retry_gear(id: String) -> void:
	var view := reward_view()
	check(view.gear!=Vector2.ZERO and view.gear_taken<0,"refused pickup stays visible "+id)
	var coin := view.coin
	s.acquisition.started.connect(func(kind: StringName, item: String):
		check(kind==&"gear" and item==id and view.gear==Vector2.ZERO and view.coin==coin,
			"world gear cleared before the close-up "+id), CONNECT_ONE_SHOT)
	s.state.storage.blocked = false
	await use()
	host.select(true)
	check(paused and s.acquisition.active and reward_view()==view and view.gear==Vector2.ZERO,
		"F6 cannot restore a claimed gear "+id)
	host.select(false)

func gear() -> void:
	var point := Vector2(786,956)
	await stand(point)
	await use()
	check(not s.state.value.receipts.has("wr_TG02") and s.state.value.gear_ids.carried.is_empty(),"gear requires W")
	var next := s.state.candidate()
	next.flags.append("W")
	check(s.state.commit(next,s.state.revision) and s.controller.traversal.has_capability(&"wall_climb"),"W synchronized")
	s.state.storage.blocked = true
	await use()
	check(s.state.value.gear_ids.carried.is_empty() and not s.acquisition.active,"blocked gear")
	await retry_gear("TG02")
	check(s.state.value.gear_ids.carried==["TG02"] and s.state.value.inventory.get("time_gear")==1 and s.acquisition.active,"TG02 committed")
	await frames(120)
	await open("P03","p02")
	check(s.state.value.receipts.has("wr_TG02") and s.room.get_meta("gear")==1 and s.services.ledger().gold==5,"gear and purse restored")
	check(reward_view().gear==Vector2.ZERO,"no TG02 cue on reload")
	await stand(point)
	await use()
	check(not s.acquisition.active and s.state.value.gear_ids.carried==["TG02"] and s.state.value.inventory.get("time_gear")==1,"unique gear")

func flight_and_death() -> void:
	damage("west",1)
	await frames(18)
	var saved: Dictionary = s.enemy_snapshot().west.flight
	check(s.checkpoint() and saved.age>0,"save fixed dive rest")
	await open("P03","p02")
	var actor: EnemyActor = s.room.enemies.west
	var current: Dictionary = s.enemy_snapshot().west.flight
	check(actor.health.current==1 and actor.attack_behavior.state==&"rest" and current.age>=saved.age,"fixed dive timer restored")
	damage("west",1)
	check(s.state.value.receipts.has("income:enemy:P03/west:cycle:1"),"first cycle")
	await frames(50)
	var hit := DamageRequest.new()
	hit.token = s.lifetime.token()
	hit.event_id = &"fatal"
	hit.source_id = &"test"
	hit.target_id = &"player"
	hit.amount = 100
	hit.actor_epoch = s.lifetime.actor_epoch
	hit.health_epoch = s.controller.actor_resources.health.epoch
	check(s.policy.submit(hit),"fatal damage proposal")
	await frames(180)
	s = host.active
	check(s.state.value.cycle==2 and not s.room.enemies.west.health.terminal,"new life restores finch")
	check(s.state.value.gear_ids.carried==["TG02"] and s.services.ledger().gold==5 and s.parts.chest.opened(),"death keeps unique awards")
	damage("west",2)
	check(s.state.value.receipts.has("income:enemy:P03/west:cycle:2") and s.services.ledger().drops.size()==4,"second cycle without losing first drops")

func mechanisms() -> void:
	var fixtures := s.parts.parts.devices
	check(fixtures.east_wind.wind_acceleration==2200 and fixtures.shaft_wind.wind_acceleration==2450,"both updrafts")
	check(s.room.enemies.size()==6 and s.enemy_snapshot().size()==4 and s.content_enemy_gold.size()==4,"practice targets excluded")
	await open("P19","top")
	var latch := s.parts.parts.latch
	check(not latch.lid.active and latch.step.collision_layer==0,"plate clear")
	s.player.reset_at(Vector2(149,702))
	await frames(4)
	check(latch.plate.sent_occupied and latch.lid.active and latch.travel>0 and latch.step.collision_layer==0,"pressure opens lid without early step")
	await frames(12)
	check(latch.travel==1 and latch.step.collision_layer==1,"deployed step")
	damage("road",1)
	check(s.checkpoint() and s.state.value.mechanisms.is_empty(),"no permanent plate")
	await open("P19","top")
	latch = s.parts.parts.latch
	check(not latch.lid.active and latch.step.collision_layer==0 and s.room.enemies.road.health.current==8,"fresh latch and persisted patrol")

func run() -> void:
	await opening()
	await discovery()
	await coins("P03","p02",5)
	await gear()
	await flight_and_death()
	await coins("P05","right",6)
	await mechanisms()
	await finish()

func finish() -> void:
	await s.audio_service.shutdown()
	host.free()
	for slot: String in slots.values():
		check(not FileAccess.file_exists("user://plains_m13_%s.json.corrupt"%slot),"no corrupt intermediary " + slot)
		for suffix in ["",".backup",".tmp",".corrupt"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://plains_m13_%s.json%s"%[slot,suffix]))
	print("Plains world parts checks=",checks," failures=",failures)
	quit(int(failures>0))
