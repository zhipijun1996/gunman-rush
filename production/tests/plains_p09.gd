extends "res://tests/plains_p18.gd"
func run()->void:
	var args := OS.get_cmdline_user_args()
	var from_checkpoint := args.has("--checkpoint")
	if from_checkpoint:
		var index := args.find("--checkpoint") + 1
		if index >= args.size() or DirAccess.copy_absolute(args[index], ProjectSettings.globalize_path(slot)) != OK:
			quit(1)
			return
		await start_host()
	else:
		var store := PlayableWorldSave.new()
		store.configure_world(slot, false)
		host = FieldArrival.new()
		host.storage = store
		host.room_changed.connect(rebind)
		root.add_child(host)
	if not host.active:
		printerr("OPEN ",host.last_error)
		quit(1)
		return
	await ticks(12)
	var ok := true
	if from_checkpoint:
		ok = milestone(host.active.room.room_id == "P09" and host.active.state.value.entry == "d011" and host.active.state.has("intro_active_skill"), "resume the genuine d011 checkpoint")
	else:
		ok = await tune_and_climb()
		if ok: ok = milestone(await use_vertical_door("P09","d011"), "enter the forecourt from the workshop roof")
	if ok and not args.has("--clip"):
		ok = await roof_approaches()
	if ok: ok = await explore(not from_checkpoint)
	print("P09 COURTYARD checks=",checks," failures=",failures)
	await stop_host()
	remove_route_save()
	quit(0 if ok and failures==0 else 1)

## Start on either end of the real workshop landing. A collision-free
## fallback coordinate alone does not prove the controlled arrival arc.
func roof_approaches() -> bool:
	for takeoff_x: float in [505.0, 407.0]:
		if not milestone(await use_vertical_door("P18","d011"),"drop back through the open workshop shaft"): return false
		if not milestone(await walk(takeoff_x) and await stand(62),"stand on roof before off-center jump"): return false
		var landed := await use_vertical_door("P09","d011")
		if not milestone(landed and host.active.state.has("intro_active_skill"),"land on the forecourt curb from roof x=" + str(takeoff_x)): return false
	return true

func milestone(ok:bool,label:String)->bool:
	checks+=1
	print(label," ",ok," at ",host.active.player.position," room=",host.active.room.room_id," error=",host.last_error," frame=",Engine.get_process_frames())
	if not ok:failures+=1
	return ok

func choose(x:float)->bool:
	var before:=host.active.player.position
	var center:Vector2=touch.controls.left_center
	var dir:=signf(x-before.x)
	touch.finger(touch.MOVE,center,true)
	touch.drag(touch.MOVE,center+Vector2(dir,-0.8).normalized()*touch.controls.radius)
	for frame in 430:
		await physics_frame
		if dir*(x-host.active.player.position.x)<=1:break
	touch.lift(touch.MOVE)
	return absf(host.active.player.position.x-x)<12

func branch(x:float,y:float)->bool:
	var moved:=await choose(x)
	return milestone(moved and await stand(y),"walk to branch landing "+str(Vector2(x,y)))

func explore(expect_uninspected: bool) -> bool:
	if not milestone(await stand(1436), "lower tuning door reception"): return false
	if not await walk(556): return false
	if not await branch(194, 1182): return false
	if not await branch(517, 942): return false
	if not await branch(795, 750): return false
	if not milestone(await walk(1780) and await stand(750), "follow the orchard wall onto the city gate apron"): return false
	if expect_uninspected and not milestone(not host.active.state.has("heart_inspected"), "counterexample enters P09 without an inspection record"): return false
	if not milestone(await side("G01", "d220", 1) and await stand(650), "cross the shared pavement into G01"): return false
	if not milestone(await walk(480) and await stand(650), "reach the first street on the same pavement"): return false
	if not milestone(await side("P09", "d220", -1) and await stand(750), "return through the same city gate"): return false
	if not await walk(804) or not await branch(313, 350): return false
	if not milestone(await walk(94) and await stand(350), "reach the town latch from the forecourt"): return false
	if not host.active.state.has("town_east_wicket_open"):
		touch.tap(touch.controls.interact_center)
		await ticks(12)
	if not milestone(host.active.state.has("town_east_wicket_open"), "open the town shortcut from the correct side"): return false
	return milestone(await side("P08", "d008", -1) and await stand(850) and await side("P09", "d008", 1) and await stand(350), "return through the town shortcut in both directions")
