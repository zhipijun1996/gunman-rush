extends Node
## Input-only playthroughs, one physics tick per 1/60 s. For --case=probe,
## set SPACE_PROBE or write $SPACE_OUT/probe.json. Replay the same steps with
## new actions appended to continue. No settling ticks are implicitly added.
## {"port":1,"gear":"","steps":[["wait",6],["walk",1080],["jump",1,18],["boost",1,-1,1,26]]}
## gear = "" | "W" | "H" | "WH". Positive x right, positive y down.
## ["left"|"right"|"wait", ticks], ["walk", target_x, max_ticks=180]
## ["jump", axis, ticks, hold=ticks], ["drop", axis, ticks]
## ["boost"|"hook", dx, dy, axis, ticks]   boost is desired travel, hook is aim
## ["land"|"wall", axis, max_ticks=120]   stop on floor / wall attachment
## ["climb", axis, ticks]   keep pressing toward wall and jump on attachment
## ["port", entry]   test re-entry with earned progress and current gear, one idle tick
## End-of-step screenshot on X11 for probe only: SPACE_PHOTO=1.
## --case=manual: at 60 fps wait after drawing, signal ready, read input.json
## as steps. [] ends the session. Do not pause the tree between actions:
## InputRouter would cancel held actions, traversal and pending releases.
signal probe_finished
const DEVICE := &"keyboard_mouse"
const ROUTES := {
	"forward": {"steps":[
		["right",6],["jump",1,4],["boost",1,0,1,24],["jump",1,4],["boost",1,0,1,22],
		["jump",1,14],["boost",1,-0.34,1,20],["land",1],["walk",1670],["jump",1,8],
		["boost",1,0,1,23],["jump",1,23],["land",1],["right",2],["jump",1,11],
		["boost",1,-0.46,1,20],["land",1],["right",3],["walk",2335],["jump",1,14],
		["boost",1,-0.9,1,20],["land",1],["right",1],["jump",1,14],["boost",1,-0.89,1,17],
		["land",1],["jump",1,3],["boost",1,0,1,40]
	]},
	"chase": {"steps":[
		["right",6],["jump",1,4],["boost",1,0,1,24],["jump",1,4],["boost",1,0,1,22],
		["jump",1,14],["boost",1,-0.34,1,20],["land",1],["walk",1670],["jump",1,8],
		["boost",1,0,1,23],["jump",1,23],["land",1],["right",2],["jump",1,11],
		["boost",1,-0.46,1,20],["land",1],["right",3],["walk",2378],["jump",1,14],
		["boost",1,-0.9,1,20],["land",1],["wait",3],["jump",-1,23],["land",-1],
		["jump",0,10],["boost",0,-1,-1,17],["land",-1],["walk",2295],["right",2],
		["wait",25],["boost",-1,0,-1,24],["walk",2135],["jump",-1,18],["land",-1],
		["walk",1816],["wait",32],["jump",-1,9],["boost",-1,0.9,-1,16],["land",-1],
		["walk",1080],["wait",19],["walk",992],["land",0],["wait",14],
		["jump",-1,12],["boost",-0.38,-1,-1,15],["land",-1],["wait",8],["jump",-1,10],
		["boost",0,-1,-1,15],["land",-1],["jump",1,21],["land",1],["wait",4],
		["jump",-1,14],["boost",-0.5,-1,-1,18],["land",-1],["walk",470],["left",2],
		["wait",25],["boost",1,0,0,14],["wait",24],["walk",625],["land",0],
		["wait",12],["walk",778],["land",0],["wait",15],["walk",927],
		["land",0],["wait",63],["right",6],["jump",1,4],["boost",1,0,1,24],
		["jump",1,4],["boost",1,0,1,22],["jump",1,14],["boost",1,-0.34,1,20],["land",1],
		["walk",1678],["jump",1,21],["land",1],["jump",1,21],["land",1],
		["walk",2335],["jump",1,14],["boost",1,-0.9,1,20],["land",1],["right",1],
		["jump",1,14],["boost",1,-0.89,1,17],["land",1],["jump",1,3],["boost",1,0,1,40]
	]},
	"fall": {"steps":[
		["wait",14],["walk",1400],["jump",1,20],["land",1],["walk",1680],
		["jump",1,9],["boost",1,0,1,10],["land",1],["jump",1,8],["boost",1,-1,1,10],
		["land",1],["wait",12],["jump",1,11],["boost",1,-0.52,1,10],["land",1],
		["walk",2378],["jump",1,14],["boost",1,-0.9,1,20],["land",1],["wait",3],
		["jump",-1,23],["land",-1],["jump",0,10],["boost",0,-1,-1,17],["land",-1],
		["walk",2295],["right",2],["wait",25],["boost",-1,0,-1,24],["walk",1810],
		["wait",92],["land",0],["wait",12],["jump",1,12],["boost",0,-1,0,16],
		["land",0],["jump",-1,12],["boost",-0.5,-1,-1,18],["land",-1],["walk",1080],
		["walk",1000],["land",0],["wait",9],["drop",0,28],["land",0],
		["wait",6],["drop",0,20]
	]},
	"wall": {"gear":"W","port":2,"steps":[
		["walk",2740],["jump",-1,15],["boost",-1,-1,-1,36],["walk",1420,350],["jump",-1,13],
		["boost",0,-1,1,12],["climb",1,200]
	]},
	"hook": {"gear":"H","steps":[
		["walk",830],["jump",-1,11],["boost",-1,-0.3,-1,20],["land",-1],["right",7],
		["jump",-1,10],["boost",0,-1,-1,14],["land",-1],["walk",432],["jump",-1,11],
		["boost",-1,-0.6,-1,21],["land",-1],["walk",225],["jump",-1,20],["land",-1],
		["wait",6],["jump",1,13],["boost",0.35,-1,0,18],["land",0],["jump",0,12],
		["boost",0,-1,0,11],["hook",-1,0.08,-1,95]
	]},
	"left": {"steps":[
		["walk",830],["jump",-1,11],["boost",-1,-0.3,-1,20],["land",-1],["right",7],
		["jump",-1,10],["boost",0,-1,-1,14],["land",-1],["walk",432],["jump",-1,11],
		["boost",-1,-0.6,-1,21],["land",-1],["walk",225],["jump",-1,20],["land",-1],
		["wait",6],["jump",1,13],["boost",0.35,-1,0,18],["land",0],["wait",12],
		["jump",1,12],["boost",0.7,-1,1,18],["land",1],["walk",470],["left",2],
		["wait",25],["boost",1,0,0,14],["wait",24],["walk",625],["land",0],
		["wait",12],["walk",778],["land",0],["wait",15],["walk",927],
		["land",0],["wait",43],["walk",868],["jump",0,12],["boost",0,-1,0,15],
		["land",0],["wait",12],["jump",1,12],["boost",0.38,-1,1,15],["land",1],
		["walk",1360],["jump",1,20],["land",1],["walk",1524],["jump",1,12],
		["boost",0.3,-1,1,14],["land",1],["walk",1816],["jump",1,20],["land",1],
		["walk",1956],["jump",1,14],["boost",0.9,-1,1,16],["land",1],["walk",2450],
		["jump",1,6],["boost",1,0,1,27],["land",1],["right",80]
	]}
}
var room
var actor: PlayerController
var player: PlayerMotor
var out_dir := OS.get_environment("SPACE_OUT")
var take: String
var trace: FileAccess
var steps: Array
var index := 0
var age := 0
var limit := 0
var axis := 0.0
var jump := false
var aim := Vector2.ZERO
var accepted := ""
var fired := false
var done := false

