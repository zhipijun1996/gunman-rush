extends SceneTree

var out = OS.get_cmdline_user_args()[0]
var record = DisplayServer.get_name() != "headless"
var trace: FileAccess
var session: OrdinaryRoomSession
var player: PlayerMotor
var actor: PlayerController
var gate: Dictionary
var plan: Dictionary
var lifts = []
var art
var tick := 0
var shots := 0
var step := 0
var age := 0
var axis := 0.0
var jump := false
var shot := Vector2.ZERO
var path := []
var crossed := false

var baseline = OS.get_cmdline_user_args().has("baseline")
var scenario = "main"
var landed = []
var valid = true
var entry = "d005"

var cycle = -1

func _initialize():
	launch.call_deferred()

func launch():
	var suite = OS.get_cmdline_user_args().has("suite")
	if suite:
		out = out.path_join("tests")
		DirAccess.make_dir_recursive_absolute(out)
		var cases = ["rescue","reverse","shaft","shaft_right","1840","1860","1880","1900","1920","1940","1960","1980"]
		if not baseline:
			cases.append_array(["jump_only","shaft_held"])
		for name in cases:
			scenario=name
			tick=0
			shots=0
			step=0
			age=0
			cycle=-1
			lifts.clear()
			landed.clear()
			entry="d005"
			await run_case()
			session.queue_free()
			await process_frame
	else:
		await run_case()
	quit(0 if valid else 1)

func run_case():
	plan = JSON.parse_string(FileAccess.get_file_as_string(get_script().resource_path.get_base_dir().path_join("p06.json")))
	var doc = WorldRoomDocument.read("res://rooms/world/P06.json")
	gate = doc.exits.d006
	doc.camera.zones.resize(1)
	doc.entities.clear()
	doc.scenery.clear()
	doc.sites.clear()
	doc.actions.clear()
	adapt()
	for solid in plan.ground:
		put(doc, solid, "platform.solid")
	for ledge in plan.ledges:
		put(doc, [ledge[0],ledge[1],ledge[2],12], "platform.timber")
	FileAccess.open(out.path_join("trial.json"),FileAccess.WRITE).store_string(JSON.stringify(doc,"  "))
	session = OrdinaryRoomSession.new()
	root.add_child(session)
	var err = session.open(doc,null,null,null,entry)
	if err:
		valid = false
		printerr(err)
		quit(2)
		return
	session.room.hide()
	session.touch_controls.set_enabled(false)
	player = session.player
	actor = session.controller
	actor.set_physics_process(false)
	actor.shoot_ability.shot_fired.connect(func(_dir,_id): shots += 1)
	for lift in plan.lifts:
		var body = AnimatableBody2D.new()
		body.position = Vector2(lift[0],lift[1])
		body.collision_mask = 0
		body.add_to_group("one_way_platform")
		var col = CollisionShape2D.new()
		col.shape = RectangleShape2D.new()
		col.shape.size = Vector2(lift[2],12)
		col.position = col.shape.size/2
		col.one_way_collision = true
		col.one_way_collision_margin = 6
		body.add_child(col)
		session.add_child(body)
		lifts.append(body)
	if record:
		art = load(get_script().resource_path.get_base_dir().path_join("stage.gd")).new()
		art.trial = self
		art.z_index = -2
		session.add_child(art)
		RenderingServer.frame_post_draw.connect(snap)
	trace = FileAccess.open(out.path_join("trace.csv" if scenario=="main" else scenario+".csv"),FileAccess.WRITE)
	trace.store_line("tick,step,op,axis,jump,aim_x,aim_y,x,y,feet,floor,shots,vx,vy,cx,cy,lifts")
	while tick < 2600:
		await physics_frame
		tick += 1
		machinery()
		pilot()
		actor.physics_tick(1.0/60)
		var p = player.position
		if player.is_on_floor() and roundi(p.y+18) not in landed:
			landed.append(roundi(p.y+18))
		var v = player.velocity
		var c = session.camera.global_position
		var loc = ""
		for l in lifts:
			loc += "%.1f:%.1f "%[l.position.x,l.position.y]
		# Cursor records the next pending command after this input was consumed.
		var op = path[step][0] if step<path.size() else "end"
		trace.store_line("%d,%d,%s,%.2f,%d,%.4f,%.4f,%.2f,%.2f,%.2f,%d,%d,%.2f,%.2f,%.2f,%.2f,%s"%[
			tick, step, op, axis, int(jump), shot.x, shot.y, p.x, p.y, p.y+18,
			int(player.is_on_floor()), shots, v.x, v.y, c.x, c.y, loc
		])
		if record:
			art.queue_redraw()
		crossed = p.x >= gate.point[0] and p.y >= gate.span[0] and p.y <= gate.span[1]
		if crossed or age>430 or p.y>1800 or step>=path.size():
			break
	var passed = check_run()
	valid = valid and passed
	print("P06 ",scenario," expected=",passed," at=",player.position," t=",tick," step=",step," shots=",shots)
	trace.close()
	if record:
		await RenderingServer.frame_post_draw
		RenderingServer.frame_post_draw.disconnect(snap)
	if not await session.audio_service.shutdown():
		push_error("Sound backend did not shut down")
		valid = false

