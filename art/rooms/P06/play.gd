extends "res://tests/plains_p06.gd"
## Enter across the vertical seam, operate the mill feed clutch and reach the scales.
func run() -> void:
	await start_host()
	await film()
	await stop_host()
	for suffix in ["",".bak",".backup",".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+suffix))
	print("P06_REVIEW failures=",failures)
	quit(1 if failures else 0)

func film() -> void:
	if not verify(await preload("res://tests/plains_start_input.gd").take_ground_gun(host),"pick up the first gun"): return
	host.enter_room("P05","d005")
	await ticks(14)
	print("REVIEW_BEGIN ",Engine.get_process_frames())
	touch.jump(true)
	if not verify(await cross("P06","d005") and await stand(1638),"arrive by the field door"): return
	if not verify(await feed_hoist(),"introduce the grain carrier by physically engaging the clutch"): return
	if not verify(await walk(1450) and await stand(1293),"drop into the weighing floor"): return
	if not verify(await jump_onto_pan(1540,balance.carriers[1]) and await loaded_transfer(),"load one scale to lift the other pan"): return
	if not verify(await walk(1583) and await jump(1700,834,Vector2(-.3,1),16),"recoil onto the town bridge"): return
	await ticks(30)
	print("REVIEW_END ",Engine.get_process_frames())
