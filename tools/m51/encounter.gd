extends "res://tests/plains_p06.gd"
## Local counterfactuals on a fresh production host. Never save a test enemy
## into the user's slot. The comparison ends at the d006 crossing.
var enemy: EnemyActor
var recording := false
var samples := 0
var trace: FileAccess
var mode: String
var trial: String
var delay: int
var start_attack := -1
var first_hit := -1
var first_high := -1

func sample() -> void:
	if not recording or host.crossing or host.active.room.room_id != "P06": return
	var h = assembly.hazard
	var p := player.position
	var hp := host.active.controller.actor_resources.health.current
	var ai := str(enemy.attack_behavior.state) if enemy else ""
	if ai == "attack" and start_attack < 0: start_attack = samples
	if hp < 5 and first_hit < 0: first_hit = samples
	if p.x > 2400 and p.y < 1050 and player.is_on_floor() and first_high < 0: first_high = samples
	trace.store_csv_line(PackedStringArray([
		str(samples),str(p.x),str(p.y),str(player.is_on_floor()),str(h.phase),
		str(h.position.x),str(h.position.y),str(h.pinned),str(hp),
		str(enemy.motor.position.x) if enemy else "",ai,str(enemy.health.current) if enemy else ""
	]))
	samples += 1

func setup_case() -> bool:
	if not await preload("res://tests/plains_start_input.gd").take_ground_gun(host): return false
	if not await enter_from_south(): return false
	if mode != "live":
		var h = assembly.hazard
		h.phase = h.REST
		h.reset(false)
		if mode == "empty":
			h.body.collision_layer = 0
			h.position = Vector2(-9999,-9999)
	if mode.begins_with("charge"):
		var s = host.active
		var placement := {"id":"encounter_test","behavior":"charger","point":[int(mode.trim_prefix("charge")),1236]}
		enemy = s.room.spawn_enemy(placement,s.controller,s.policy,s.lifetime,{},player.position)
	await ticks(delay)
	return true

func pit() -> String:
	if not await play(ROAD.slice(0,8)): return "approach_failed"
	if not await play([["walk",1818],["wait",160]]): return "pit_failed"
	var y := roundi(player.position.y)
	if trial == "hop":
		await play([["jump",0,22],["land",0]])
	var lift := roundi(player.position.y)
	await play([["jump",1,22],["land",1]])
	var first := roundi(player.position.y)
	await play([["jump",1,22],["land",1]])
	return "pit_%s_%s_%s_%s" % [y,lift,first,roundi(player.position.y)]

func east() -> String:
	if not await play([["walk",2335],["jump",1,14],["boost",1,-0.9,1,20],["land",1],
			["right",1],["jump",1,14],["boost",1,-0.89,1,17],["land",1]]): return "east_failed"
	if not await stand(834): return "missed_door"
	recording = false
	if not await side("P07","d006",1) or not await stand(484): return "exit_failed"
	if not await side("P06","d006",-1) or not await stand(834): return "return_failed"
	return "crossed"

func reunion() -> String:
	if not await play(BELLS) or assembly.mechanism.bell_count != 2: return "missed_bells"
	await ticks(78)
	if not await play([["walk",972],["jump",0,12],["boost",0,-1,0,15],["land",0]]) or not assembly.ferry.riding: return "missed_ferry"
	await ticks(255)
	if not await play([["jump",1,22],["land",1],["walk",1138]]) or not await stand(554): return "missed_nest"
	await ticks(204)
	return "reunited" if assembly.ferry.saved else "failed_reunion"

func attempt() -> String:
	if trial in ["pit","hop"]: return await pit()
	if not await play(ROAD) or not await stand(1232): return "missed_shore"
	match trial:
		"road": return await east()
		"bells": return await reunion()
		"retreat":
			await play([["jump",-1,11],["boost",-1,0,-1,24],["land",-1]])
			return "back_%s_%s" % [roundi(player.position.x), roundi(player.position.y)]
		"shoot", "push", "quick":
			if trial == "push": touch.move(1)
			for count in 6:
				touch.fire(Vector2.RIGHT)
				await ticks(14 if trial == "quick" else 22)
				if enemy and enemy.health.terminal: return "killed"
			return "survived"
	return "unknown"

func route() -> void:
	var args := OS.get_cmdline_user_args()
	physics_frame.connect(sample)
	for i in range(1,args.size()):
		var opts := args[i].split("-")
		mode = opts[0]
		trial = opts[1]
		delay = int(opts[2])
		start_attack = -1
		first_hit = -1
		first_high = -1
		samples = 0
		enemy = null
		if i > 1:
			await stop_host()
			for ext in ["",".bak",".backup",".tmp"]:
				DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+ext))
			await start_host()
		if not await setup_case():
			failures += 1
			printerr("setup_failed ",args[i])
			return
		trace = FileAccess.open(args[0].path_join(args[i]+".csv"),FileAccess.WRITE)
		trace.store_line("tick,x,y,floor,phase,bx,by,pinned,hp,ex,ai,ehp")
		recording = true
		var result := await attempt()
		recording = false
		trace.close()
		print("CASE ",args[i]," ",result," ticks=",samples," attack=",start_attack," hit=",first_hit," upper=",first_high)
