extends Node
# Replay at 60 Hz using the same router edges as manual play.
# Probe format: ART0_SCRIPT='[2,false,[["wait",30],["walk",2700],["jump",2580]]]'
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
var ended := 0
var failure := ""
var axis := 0.0
var shot := Vector2.ZERO
var pressed := false
var finished := false
var jump_held := false
var visited := {}

func configure(root, case_name: String) -> void:
	room = root
	body = room.player
	actor = room.actor
	scenario = case_name
	var data: Array = []
	if scenario == "probe":
		var query = JSON.parse_string(OS.get_environment("ART0_SCRIPT"))
		if query is Array:
			data = query
	else:
		data = _scenario()
	if data.size() < 3:
		_finish("unknown case or invalid probe")
		return
	room.restart(int(data[0]),bool(data[1]))
	if scenario in ["wall","no_hook"]:
		room.gear(true,false)
	elif scenario in ["hook","hook_back"]:
		room.gear(false,true)
	route = data[2]
	if data.size() > 3:
		target_exit = int(data[3])
	if data.size() > 4:
		expected_pickup = bool(data[4])
	var out := OS.get_environment("ART0_OUT")
	if not out.is_empty():
		DirAccess.make_dir_recursive_absolute(out)
		log_file = FileAccess.open(out.path_join(scenario + ".csv"),FileAccess.WRITE)
		if not log_file:
			_finish("cannot write evidence")
			return
		log_file.store_line("tick,x,y,cx,cy,bx,by,grounded,collected,step,age,axis,jump,aim_x,aim_y,riding,exit,traversal,burst")

func _scenario() -> Array:
	var climb := [
		["wait",28],["walk",750],["jump",635],["walk",560],["boost",610,0.2,17],
		["walk",910],["boost",1050,0.5,17],["walk",1090],["boost",1150,0.2,20],
	]
	var board := [["walk",1300],["jump",1420],["wait",7],["jump",1545],["jump",1665]]
	var left := [["boost",1870,0.707,13],["wait",13]]
	var cross := [["boost",2180,1,19],["wait",12]]
	var east := [
		["jump",2320],["jump",2460],["jump",2600],["jump",2740],["walk",2880],["wait",15],["run",1,35]
	]
	var west := [
		["wait",28],["walk",2740],["jump",2620],["wait",7],["jump",2495],["jump",2375],
		["boost",2170,-0.707,13],["wait",13]
	]
	var return_to_entry := [
		["walk",1006],["drop",1006],["drop",1006],["walk",968],["wait",15],["drop",968]
	]
	var escape := [["walk",715],["jump",825],["boost",960,0.5,17]]
	var miss := [["wait",90],["walk",913],["boost",0,-0.98,20]]
	var home := [
		["boost",1860,-1,19],["wait",12],["jump",1720],["jump",1580],["jump",1440],["jump",1300]
	]+return_to_entry
	var inspect := [["walk",2148],["walk",2020],["land"],["wait",20]]
	match scenario:
		"forward": return [1,false,climb+board+left+cross+east,2]
		"reverse": return [2,false,west+home,1]
		"reward": return [2,false,west+inspect+[
			["boost",2170,0.52,13],["wait",15],["walk",2110],["wait",10],["dive",1910,-1,4],
			["walk",2020],["wait",32],["jump",2020],["wait",13],["boost",2170,0.52,13],["wait",13]
		]+home,1,true]
		"brush": return [2,false,west+[["walk",2126],["run",1,40],["walk",2020],["wait",25]]]
		"brush_run": return [2,false,west+[["walk",2126],["run",1,40],["walk",2000],["dive",1910,-1,1],["walk",2020],["wait",25]]]
		"slope": return [2,false,west.slice(0,6)+[["jump",2245],["wait",14],["jump",2375]]+west.slice(6)+home,1]
		"edge": return [2,false,west+inspect+[["run",-1,100],["wait",25]]]
		"ground": return [2,false,west+inspect+[["dive",1920,-1,1],["walk",2020],["wait",25]]]
		"recovery": return [2,false,[["wait",28],["walk",2705],["boost",2520,-1,2],["wait",17],
			["dive",2610,1,1],["jump",2645],["jump",2600],["jump",2470],["jump",2370],
			["boost",2170,-0.707,13],["wait",13]]+home,1]
		"recovery_left": return [1,false,climb+[
			["walk",1335],["boost",1520,1,2],["wait",17],["dive",1430,-1,1],
			["jump",1395],["jump",1440],["jump",1570],["jump",1670]
		]+left+cross+east,2]
		"no_hook": return [3,false,miss+[["walk",492],["claw",0,0,22],["run",-1,60]]]
		"pit": return [3,false,miss+escape+return_to_entry,1]
		"pit_back": return [4,false,[["wait",25],["walk",468],["land"]]+escape+return_to_entry,1]
		"wall": return [1,true,climb+[["wall",-1,-10]],3]
		"down": return [3,false,[["wait",38],["land"]]+return_to_entry,1]
		"hook": return [1,true,climb+[["walk",909],["hook",2],["hook",1],["hook",0],["dive",295,-1,1],["run",-1,100]],4]
		"hook_back": return [4,true,[["wait",28],["walk",347],["hook",0],["hook",1],["hook",2],["dive",957,1,1]]+return_to_entry,1]
	return []


