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
			var mode := OS.get_environment("M7_CAP_TEST")
			if mode == "edge":
				if not await walk(1490): return false
				cue("inner edge")
				for j in 820:
					if not host.active.player.is_on_floor(): return false
					await physics_frame
				cue("full western loop")
				return true
			if not await walk(1590): return false
			for frame in 80:
				if host.active.player.is_on_floor() and host.active.player.position.y <= 558: break
				await physics_frame
			cue("western carrier")
			for t in 500:
				var p := host.active.player.position
				if not host.active.player.is_on_floor(): return false
				if mode == "around":
					if p.x < 980 and p.y >= 422:
						cue("around")
						if not await jump(705,500) or not await walk(60): return false
						return await side("P10","d012",-1)
				elif p.x <= int(mode)+10:
					return await m7_p11_cap_drop(int(mode))
				await physics_frame
			return false
		await physics_frame
	return false

func m7_p11_cap_drop(target: int) -> bool:
	cue("drop")
	await descend()
	await ticks(35)
	var hero := host.active.player
	var start := hero.position
	cue("land normal " + str(hero.get_floor_normal()))
	var flat := absf(start.x-target)<8 and absf(start.y-214)<1
	for n in 70:
		if not hero.is_on_floor() or hero.position.distance_to(start) > 0.1: return false
		flat = flat and hero.get_floor_normal().is_equal_approx(Vector2.UP)
		await physics_frame
	cue("still normal " + str(hero.get_floor_normal()))
	touch.jump(true)
	await ticks(8)
	touch.jump(false)
	cue("jump")
	return flat and not hero.is_on_floor() and hero.position.y < start.y-40
