extends Node2D
## The catalog owns the amount and issue ID. Only physical contact can claim
## this stationary coin, and both receipts commit with the wallet update.
const CACHE := "scatter22_P11"
const PICKUP := "income:pickup:drop_" + CACHE
var session: OrdinaryRoomSession
var source: WorldCoinChest
var pickups: Array[Dictionary] = []
var touch := false
var feedback := 0
var spent := false
var _shape := CircleShape2D.new()

static func install(host: OrdinaryRoomSession) -> void:
	var coin = new()
	coin.name = "Coin11"
	coin.z_index = 2
	host.room.add_child(coin)
	coin._setup(host)

func _setup(host: OrdinaryRoomSession) -> void:
	session = host
	source = host.room.physical_action(CACHE) as WorldCoinChest
	# Removing the interaction is essential. Hiding it alone still accepts E.
	if source:
		host.room.interaction_hosts.erase(source)
		source.hide()
		source.set_process(false)
	if not source or source.issue_id != CACHE or source.amount != PlainsLootMotion.HIGH_COIN:
		push_error("P11 requires its locked five-coin source")
		spent = true
		return
	spent = source.opened() or host.state.value.receipts.has(PICKUP)
	session.policy.batch_resolved.connect(_report)
	if spent: return
	var token := {"id":CACHE,"kind":"coin","amount":source.amount,"position":source.position,
		"claimed":false,"loot_motion":true,"loot_settled":true}
	_shape.radius = PlainsLootMotion.radius(token)
	pickups.append(token)
	var visual := PlainsStageVisual.new()
	visual.configure(self)
	add_child(visual)
	# Observe pending contacts (900+) before the policy resolves them (1000).
	process_physics_priority = 990

func _report(_results: Array[DamageResult]) -> void:
	var receipts: Dictionary = session.state.value.receipts
	session.room.set_meta("detail_trace",{"coin":"collected" if spent else "waiting",
		"coin_x":source.position.x,"coin_y":source.position.y,"touch":touch,"feedback":feedback,
		"issued":receipts.has("income:"+CACHE),"picked":receipts.has(PICKUP)})

func global_player_position() -> Vector2:
	return session.player.global_position

func _physics_process(_delta: float) -> void:
	touch = false
	if spent or not session.lifetime.active or not session.controller.active: return
	var at := source.position
	var body := session.player.get_node("CollisionShape2D") as CollisionShape2D
	var target := Transform2D(0.0,to_global(at))
	if not body.shape.collide(body.global_transform,_shape,target): return
	var ray := PhysicsRayQueryParameters2D.create(body.global_position,target.origin,1,[session.player.get_rid()])
	if not get_world_2d().direct_space_state.intersect_ray(ray).is_empty(): return
	touch = true
	if not _redeem(at): return
	spent = true
	pickups[0].claimed = true
	pickups[0].claimed_position = at
	feedback += 1
	GameAudio.cue(session.player,&"coin")
	session.player.get_node("PlayerFeedback").reward_received(global_player_position(),false)

func _redeem(at: Vector2) -> bool:
	if session.controller.actor_resources.health.terminal or session.controller.has_pending_damage(): return false
	if not session.pending_defeats.is_empty() or not session.pending_death.is_empty(): return false
	var state := session.state
	if source.opened() or state.value.receipts.has(PICKUP): return false
	var cache := source.cache
	var requires: Array = cache.get("requires",[]).duplicate()
	requires.append_array(cache.get("completion_requires",[]))
	var rules := {"requires":requires,"excludes":cache.get("excludes",[])}
	var valid := session.content_catalog.condition_match(rules,state.value.flags,session.services.ledger().equipped)
	if not valid.ok or not valid.matches: return false
	var units := WorldCoinDrops.create_units(source.issue_id,source.amount,at,at,session.room.room_id)
	if units.size() != 1 or units[0].amount != PlainsLootMotion.HIGH_COIN: return false
	var revision := state.revision
	var next := session.services.drop_candidate(state.candidate(),source.issue_id,units)
	if next.is_empty(): return false
	next = session.services.collect_coin_candidate(next,units[0].id)
	return not next.is_empty() and state.commit(next,revision)