func check_run() -> bool:
	if tick>=2600 or age>430 or not player.is_on_floor():
		return false
	var feet = roundi(player.position.y+18)
	match scenario:
		"main":
			return crossed and shots==1 and 1150 not in landed and 1090 not in landed
		"rescue":
			return crossed and 1150 in landed and 1090 in landed and shots==0
		"jump_only":
			return player.position.x<2160 and feet==1090 and shots==0
		"shaft_held":
			return player.position.x>1425 and feet==1530 and shots==0
		"shaft","shaft_right":
			return feet==(1530 if baseline and scenario=="shaft_right" else 1050)
		"reverse":
			if baseline:
				return feet==1030 and roundi(lifts[0].position.y)==1530
			return feet==1530 and 1050 in landed and player.position.x<1580
		_:
			return shots==1 and feet==(1090 if int(scenario)<1880 else 1030)

func snap():
	if tick>0 and tick%2==0:
		root.get_texture().get_image().save_jpg(out.path_join("frames/%05d.jpg"%(tick/2)),.94)

func put(doc, rect, kind):
	var id = "trial_%d"%doc.entities.size()
	doc.entities[id] = {"id":id,"definition_id":kind,"definition_version":1,"properties":{"rect":rect}}

func pilot():
	var p = player.position
	var op = path[step]
	var r = actor.router
	axis = 0.0
	shot = Vector2.ZERO
	jump = false
	age += 1
	var done = false
	if age == 1:
		print(tick," ",step," ",op," ",p," ",player.is_on_floor())
	match op[0]:
		"walk","jump","burst":
			var dx = op[1]-p.x
			axis = signf(dx) if absf(dx)>2.5 else 0.0
			if op[0]=="walk":
				done = axis == 0.0
			else:
				jump = age==1
				done = age>3 and player.is_on_floor()
				if op[0]=="burst" and age==(op[3] if op.size()>3 else 13):
					shot = Vector2(-op[2],sqrt(1-op[2]*op[2]))
		"wait": done = age>=op[1]
		"land": done = age>5 and player.is_on_floor()
		"drift_right":
			done = age>5 and player.is_on_floor()
			axis = 0.0 if done else 1.0
	if done:
		step+=1
		age=0
	r.set_move_axis(axis)
	r.set_aim(r.current_device,shot)
	if jump:
		r.request_action(&"jump")
	if shot:
		r.primary_release(shot)

func machinery():
	var p = player.position
	if cycle<0:
		var boarding = p.x>lifts[0].position.x+10 and p.x<1570 and p.y>1500
		var recall = not baseline and p.x>=1580 and p.x<1650 and abs(p.y-1012)<2
		if player.is_on_floor() and (boarding or recall):
			cycle=0
		else:
			return
	cycle+=1
	var progress = smoothstep(30,192,cycle)
	if cycle>192:
		progress=1.0-smoothstep(312,474,cycle)
	if cycle>=474:
		cycle=-1
	lifts[0].position=Vector2(plan.lifts[0][0],1530-480*progress)

func adapt():
	if not baseline:
		plan.ledges[1]=[970,1050,455]
		plan.lifts[0]=[1425,1530,155,1425,1050]
	path = [
		["wait",30], ["walk",1068], ["jump",1154], ["walk",1200], ["jump",1290],
		["walk",1460], ["wait",192], ["walk",1540], ["jump",1645],
		["walk",1932], ["burst",2200,1.0],
		["walk",2255], ["jump",2340], ["walk",2380], ["jump",2460],
		["walk",2515], ["jump",2600], ["walk",2960]
	]
	if scenario=="rescue":
		path=path.slice(0,10)+[["walk",2040],["land"],["wait",30],["jump",2126],["wait",15],["jump",2200]]+path.slice(11)
	elif scenario=="reverse":
		entry="d006"
		path=[["wait",20],["walk",2200],["land"],["burst",1920,-1.0],["walk",1610]]
		if baseline:
			path.append(["wait",425])
		else:
			path.append_array([["wait",199],["walk",1490],["land"],["wait",255]])
	elif scenario=="jump_only":
		path=path.slice(0,10)+[["jump",2200],["wait",10]]
	elif scenario=="shaft_held":
		entry="d014"
		path=[["drift_right"],["wait",15]]
	elif scenario.begins_with("shaft"):
		entry="d014"
		path=[["walk",1400 if scenario=="shaft_right" else 1250],["land"],["wait",15]]
	elif scenario.is_valid_int():
		path[9][1]=int(scenario)
		path=path.slice(0,11)+[["wait",10]]