func _rescue() -> Array:
	# Follow chase to the right dock, watch the first sail, then return via
	# the left bell. At the foot of the well take the basket instead of the tunnel.
	var chase: Array = ROUTES.chase.steps
	return [["wait",135]] + chase.slice(0,44) + [["wait",98]] + chase.slice(45,71) + [
		["wait",78],["walk",972],["jump",0,12],["boost",0,-1,0,15],["land",0],
		["wait",255],["jump",1,22],["land",1],
		["walk",1138],["wait",204],
		["walk",934],["land",0],["wait",8],["drop",0,22],["land",0],["wait",23],["drop",0,22]
	]

func setup(host, case_name: String) -> void:
	room = host
	player = room.player
	actor = room.actor
	take = case_name
	var data: Variant = ROUTES.get(take)
	if take == "rescue":
		data = {"steps":_rescue()}
	if take == "probe":
		var source := OS.get_environment("SPACE_PROBE")
		if source.is_empty():
			source = FileAccess.get_file_as_string(out_dir.path_join("probe.json"))
		data = JSON.parse_string(source)
		if data is Array:
			data = {"steps":data}
	if take == "manual":
		data = {"steps":[]}
	if not data is Dictionary or not data.get("steps") is Array or (data.steps.is_empty() and take != "manual"):
		_error("Unknown or empty case " + take)
		return
	var gear := str(data.get("gear",""))
	var port := int(data.get("port",1))
	if port not in [1,2,3,4] or gear not in ["","W","H","WH"]:
		_error("Invalid port or gear")
		return
	steps = data.steps
	for i in steps.size():
		if not _valid_step(steps[i]):
			_error("Invalid step %d: %s" % [i,steps[i]])
			return
	room.restart(port,gear == "WH")
	if gear == "W" or gear == "H":
		room.gear(gear == "W",gear == "H")
	actor.jump_ability.accepted_jump.connect(func(kind, _serial, _center): accepted = str(kind))
	actor.shoot_ability.shot_fired.connect(func(_direction, _id): fired = true)
	trace = FileAccess.open(out_dir.path_join(take + ".csv"),FileAccess.WRITE)
	if trace == null:
		_error("Cannot write trace to " + out_dir)
		return
	trace.store_line("tick,x,y,cx,cy,grounded,collected,step,axis,jump,aim_x,aim_y,exit,command,age,accepted_jump,fired,traversal,charges,vx,vy,bells,shortcut,bridge,R,rx,ry,L,lx,ly,latch,port,beetle,ferry,deck_y,riding,saved,ferry_age")
	if take == "manual":
		get_tree().paused = true
		_manual_input(true)

