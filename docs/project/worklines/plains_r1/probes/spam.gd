func m7_demo() -> bool:
	touch.move(-1)
	for j in range(19):
		if host.active.room.room_id != "P11": break
		touch.jump(true)
		await ticks(12)
		touch.fire(Vector2.DOWN)
		await ticks(25)
		touch.jump(false)
		await ticks(34)
	touch.move(0)
	return true
