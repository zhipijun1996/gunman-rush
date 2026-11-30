extends "../plains_intro/v29/side_play.gd"

func play_room() -> void:
	var room:=host.active
	var purse:=FixedWorldProvider.point(host.active_doc.sites.coin20_P16.at)
	var fragment:=FixedWorldProvider.point(host.active_doc.sites.wr_P16_primary.at)
	var entrance:=FixedWorldProvider.point(host.active_doc.exits.d009.spawn)
	var gold:int=room.services.ledger().gold
	var shards:=int(room.state.value.inventory.get("health_shard",0))
	if not await walk_to(purse.x) or not await land(purse.y): return
	await wait_ticks(18)
	still("decision")
	await interact()
	if not check(room.services.ledger().gold==gold+40 and int(room.state.value.inventory.get("health_shard",0))==shards,"search only the old purse"): return
	await wait_ticks(24)
	if not await walk_to(fragment.x) or not await land(fragment.y): return
	await wait_ticks(14)
	still("reward")
	await interact()
	if not check(int(room.state.value.inventory.health_shard)==shards+1,"take the separate life fragment on the dry bench"): return
	await wait_ticks(32)
	if not await walk_to(entrance.x) or not await land(entrance.y): return
	touch.jump(true)
	if not await crossing_into("P02","d009") or not await land(float(host.active_doc.exits.d009.spawn[1])): return
	await wait_ticks(18)
	mark("returned")