func before() -> void:
	if finished or ended > 0:
		return
	axis = 0.0
	shot = Vector2.ZERO
	pressed = false
	var hook := Vector2.ZERO
	if step < route.size():
		age += 1
		var op: Array = route[step]
		var p := body.position
		if age == 1:
			print(room.tick," #",step," ",op," ",p," beast=",room.beast.position," grounded=",body.grounded_contact()," pickup=",room.collected)
		match op[0]:
			"walk","jump","boost","claw","dive","drop":
				var dx := float(op[1]) - p.x
				axis = signf(dx) if absf(dx)>2.3 else 0.0
				pressed = (op[0] in ["jump","boost","claw"]) and age == 1
				if op[0] == "claw" and age == 1 and actor.traversal.state == &"wall_attach":
					axis = -actor.traversal.wall_normal
				if op[0] == "claw" and actor.traversal.state == &"wall_attach" and actor.traversal.state_age >= 0.06:
					pressed = true
				if op[0] == "drop" and age == 1:
					actor.router.request_action(&"drop_through")
				if op[0] in ["boost","claw","dive"] and age == (int(op[3]) if op.size()>3 else 13):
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
	if jump_held and (pressed or age==1 or age>=25):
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
	var p := body.position
	var b: Vector2 = room.beast.position
	var c: Vector2 = room.camera.get_screen_center_position()
	if log_file:
		log_file.store_csv_line(PackedStringArray([room.tick,p.x,p.y,c.x,c.y,b.x,b.y,int(body.grounded_contact()),int(room.collected),step,age,axis,int(pressed),shot.x,shot.y,int(room.beast.riding),room.exit_id,actor.traversal.state,body.recoil_burst_remaining]))
	_observe(p)
	if room.exit_id or step >= route.size():
		ended += 1
		if ended >= 25:
			if target_exit != room.exit_id:
				failure = "wrong exit"
			if scenario != "probe" and room.collected != expected_pickup:
				failure = "wrong pickup state"
			for key in _required():
				if not visited.has(key):
					failure += " missing " + key
			_finish(failure)
		return
	var op: Array = route[step]
	var done := false
	match op[0]:
		"walk": done = absf(float(op[1])-p.x)<=2.3
		"jump","boost","claw","land","drop": done = age>3 and body.grounded_contact()
		"dive": done = age>int(op[3])+8 and body.grounded_contact()
		"wait": done = age>=int(op[1])
		"run": done = age>=int(op[2])
		"cling": done = actor.traversal.state == &"wall_attach" and age >= int(op[2])
		"wall": done = p.y <= float(op[2])
		"hook": done = age>3 and actor.traversal.state == &"hook_hang"
	if done:
		step += 1
		age = 0
	elif age > 360 and op[0] not in ["run","wait","wall"] or room.tick > 3000:
		_finish("timeout " + str(op))

func _observe(p: Vector2) -> void:
	if actor.traversal.state == &"hook_hang":
		visited["hung"] = true
	if actor.traversal.state == &"wall_kick":
		visited["kicked"] = true
	if not body.grounded_contact():
		return
	var deck := false
	for i in body.get_slide_collision_count():
		var hit := body.get_slide_collision(i)
		if hit.get_collider() == room.beast and hit.get_normal().y < -0.7:
			deck = true
	var sx: float = room.plan.summits[0][0]
	var ex: float = room.plan.summits[1][0] + room.plan.summits[1][2]
	if deck and p.x > sx and p.x < ex:
		visited["after" if room.collected else "caught"] = true
	if deck and p.x > ex:
		visited["east"] = true
		if p.y > 875:
			visited["low"] = true
	if deck and p.x < sx:
		visited["west"] = true
	if p.x > ex and p.x < room.plan.banks[1] and p.y > 1000:
		visited["pocket"] = true
	if p.x < sx and p.x > room.plan.banks[0] and p.y > 1000:
		visited["pocket_left"] = true
	if p.x < 772 and p.y > 1120 and p.y < 1180:
		visited["pit"] = true
	if visited.has("pit") and p.x > 885 and absf(p.y-834)<1:
		visited["escaped"] = true
	if absf(p.y + 18 - room.plan.summits[0][1]) < 1.0 and p.x > sx and p.x < ex:
		visited["left" if p.x < room.prize.x else "right"] = true
	if p.x > sx and p.x < ex and p.y > room.prize.y - 10:
		visited["nest"] = true

func _required() -> Array:
	var main := ["west","left","right","east"]
	match scenario:
		"forward","reverse": return main
		"slope": return main + ["low"]
		"reward": return main + ["caught","nest","after"]
		"recovery": return main + ["pocket"]
		"recovery_left": return main + ["pocket_left"]
		"hook","hook_back": return ["hung"]
		"wall": return ["kicked"]
		"pit","pit_back": return ["pit","escaped"]
		"no_hook": return ["pit"]
		"ground","edge","brush","brush_run":
			if visited.has("nest"):
				failure += " slipped under beast"
			return ["caught"]
	return []

func _finish(reason: String) -> void:
	finished = true
	if log_file:
		log_file.close()
	print("Reached ",visited.keys())
	print("ART0 ",scenario," ",("PASS" if reason.is_empty() else "FAIL "+reason)," tick=",room.tick," pos=",body.position," exit=",room.exit_id," pickup=",room.collected)
	get_tree().quit(0 if reason.is_empty() else 1)
