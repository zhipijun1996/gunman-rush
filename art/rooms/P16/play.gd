extends "../plains_intro/v29/side_play.gd"

func play_room() -> void:
	var room:=host.active
	var chest:=FixedWorldProvider.point(host.active_doc.entities.coin20_P16.properties.position)
	var fragment:=FixedWorldProvider.point(host.active_doc.sites.wr_P16_primary.at)
	var entrance:=FixedWorldProvider.point(host.active_doc.exits.d009.spawn)
	var gold:int=room.services.ledger().gold
	var shards:=int(room.state.value.inventory.get("health_shard",0))
	if not await walk_to(chest.x-23) or not await land(chest.y): return
	await wait_ticks(18)
	still("decision")
	if not await open_cash_box("coin20_P16",40): return
	if not check(room.services.ledger().gold==gold+40 and int(room.state.value.inventory.get("health_shard",0))==shards,"open the larger chest independently of the fragment"): return
	await wait_ticks(24)
	mark("fragment_approach")
	if not await walk_to(fragment.x) or not await land(fragment.y): return
	await wait_ticks(14)
	still("reward")
	if not await take_major_reward("health_fragment","HP01"): return
	if not check(int(room.state.value.inventory.health_shard)==shards+1,"take the separate life fragment on the dry bench"): return
	await wait_ticks(8)
	if not await walk_to(fragment.x+55): return
	mark("fragment_walk")
	if not await walk_to(entrance.x) or not await land(entrance.y): return
	touch.jump(true)
	if not await crossing_into("P02","d009") or not await land(float(host.active_doc.exits.d009.spawn[1])): return
	await wait_ticks(18)
	mark("returned")
