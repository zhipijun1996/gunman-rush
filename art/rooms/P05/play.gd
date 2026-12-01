extends "res://tests/plains_p05.gd"
## P04's west border is the setup point. Every visible step and door uses touch.
func route() -> void:
	if not verify(await preload("res://tests/plains_start_input.gd").take_ground_gun(host),"pick up the first gun"): return
	host.enter_room("P04","d004")
	await ticks(10)
	if not verify(await side("P05","d004",-1) and await stand(700),"cross onto the old road"): return
	if not verify(await walk(1308) and await stand(819),"reach the fork overlooking the lower forest road"): return
	print("REVIEW_BEGIN ",Engine.get_process_frames())
	await ticks(25)
	if not verify(await walk(1237) and await jump(1148,719) and await jump(1100,613),"leave the forest fork for the spring ledge"): return
	if not verify(await ordinary_jump_stays(613),"preview the ordinary jump before engaging the spring"): return
	if not verify(await ride_kicker(),"catch the shoulder, then reach the summit"): return
	if not verify(await walk(898),"line up with the real north opening"): return
	touch.jump(true)
	if not verify(await cross("P06","d005") and await stand(1638),"emerge on the mill receiving plank"): return
	await ticks(25)
	print("REVIEW_END ",Engine.get_process_frames())
