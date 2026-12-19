# Ascend with W, but keep the capacity grille shut. Board from the last step.
func m7_p10_east() -> bool:
	if not await stand(2927) or not await jump(730,2792,Vector2(1,.45),21): return false
	if not await walk(568): return false
	for n in 90:
		for board: WorldCarrierSurface in host.active.room.get_node("P10").shoes:
			if absf(board.position.x-574)<6 and absf(board.position.y-2597)<3:
				cue("return carrier")
				if not await jump(420,2572,Vector2.DOWN,14): return false
				for frame in 330:
					await physics_frame
					if host.active.player.is_on_floor() and host.active.player.position.y < 1950:
						cue("upper deck")
						if not await jump(395,1870): return false
						if not await walk(680) or not await jump(974,2000,Vector2.LEFT,11): return false
						return await side("P11","d012",1)
				return false
		await physics_frame
	return false
