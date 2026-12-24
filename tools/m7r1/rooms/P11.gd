## A score of timed touches on the laboratory's 60 Hz physics clock.
func _r1_jump(shot := Vector2.ZERO, delay := 11) -> void:
	var hold := 32
	touch.jump(true)
	if shot != Vector2.ZERO:
		await ticks(delay)
		touch.fire(shot.normalized())
		hold -= delay
	await ticks(hold)
	touch.jump(false)


func _r1_mark(label: String) -> void:
	var carrier = host.active.room.get_node("P11")
	cue("%s | %s +%s deck=%s" % [label,carrier.state,carrier.age,carrier.at])


func m7_p11() -> bool:
	return await _r1_west(true)


# Run with "bash tools/m7r1/run.sh miss" from d013.
func m7_miss() -> bool:
	return await _r1_west(false)


# Watch the separation, then deliberately leave the second shoulder late.
# At dt 512 the deck has been climbing for 40 ticks. Dropping the shot
# at dt 519 leaves the same jump short of the moving tail.
func _r1_west(assist: bool) -> bool:
	touch.move(-1)
	await ticks(50)
	_r1_mark("westbound")
	await _r1_jump()
	await ticks(82)
	touch.move(0)
	_r1_mark("approach")
	await ticks(16)
	touch.move(-1)
	await _r1_jump()
	await ticks(12)
	_r1_mark("shoulder")
	touch.move(0)
	await ticks(46)
	touch.move(-1)
	await _r1_jump(Vector2.DOWN)
	await ticks(32)
	_r1_mark("crest")
	await ticks(64)
	touch.move(0)
	_r1_mark("sight")
	await ticks(76)
	touch.move(-1)
	await ticks(12)
	_r1_mark("chase")
	await _r1_jump(Vector2.RIGHT if assist else Vector2.ZERO, 7)
	if not assist:
		await ticks(40)
		touch.move(0)
		_r1_mark("miss")
		var player = host.active.player
		return player.is_on_floor() and absf(player.position.y - 1026) < 1
	_r1_mark("catch")
	var carrier = host.active.room.get_node("P11")
	if carrier.state != "climb" or not host.active.player.is_on_floor(): return false
	if absf(host.active.player.position.y + 18 - carrier.at.y) > 4: return false
	await ticks(40)
	touch.move(0)
	await ticks(32)
	touch.move(-1)
	await ticks(27)
	_r1_mark("ashore")
	await _r1_jump()
	await ticks(20)
	touch.move(0)
	return await side("P10","d012",-1)


# Descend via the ledges. Opening the chest and collecting the coins
# are separate events. Check both before leaving the pillar foot.
func m7_p11_back() -> bool:
	var wallet := float(host.active.services.ledger().gold)
	touch.move(1)
	await ticks(245)
	touch.move(0)
	await ticks(34)
	_r1_mark("treasure")
	await use_chest()
	await ticks(30)
	if not host.active.state.value.receipts.has("income:scatter22_P11"): return false
	if host.active.services.ledger().gold != wallet + 5: return false
	touch.move(1)
	await _r1_jump()
	await ticks(12)
	_r1_mark("pillar")
	await _r1_jump(Vector2.LEFT)
	await ticks(31)
	_r1_mark("shelf")
	await _r1_jump(Vector2.LEFT)
	await ticks(36)
	_r1_mark("low")
	await _r1_jump(Vector2(-1,0.2))
	await ticks(18)
	_r1_mark("high")
	await _r1_jump(Vector2.LEFT)
	await ticks(18)
	_r1_mark("bank")
	await ticks(64)
	await _r1_jump(Vector2.DOWN)
	await ticks(32)
	touch.move(0)
	return await side("P12","d013",1)
