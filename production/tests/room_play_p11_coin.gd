extends SceneTree
## Exercise the d013 passage and native profile. Place only the approach to
## the recess and a lethal contact to isolate damage and pickup ordering.
const Host = preload("res://game/room_play/stage/host.gd")
const Replay = preload("res://game/room_play/replay.gd")
const Coin = preload("res://game/room_play/stage/p11_coin.gd")
const AT := Vector2(1896,946)
var host: Host
var slot := "field11_coin_%s" % Time.get_ticks_usec()
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label+" "+str(host.active.player.position) if is_instance_valid(host) else label)

func play(rows: Array) -> void:
	var replay := Replay.new()
	replay.commands = rows
	while true:
		replay.drive(host.active.controller.router,not host.crossing)
		await physics_frame
		if replay.segment == rows.size()-1 and not replay.remaining: break

func close() -> void:
	var s = host.active
	check(not host.crossing and not s.controller.has_pending_damage() and s.pending_defeats.is_empty()
		and s.pending_death.is_empty() and not s.state.storage.blocked,"no pending transaction")
	var state: WeakRef = weakref(s.state)
	var storage: WeakRef = weakref(s.state.storage)
	var player = s.player
	await s.audio_service.shutdown()
	host.queue_free()
	await process_frame
	await process_frame
	check(not is_instance_valid(s) and not is_instance_valid(player)
		and state.get_ref() == null and storage.get_ref() == null,"released session, player and ledger")

func open() -> void:
	host = Host.new()
	host.start_room = "P11"
	host.start_edge = "d013"
	host.scripted = true
	host.slot = slot
	root.add_child(host)
	if host.active == null:
		push_error("Cannot open P11 "+host.last_error)
		quit(1)
		return
	await play([[45,""]])

func revisit() -> void:
	await play([[65,"R"]])
	check(host.active.room.room_id == "P12" and not host.crossing,"exit to tower")
	await play([[65,"L"],[45,""]])
	check(host.active.room.room_id == "P11" and not host.last_error,"return to P11")

func verify_claimed() -> void:
	var s = host.active
	var coin: Coin = s.room.get_node("Coin11")
	check(coin.spent and coin.pickups.is_empty() and coin.feedback == 0 and s.services.ledger().gold == 5
		and s.state.value.receipts.has("income:"+Coin.CACHE) and s.state.value.receipts.has(Coin.PICKUP),
		"collected coin stays gone without replaying feedback")

func lethal_contact() -> void:
	var s = host.active
	var cycle: int = s.state.value.cycle
	s.player.reset_at(AT)
	var hit = load("res://game/combat/damage/damage_request.gd").new()
	hit.token = s.lifetime.token()
	hit.actor_epoch = s.lifetime.actor_epoch
	hit.health_epoch = s.controller.actor_resources.health.epoch
	hit.source_id = &"coin_test"
	hit.target_id = &"player"
	hit.event_id = &"hit_at_coin"
	hit.kind = hit.Kind.ENVIRONMENT
	hit.amount = s.controller.actor_resources.health.current
	check(s.policy.submit(hit),"queue damage on the contact tick")
	await play([[1,""]])
	check(s.controller.actor_resources.health.terminal,"lethal contact")
	await play([[220,""]])
	check(not host.crossing and host.active.state.value.cycle == cycle+1,"death and respawn")

func claim() -> void:
	var s = host.active
	var coin: Coin = s.room.get_node("Coin11")
	check(s.room.physical_action(Coin.CACHE) == null and not coin.source.visible,"ordinary E interaction removed")
	check(coin.pickups.size() == 1 and coin.pickups[0].amount == 5 and coin.pickups[0].position == AT
		and coin.source.position == AT and s.services.ledger().gold == 0,"unclaimed after exit and lethal contact")
	# A short jump in the gap draws the insect onto the leaf. Walk under it.
	s.player.reset_at(Vector2(1810,956))
	await play([[3,""],[1,"J"],[27,""],[13,"R"],[5,"E"]])
	print("near ",s.player.position)
	check(not coin.spent and not coin.touch and s.player.position.distance_to(AT) < coin.source.radius
		and s.services.ledger().gold == 0,"nearby interaction cannot collect")
	var revision: int = s.state.revision
	s.state.storage.blocked = true
	await play([[16,"R"]])
	check(coin.touch and not coin.spent and not coin.pickups[0].claimed and coin.feedback == 0
		and s.state.revision == revision and s.services.ledger().gold == 0
		and not s.state.value.receipts.has("income:"+Coin.CACHE) and not s.state.value.receipts.has(Coin.PICKUP),
		"write refusal leaves the coin visible and both receipts absent")
	s.state.storage.blocked = false
	await play([[20,""]])
	check(coin.spent and coin.pickups[0].claimed and coin.feedback == 1 and s.services.ledger().gold == 5
		and s.services.ledger().get("drops",{}).is_empty(),"retry on contact issues one heavy coin")
	var receipts: Dictionary = s.state.value.receipts
	check(receipts.get("income:"+Coin.CACHE,{}).get("revision") == revision+1
		and receipts.get(Coin.PICKUP,{}).get("revision") == revision+1 and s.state.revision == revision+1,
		"one revision despite repeated contact")

func run() -> void:
	await open()
	await revisit()
	await lethal_contact()
	await claim()
	await lethal_contact()
	verify_claimed()
	await revisit()
	verify_claimed()
	await close()
	await open()
	verify_claimed()
	await close()
	print("P11 coin checks=",checks," failures=",failures)
	quit(1 if failures else 0)
