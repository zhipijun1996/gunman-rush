func m7_p11_board(x: float, y: float) -> bool:
	for n in 170:
		for deck: WorldCarrierSurface in host.active.room.get_node("P11").decks:
			if absf(deck.position.x-x)<40 and absf(deck.position.y-y)<3:
				cue("incoming "+str(deck.position))
				return true
		await physics_frame
	return false

func m7_p11() -> bool:
	if not await stand(750) or not await walk(2932): return false
	if not await m7_p11_board(2725,830): return false
	touch.jump(true)
	if not await walk(2770): return false
	touch.jump(false)
	for n in 430:
		var pos := host.active.player.position
		if pos.x < 2020 and pos.y > 618 and host.active.player.is_on_floor():
			cue("exchange")
			touch.move(-1)
			await ticks(14)
			touch.jump(true)
			await ticks(11)
			touch.fire(Vector2.RIGHT)
			await ticks(8)
			touch.jump(false)
			if not await walk(1590): return false
			for frame in 80:
				if host.active.player.is_on_floor() and host.active.player.position.y <= 558: break
				await physics_frame
			cue("western carrier")
			if not await walk(1026) or not await stand(530): return false
			cue("cut")
			if not await jump(721,500,Vector2.RIGHT,14): return false
			if not await walk(65): return false
			return await side("P10","d012",-1)
		await physics_frame
	return false

func m7_p11_back() -> bool:
	if not await stand(500) or not await walk(760): return false
	if not await jump(1150,530,Vector2.LEFT,11): return false
	if not await walk(1430): return false
	if not await jump(1740,702,Vector2.LEFT,11): return false
	cue("catch")
	await use_chest()
	await ticks(36)
	if not await walk(1800): return false
	if not await m7_p11_board(1910,676): return false
	touch.jump(true)
	if not await walk(1945): return false
	touch.jump(false)
	for n in 450:
		var pos := host.active.player.position
		if pos.x > 2710 and pos.y < 744 and host.active.player.is_on_floor():
			cue("return to bank")
			if not await jump(3100,750,Vector2.LEFT,11): return false
			return await side("P12","d013",1)
		await physics_frame
	return false
