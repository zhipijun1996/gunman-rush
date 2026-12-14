extends "play.gd"
## Frames 03–04 provide the two stopping positions on the horizontal search.
## The final comparison exercises the existing deliberate drop-through input.
func run() -> void:
	configure_capture()
	await start_concept_host()
	if not await room_at("P10","d014",2927):
		await finish()
		return
	record("whole")
	await ticks(18)
	# At 960x540 the camera scrolls between frames. Transforming by fixed
	# ledges puts frame 03 at x~975 and frame 04 at x~515 (within one body).
	# Follow those landmarks rather than treating desktop wall time as physics time.
	touch.move(-1)
	touch.jump(true)
	await ticks(13)
	touch.fire(Vector2(-1,-0.48))
	await ticks(12)
	touch.jump(false)
	touch.move(0)
	await ticks(65)
	if not proof(await stand(2927),"first opposite recoil lands on the real receiving bank"):await finish();return
	if not proof(await walk(975) and await stand(2927),"frame 03: same right edge of the arrival at x975"):await finish();return
	mark("03 missed step")
	if not proof(await walk(515),"walk left beneath the brake bank in search of another route"):await finish();return
	await ticks(32)
	mark("04 lower passage x515")
	touch.move(1)
	for i in 150:
		await physics_frame
		if host.active.room.room_id!="P10" or host.active.player.position.x>=790:break
	touch.move(0)
	await ticks(75)
	var old:=OS.get_environment("P10_INTAKE_BEFORE")=="1"
	mark("after reversing direction, without a downward input")
	if old:
		proof(host.active.room.room_id=="P06","old horizontal search exits by mistake through d014")
		await finish()
		return
	if not proof(host.active.room.room_id=="P10" and await stand(2927),"horizontal search stays on the flush intake floor"):await finish();return
	if not proof(await walk(1000) and await stand(2927),"walk straight across the actual hatch to the far side without leaving"):await finish();return
	if not proof(await walk(842) and await stand(2927),"walk back onto the visible grated mouth"):await finish();return
	await ticks(45)
	if not proof(host.active.room.room_id=="P10","waiting on the grate stays in the mill"):await finish();return
	await drop_input()
	if not proof(await cross("P06","d014") and await stand(82),"intentionally drop through the grate into the original P06 receiver"):await finish();return
	record("done")
	await finish()
