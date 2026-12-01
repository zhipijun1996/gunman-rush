extends "res://tests/plains_p05.gd"
## Normal follow camera and real touch inputs, beginning at P04's west border.

func still(stem: String) -> void:
	var folder:=OS.get_environment("P05_REVIEW_STILLS")
	if folder.is_empty() or DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	host.get_viewport().get_texture().get_image().save_png(folder.path_join(stem+".png"))

func pocket_frame(key: String) -> void:
	await still("P05-pocket-"+key)

func route() -> void:
	if not verify(await preload("res://tests/plains_start_input.gd").take_ground_gun(host),"take the opening gun"): return
	host.enter_room("P04","d004")
	await ticks(10)
	if not verify(await side("P05","d004",-1) and await stand(700),"cross from P04 into P05"):return
	if not await approach_fork_guard():return
	print("REVIEW_BEGIN ",Engine.get_process_frames())
	await still("P05-fork")
	if not await dodge_patrol():return
	if "pocket" in OS.get_cmdline_user_args():
		if not await reach_orchard():return
		print("POCKET_BEGIN ",Engine.get_process_frames())
		await ticks(12)
		if not await orchard_pocket():return
		await ticks(24)
		print("REVIEW_END ",Engine.get_process_frames())
		return
	if "west" in OS.get_cmdline_user_args():
		if not verify(await walk(1181) and await stand(915),"choose the lower road"):return
		print("FOREST_BEGIN ",Engine.get_process_frames())
		if not await draw_forest_forager():return
		await still("P05-lure")
		if not await pass_forest_forager():return
		await still("P05-forest-passage")
		if not verify(await walk(210),"follow the low road to the root opening"):return
		await ticks(45)
		await still("P05-west")
		if not verify(await walk(96),"stand directly outside the forest roots"):return
		await ticks(25)
		await still("P05-west-mouth")
		if not verify(await side("F01","d222",-1) and await stand(1225),"walk into the real F01 roots"):return
		await ticks(45)
		await still("P05-forest-arrival")
		print("REVIEW_END ",Engine.get_process_frames())
		return
	if "envelope" in OS.get_cmdline_user_args():
		if not await hillside_turn():return
		var highest:=0.0
		var best:=-1
		var ordinary:=await try_unassisted(-1)
		for delay in 64:
			var reached:=await try_unassisted(delay)
			if not await stand(441):return
			if reached>highest:
				highest=reached
				best=delay
		print("P05_ENVELOPE ordinary=%.2f recoil=%.2f shot_frame=%d shelf_to_summit=335.00 physical_trials=65"%[ordinary,highest,best])
		verify(highest>295 and highest<335,"every initial sidearm timing at the field shelf falls below the summit")
		return
	if not await hillside_turn(): return
	await ticks(23)
	await still("P05-closed")
	if not await miss_and_recover(): return
	await ticks(22)
	await still("P05-retry")
	if not await shoot_bud(): return
	await still("P05-growth")
	if not await reach_spring() or not await reach_tread():return
	await ticks(15)
	await still("P05-summit")
	if not verify(await walk(898),"take the hole beside the receiving beam"):return
	touch.jump(true)
	if not verify(await cross("P06","d005") and await stand(1638),"reach the upper room"):return
	await ticks(25)
	print("REVIEW_END ",Engine.get_process_frames())
