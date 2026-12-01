extends "res://tests/plains_ravine.gd"

func _initialize() -> void:
	run_all.call_deferred()

func run_all() -> void:
	await start_host()
	var ok:=verify(host.active!=null,"open the production adventure")
	if ok:ok=verify(await preload("res://tests/plains_start_input.gd").take_ground_gun(host),"acquire the starting gun")
	if ok:ok=await p04_west()
	if ok:ok=await hidden_road()
	if ok:
		ok=verify(room.state.value.gear_ids.carried.count("TG01")==1 and room.state.has("discover_p04_old_road_niche") and not room.services.ledger().owned.has("G02"),"the return retains the gear and its separate map discovery")
	if not ok:verify(false,"finish both P04 routes")
	await stop_host()
	print("PLAINS OLD ROAD failures=",failures," checks=",checks)
	quit(1 if failures else 0)