func _error(reason: String) -> void:
	push_error(reason)
	done = true
	get_tree().quit(2)

func _valid_step(value: Variant) -> bool:
	if not value is Array or value.is_empty():
		return false
	for i in range(1,value.size()):
		if typeof(value[i]) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(value[i]):
			return false
	match value[0]:
		"port":
			return value.size()==2 and value[1]==int(value[1]) and int(value[1]) in [1,2,3,4]
		"left","right","wait":
			if value.size()!=2: return false
		"walk":
			if value.size() == 2: return true
			if value.size()!=3: return false
		"wall","land","drop","climb":
			if value.size()!=3 and not (value[0] in ["wall","land"] and value.size()==2): return false
			if absf(value[1])>1: return false
			if value.size()==2: return true
		"jump":
			if value.size() not in [3,4] or absf(value[1])>1: return false
			if value.size()==4 and value[3]>value[2]: return false
			if value[2]<1 or value[2]!=int(value[2]): return false
		"boost","hook":
			if value.size()!=5 or absf(value[3])>1 or Vector2(value[1],value[2]).is_zero_approx(): return false
		_: return false
	return value[-1]>=1 and value[-1]==int(value[-1])

func before(_tick: int) -> void:
	if done or index >= steps.size(): return
	var step: Array = steps[index]
	var held_before := jump
	jump = false
	fired = false
	accepted = ""
	aim = Vector2.ZERO
	match step[0]:
		"port":
			var wall := actor.traversal.wall_enabled
			var hook := actor.traversal.hook_enabled
			room.restart(int(step[1]),false)
			room.gear(wall,hook)
			axis = 0.0
			limit = 1
		"walk":
			if age == 0:
				axis = signf(step[1]-player.global_position.x)
				limit = int(step[2]) if step.size()>2 else 180
		"left","right","wait":
			axis = {"left":-1.0,"right":1.0,"wait":0.0}[step[0]]
			limit = int(step[1])
		"boost","hook":
			axis = step[3]
			limit = int(step[4])
			if age == 0:
				aim = Vector2(step[1],step[2]).normalized()
				if step[0] == "boost": aim = -aim
		_:
			axis = step[1]
			limit = int(step[2]) if step.size()>2 else 120
			match step[0]:
				"jump": jump = age < (int(step[3]) if step.size()>3 else limit)
				"drop": jump = age == 0
				"climb": jump = actor.traversal.state == &"wall_attach" and not held_before
	actor.router.set_move_axis(axis)
	actor.router.set_look_axis(DEVICE,1.0 if step[0]=="drop" and jump else 0.0)
	actor.router.set_jump_held(DEVICE,jump)
	if not aim.is_zero_approx():
		actor.router.request_action(&"grapple" if step[0]=="hook" else &"shoot_release",aim)

