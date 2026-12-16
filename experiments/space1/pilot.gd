extends Node
# Replay at 60 Hz using the same router edges as manual play.
# Probe format: SPACE_SCRIPT='[entry,with_gear,commands,exit?,pickup?,[wall,hook]?]'
# ["leap",x,vx,shot_tick,frames] ends in flight. A zero shot_tick skips recoil.
# Timed input: ["run",axis,ticks] or ["wait",ticks]. Targeted moves steer by x.
var room
var body: PlayerMotor
var actor: PlayerController
var route: Array
var scenario: String
var log_file: FileAccess
var step := 0
var age := 0
var target_exit := 0
var expected_pickup := false
var check_pickup := false
var ended := 0
var axis := 0.0
var shot := Vector2.ZERO
var hook := Vector2.ZERO
var dropping := false
var pressed := false
var finished := false
var jump_held := false
var visited := {}

func configure(root, case_name: String) -> void:
	room = root
	scenario = case_name
	var data: Array = []
	if scenario == "probe":
		var query = JSON.parse_string(OS.get_environment("SPACE_SCRIPT"))
		if query is Array:
			data = query
	else:
		data = _scenario()
	if data.size() < 3 or not data[2] is Array:
		_finish("unknown case or invalid probe")
		return
	room.restart(int(data[0]), bool(data[1]))
	body = room.player
	actor = room.actor
	route = data[2]
	if data.size() > 3:
		target_exit = int(data[3])
	check_pickup = scenario != "probe" or data.size() > 4
	if data.size() > 4:
		expected_pickup = bool(data[4])
	if data.size() > 5:
		room.gear(bool(data[5][0]), bool(data[5][1]))
	var out := OS.get_environment("SPACE_OUT")
	if not out.is_empty():
		DirAccess.make_dir_recursive_absolute(out)
		log_file = FileAccess.open(out.path_join(scenario + ".csv"),FileAccess.WRITE)
		if not log_file:
			_finish("cannot write evidence")
			return
		log_file.store_line("tick,x,y,cx,cy,grounded,collected,step,age,axis,jump,aim_x,aim_y,exit,traversal,burst,held,drop,hook_x,hook_y")

func _scenario() -> Array:
	var approach := [
		["walk",1540],["wait",26],["walk",1700],["wait",24],
	]
	var inside := [["walk",1980],["wait",34],["walk",1610],["wait",15]]
	var nest := approach+inside
	var first_visit := approach+[["walk",1780],["wait",28]]+inside
	var lip := [
		["walk",820],["jump",657],["walk",435],["boost",350,-0.1,16],
		["walk",385],["wait",12],["boost",635,0.6,15],
	]
	var hill := lip+[["walk",660],["wait",12],["boost",816,0.2,15]]
	var climb := hill+[
		["walk",1130],["wait",15],
		["walk",1290],["wait",35],
	]
	var water := [
		["walk",1440],["land"],["wait",23],["boost",1770,1,10],
		["wait",16],["walk",2450],["wait",23],["run",1,130],
	]
	var ridge := [
		["wait",20],
		["walk",2100],["jump",2230],["walk",2445],["wait",35],
		["walk",2520],["jump",2780],["run",1,85],
	]
	var home := [["walk",904],["wait",13],["drop",904]]
	var start := [["wait",28]]
	var falls := [["walk",1550],["land"],["wait",18]]
	var shaft := hill+[["walk",1100],["wait",20],["leap",1100,0,19,31]]
	var ledge := lip+[["walk",568],["wait",22]]
	var missed := [["wait",32],["walk",358],["wait",15],["walk",905],["land"],["drop",905]]
	match scenario:
		"forward": return [1,false,start+climb+water,2]
		"explore": return [1,false,start+first_visit+climb+[
			["walk",1315],["boost",1670,0.94,18],
		]+ridge,2,true]
		"switchback": return [1,false,start+climb+[
			["walk",1440],["land"],["wait",23],["boost",1670,0.45,17],
		]+ridge,2,true]
		"reverse": return [2,false,start+[
			["walk",1700],["wait",22],["boost",1410,-1,16],
			["wait",16],
		]+falls+home,1]
		"recovery": return [1,false,start+climb+[
			["walk",1422],["land"],["wait",18],["boost",1570,1,6],["wait",28],
		]+nest+climb+water,2]
		"high_miss": return [1,false,start+climb+[["jump",1560],["wait",24]]+nest+home,1]
		"wall": return [1,false,start+shaft+[["wall",-1,0]],3,false,[true,false]]
		"no_wall": return [1,false,start+shaft+[
			["run",-1,8],["land"],["wait",30],
		],0,false,[false,true]]
		"shortcut": return [1,false,start+[
			["walk",1490],["wait",20],["leap",1490,0,19,29],
			["wall",-1,945],["walk",1410],["land"],["wait",12],
		]+water,2,false,[true,false]]
		"down": return [3,false,[["wait",55],["walk",1420],["wait",24]]+falls+home,1]
		"hook": return [1,false,start+ledge+[
			["leap",394,0,0,15],["hook",0],["wait",30],
			["boost",90,-0.85,16],["run",-1,70],
		],4,false,[false,true]]
		"no_hook": return [1,false,start+ledge+[["boost",230,-0.8,14]]+missed,1,false,[true,false]]
		"hook_back": return [4,false,[
			["wait",35],["walk",112],["leap",393,0,0,14],["hook",0],["wait",30],
			["dive",610,1,1],["wait",25],["jump",358],
		]+missed,1,false,[false,true]]
	return []

