extends "res://tests/plains_p18.gd"
func run()->void:
	var store:=PlayableWorldSave.new()
	store.configure_world(slot,false)
	host=FieldArrival.new()
	host.storage=store
	host.room_changed.connect(rebind)
	root.add_child(host)
	if not host.active:
		printerr("OPEN ",host.last_error)
		quit(1)
		return
	await ticks(12)
	var ok:=await tune_and_climb()
	if ok: ok=milestone(await use_vertical_door("P09","d011"),"enter the forecourt from the workshop roof")
	if ok and not OS.get_cmdline_user_args().has("--clip"):
		ok = await roof_approaches()
	if ok: ok=await explore()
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

func explore()->bool:
	if not milestone(await stand(1936),"lower tuning door reception"):return false
	if not await walk(556):return false
	# Only step onto the lowest flight when moving towards its uphill end.
	if not await branch(194,1682):return false
	if not await branch(517,1442):return false
	if not await branch(795,1250):return false
	if not milestone(await walk(1800) and await stand(1250),"read stopped industrial door before heart inspection"):return false
	touch.move(1)
	for tick in 150:
		await physics_frame
		if host.last_error=="passage_requirements_unmet" and not host.crossing:break
	touch.move(0)
	if not milestone(host.active.room.room_id=="P09" and host.last_error=="passage_requirements_unmet" and not host.active.state.has("heart_inspected"),"east gate sends the uninspected player back to a grounded apron"):return false
	if not await walk(804):return false
	if not await branch(313,850):return false
	if not milestone(await walk(94) and await stand(850),"reach the town latch from the forecourt"):return false
	if not host.active.state.has("town_east_wicket_open"):
		touch.tap(touch.controls.interact_center)
		await ticks(12)
	if not milestone(host.active.state.has("town_east_wicket_open"),"open the P08 shortcut from the correct side"):return false
	if not milestone(await side("P08","d008",-1) and await side("P09","d008",1),"old town wicket works from both sides after the handle is pulled"):return false
	if not await walk(364) or not await branch(717,621):return false
	if not await branch(484,429):return false
	if not await branch(745,227):return false
	if not await branch(540,62):return false
	if not milestone(await walk(650) and await stand(62),"ordinary stair route to tower threshold"):return false
	if not milestone(await use_vertical_door("Z01","d246"),"ordinary jump past the tower boundary"):return false
	if not milestone(await walk(1785) and await stand(2936) and await use_site("heart_inspected") and host.active.state.has("heart_inspected"),"inspect the stopped axle in the tower and obtain the service reading"):return false
	if not milestone(await use_vertical_door("P09","d246"),"return from the clock tower onto its fixed sill"):return false
	if not milestone(await walk(846) and await stand(1250),"descend onto the eastern inspection road"):return false
	if not await walk(1780):return false
	if not milestone(await side("G01","d220",1),"present the reading and enter the works"):return false
	return milestone(await side("P09","d220",-1),"return from the works to the eastern road")