func after(tick: int) -> void:
	if done: return
	var step: Array = steps[index]
	var p := player.global_position
	var center: Vector2 = room.camera.get_screen_center_position()
	var v := player.get_real_velocity()
	var record := PackedStringArray([tick,p.x,p.y,center.x,center.y,int(player.is_on_floor()),
		int(room.collected),index,axis,int(jump),aim.x,aim.y,room.exit_id,step[0],age,accepted,
		int(fired),actor.traversal.state,actor.action_resources.shot_charges,v.x,v.y])
	var m = room.mechanism
	if m:
		record.append_array(PackedStringArray([m.bell_count,int(m.shortcut_open),m.bridge_state,
			m.bells.R.state,m.bells.R.wave.x,m.bells.R.wave.y,
			m.bells.L.state,m.bells.L.wave.x,m.bells.L.wave.y]))
	else:
		record.resize(record.size()+9)
	record.append_array(PackedStringArray([int(room.latch_open),room.port,room.hazard.phase if room.hazard else -1]))
	var ferry = room.get("ferry")
	if ferry:
		record.append_array(PackedStringArray([ferry.phase,ferry.deck.position.y,
			int(ferry.riding),int(ferry.saved),ferry.age]))
	else:
		record.resize(record.size()+5)
	trace.store_csv_line(record)
	age += 1
	var reached := false
	match step[0]:
		"walk": reached = (step[1]-p.x)*axis <= 0
		"land": reached = player.is_on_floor()
		"wall": reached = actor.traversal.state == &"wall_attach"
	if reached or age>=limit or room.exit_id>0:
		index += 1
		age = 0
	if room.exit_id>0 or index>=steps.size():
		if take == "manual":
			trace.flush()
			_manual_input(false)
			return
		done = true
		trace.close()
		print("%s tick=%d center=%s grounded=%s state=%s collected=%s exit=%d" %
			[take,tick,p,player.is_on_floor(),actor.traversal.state,room.collected,room.exit_id])
		_finish()

func _finish() -> void:
	if take=="probe" and not probe_finished.get_connections().is_empty():
		probe_finished.emit()
		return
	var tree := get_tree()
	if take=="probe" and OS.get_environment("SPACE_PHOTO")=="1" and DisplayServer.get_name()=="X11" and OS.get_environment("SPACE_FRAMES").is_empty():
		tree.paused = true
		for i in 3:
			await RenderingServer.frame_post_draw
		var photo := get_viewport().get_texture().get_image()
		tree.quit(photo.save_png(out_dir.path_join("end.png")))
		return
	if room.exit_id>0:
		tree.paused = true
		await tree.create_timer(0.3,true,true).timeout
	tree.quit()

func _manual_input(initial: bool) -> void:
	var tree := get_tree()
	var ready_path := out_dir.path_join("ready")
	var input_path := out_dir.path_join("input.json")
	if DisplayServer.get_name()=="X11":
		await RenderingServer.frame_post_draw
		var photo := get_viewport().get_texture().get_image()
		if photo.save_png(out_dir.path_join("end.png")) != OK:
			_error("Cannot write end.png")
			return
	else:
		await tree.process_frame
	var status := "ready"
	while true:
		var flag := FileAccess.open(ready_path, FileAccess.WRITE)
		if flag == null:
			_error("Cannot write ready")
			return
		flag.store_line("exit=%d" % room.exit_id if room.exit_id else status)
		flag.close()
		if room.exit_id:
			done = true
			trace.close()
			tree.quit()
			return
		while not FileAccess.file_exists(input_path):
			OS.delay_msec(50)
		var next: Variant = JSON.parse_string(FileAccess.get_file_as_string(input_path))
		DirAccess.remove_absolute(ready_path)
		DirAccess.remove_absolute(input_path)
		if not next is Array or not next.all(_valid_step):
			status = "invalid steps"
			continue
		if next.is_empty():
			done = true
			trace.close()
			tree.quit()
			return
		steps.append_array(next)
		if initial: tree.paused = false
		return