func _clear_input() -> void:
	axis = 0.0
	shot = Vector2.ZERO
	pressed = false
	hook = Vector2.ZERO
	dropping = false

func before() -> void:
	if finished:
		return
	_clear_input()
	if ended == 0 and step < route.size():
		age += 1
		var op: Array = route[step]
		var p := body.position
		if age == 1:
			print(room.tick," #",step," ",op," ",p," grounded=",body.grounded_contact()," pickup=",room.collected)
		match op[0]:
			"walk","jump","boost","claw","dive","drop","leap":
				var dx := float(op[1]) - p.x
				axis = signf(dx) if absf(dx)>2.3 else 0.0
				pressed = (op[0] in ["jump","boost","claw","leap"]) and age == 1
				if op[0] == "claw" and age == 1 and actor.traversal.state == &"wall_attach":
					axis = -actor.traversal.wall_normal
				if op[0] == "claw" and actor.traversal.state == &"wall_attach" and actor.traversal.state_age >= 0.06:
					pressed = true
				if op[0] == "drop" and age == 1:
					dropping = true
				if op[0] in ["boost","claw","dive","leap"] and age == (int(op[3]) if op.size()>3 else 13):
					var vx := float(op[2])
					shot = Vector2(-vx, sqrt(maxf(0.0,1.0-vx*vx)))
			"run":
				axis = float(op[1])
			"hook":
				if age == 1:
					var pt: Array = room.plan.hooks[int(op[1])]
					hook = Vector2(pt[0],pt[1]) - p + Vector2(0,6)
			"cling":
				axis = float(op[1])
				pressed = age == 1
			"wall":
				axis = float(op[1])
				pressed = age == 1 or (actor.traversal.state == &"wall_attach" and actor.traversal.state_age >= 0.08)
			"wait","land":
				pass
			_:
				_finish("unknown command " + str(op))
				return
	var r := actor.router
	r.set_move_axis(axis)
	r.set_aim(r.current_device,shot if hook.is_zero_approx() else hook)
	if dropping:
		r.request_action(&"drop_through")
	if jump_held and (pressed or age<=1 or age>=25 or ended>0):
		r.set_jump_held(r.current_device,false)
		jump_held = false
	if pressed:
		r.set_jump_held(r.current_device,true)
		jump_held = true
	if not shot.is_zero_approx():
		r.primary_release(shot)
	if not hook.is_zero_approx():
		r.request_action(&"grapple",hook)

