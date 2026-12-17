func m7_demo() -> bool:
	touch.move(1)
	await ticks(249)
	touch.move(0)
	await ticks(20)
	touch.interact()
	await ticks(110)
	touch.move(1)
	for j in range(15):
		if host.active.room.room_id != "P11": break
		touch.jump(true)
		await ticks(12)
		touch.fire(Vector2.DOWN)
		await ticks(25)
		touch.jump(false)
		await ticks(23)
	touch.move(0)
	return true
