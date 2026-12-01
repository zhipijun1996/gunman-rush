extends "res://tests/v43_early_plains.gd"
## Measure a full jump and one starting-sidearm recoil at the elevation of the
## P01 eastern receiving deck. The western field allows an unobstructed arc.
func flight(release: int, angle: int) -> Dictionary:
	var player:=host.active.player
	player.reset_at(Vector2(310,868))
	await wait_ticks(55)
	var origin:=player.position
	var previous:=origin
	var apex:=origin.y
	var reach:float=-1
	var airborne:=false
	touch.move(1)
	touch.jump(true)
	for frame in 130:
		if frame==release:
			var radians:=deg_to_rad(float(angle))
			touch.fire(Vector2(-cos(radians),sin(radians)))
		await physics_frame
		var position:=player.position
		apex=minf(apex,position.y)
		var elevation:=origin.y-18
		if reach<0 and previous.y<elevation and position.y>=elevation:
			reach=lerpf(previous.x,position.x,inverse_lerp(previous.y,position.y,elevation))-origin.x
		previous=position
		if not player.is_on_floor(): airborne=true
		elif airborne: break
	touch.jump(false)
	touch.move(0)
	return {"release_frame":release,"aim_below_horizontal_degrees":angle,"height":origin.y-apex,"horizontal_at_upper_landing":reach,"first_contact":player.position.x-origin.x}

func run() -> void:
	if not await start_title(): quit(1); return
	var samples:Array[Dictionary]=[]
	if await collect_weapon():
		samples.append(await flight(-1,0))
		for frame in range(3,39,3):
			for angle:int in [0,8,16,24,32,40,48,60,75,90]:
				samples.append(await flight(frame,angle))
		for frame in range(34,45):
			for angle:int in [0,8,14,20,26,32,42,54]:
				samples.append(await flight(frame,angle))
		for frame:int in [16,18,19,20,21,22,23,24,26,28]:
			samples.append(await flight(frame,90))
		var farthest:=samples[0]
		var highest:=samples[0]
		for sample:Dictionary in samples:
			if sample.horizontal_at_upper_landing>farthest.horizontal_at_upper_landing: farthest=sample
			if sample.height>highest.height: highest=sample
		print("P01 FLIGHT ordinary=",samples[0]," farthest=",farthest," highest=",highest," samples=",samples.size())
		var args:=OS.get_cmdline_user_args()
		if args.size()==1:
			var file:=FileAccess.open(args[0],FileAccess.WRITE)
			if check(file!=null,"write the measured samples"): file.store_string(JSON.stringify(samples,"  "))
	check(await preload("res://tests/world_audio_cleanup.gd").drain(shell),"retire sampling audio")
	shell.free()
	await process_frame
	await process_frame
	quit(1 if failed else 0)