func after() -> void:
	if finished:
		return
	# The host stops calling before() once the exit has latched.
	if room.exit_id and ended > 0:
		_clear_input()
		jump_held = false
	var p := body.position
	var c: Vector2 = room.camera.get_screen_center_position()
	if log_file:
		log_file.store_csv_line(PackedStringArray([
			room.tick, p.x, p.y, c.x, c.y, int(body.grounded_contact()), int(room.collected),
			step, age, axis, int(pressed), shot.x, shot.y, room.exit_id, actor.traversal.state,
			body.recoil_burst_remaining, int(jump_held), int(dropping), hook.x, hook.y,
		]))
	_observe(p)
	if room.exit_id or step >= route.size():
		ended += 1
		if ended >= 25:
			var errors: Array[String] = []
			if target_exit != room.exit_id:
				errors.append("wrong exit")
			if check_pickup and room.collected != expected_pickup:
				errors.append("wrong pickup state")
			for key in _required():
				if not visited.has(key):
					errors.append("missing " + key)
			_finish(", ".join(errors))
		return
	var op: Array = route[step]
	var done := false
	match op[0]:
		"walk": done = absf(float(op[1])-p.x)<=2.3
		"jump","boost","claw","land","drop": done = age>3 and body.grounded_contact()
		"dive": done = age>(int(op[3]) if op.size()>3 else 13)+8 and body.grounded_contact()
		"wait": done = age>=int(op[1])
		"run": done = age>=int(op[2])
		"leap": done = age>=int(op[4])
		"cling": done = actor.traversal.state == &"wall_attach" and age >= int(op[2])
		"wall": done = p.y <= float(op[2])
		"hook": done = age>3 and actor.traversal.state == &"hook_hang"
	if done:
		step += 1
		age = 0
	elif (age > 360 and op[0] not in ["run","wait","wall"]) or room.tick > 7100:
		_finish("timeout " + str(op))

func _observe(p: Vector2) -> void:
	if actor.traversal.state == &"hook_hang":
		visited["hung"] = true
	if actor.traversal.state == &"wall_kick":
		visited["kicked"] = true

	if p.y < 530 and p.x>=1080 and p.x<=1425:
		visited["shaft"] = true
	if not body.grounded_contact():
		if p.x >= 1600 and p.x < 1615 and p.y > 620 and p.y < 742:
			visited["curtain"] = true
		return
	if absf(p.y-1272)<2 and p.x<407 and visited.has("lip"):
		visited["bank"] = true
	if absf(p.y-723)<2 and p.x>1080 and p.x<1200 and visited.has("shaft"):
		visited["returned"] = true
	if p.y > 1600 and p.x > 1910:
		visited["nest"] = true
	if p.y > 1600 and p.x > 1460 and p.x < 1680:
		visited["pool"] = true
	if absf(p.y-1062)<2 and p.x>560 and p.x<695:
		visited["lip"] = true
	if absf(p.y-822)<2 and p.x>1200 and p.x<1340:
		visited["shoulder"] = true
	if absf(p.y-972)<2 and p.x>1340 and p.x<1460:
		visited["low"] = true
	if absf(p.y-982)<2 and p.x>1680 and p.x<1960:
		visited["water"] = true
	if absf(p.y-742)<2 and p.x>=1627 and p.x<1736:
		visited["ridge"] = true

func _required() -> Array:
	match scenario:
		"forward": return ["lip","shoulder","low","water"]
		"explore": return ["nest","lip","shoulder","curtain","ridge"]
		"switchback": return ["lip","shoulder","low","curtain","ridge"]
		"reverse": return ["water","low","pool"]
		"recovery": return ["pool","nest","water"]
		"high_miss": return ["shoulder","pool","nest"]
		"wall": return ["lip","shaft","kicked"]
		"no_wall": return ["shaft","returned"]
		"shortcut": return ["pool","kicked","low","water"]
		"down": return ["shaft","low","pool"]
		"hook","hook_back": return ["lip","hung"]
		"no_hook": return ["lip","bank"]
	return []

func _finish(reason: String) -> void:
	finished = true
	if log_file:
		log_file.close()
	print("Reached ",visited.keys())
	print("SPACE1 ",scenario," ",("PASS" if reason.is_empty() else "FAIL "+reason)," tick=",room.tick," pos=",room.player.position," exit=",room.exit_id," pickup=",room.collected)
	get_tree().quit(0 if reason.is_empty() else 1)
