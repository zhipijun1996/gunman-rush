extends Node
## Input-only replay at 60 Hz. CW_PROBE='[["wait",15],["walk",420]]'
## "walk",targetX[,timeout]    "land",axis[,timeout]    "left|right|wait",ticks
## "jump",axis,ticks[,hold]    "drop",axis,ticks        "interact",ticks
## "boost",travelX,travelY,axis,ticks    "fire",aimX,aimY,axis,ticks
## "retry" repeats the same reset as R.
## "port",1|2 is a manual re-entry after a crossing, equivalent to 1/2.
const DEVICE := &"keyboard_mouse"
const ROUTES := "res://crosswind/routes.json"
var room
var actor: PlayerController
var player: PlayerMotor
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
var trace: FileAccess
var live := false

func setup(host, case_name: String) -> void:
	room = host
	live = case_name=="live" and OS.get_environment("CW_LIVE")=="1"
	actor = room.actor
	player = room.player
	var routes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROUTES))
	var data: Variant = routes.get(case_name)
	if case_name=="live": data = [["wait",6]]
	if case_name in ["live","probe"] and not OS.get_environment("CW_PROBE").is_empty():
		data = JSON.parse_string(OS.get_environment("CW_PROBE"))
	if not data is Array:
		_error("Unknown replay " + case_name)
		return
	for part in data:
		if part is String and routes.has(part):
			steps.append_array(routes[part])
		else:
			steps.append(part)
	if steps.is_empty() or not steps.all(_valid):
		_error("Missing or invalid input sequence")
		return
	actor.jump_ability.accepted_jump.connect(func(kind, _serial, _center): accepted = str(kind))
	actor.shoot_ability.shot_fired.connect(func(_dir, _id): fired = true)
	trace = FileAccess.open(OS.get_environment("CW_OUT").path_join("inputs.csv"), FileAccess.WRITE)
	if not trace:
		_error("Cannot write inputs.csv")
		return
	var header := "tick,step,age,command,axis,jump,aim_x,aim_y,accepted_jump,fired,x,y,ground,charges,hp,cleared,exit,port"
	for i in room.mechanics.enemies.size():
		header += ",x%d,y%d,hp%d,state%d" % [i,i,i,i]
	trace.store_line(header)

func _error(reason: String) -> void:
	push_error(reason)
	done = true
	get_tree().quit(2)

func _valid(step: Variant) -> bool:
	if not step is Array: return false
	if step == ["retry"]: return true
	if step.size()<2: return false
	for i in range(1,step.size()):
		if typeof(step[i]) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(step[i]): return false
	match step[0]:
		"port": return step.size()==2 and int(step[1]) in [1,2]
		"walk":
			if step.size()==2: return true
			if step.size()!=3: return false
		"land":
			if step.size()==2: return absf(step[1])<=1
			if step.size()!=3 or absf(step[1])>1: return false
		"jump","drop":
			if step.size() not in [3,4] or absf(step[1])>1: return false
			if step.size()==4 and (step[0]=="drop" or step[3]>step[2]): return false
			if step[2]<1 or step[2]!=int(step[2]): return false
		"boost","fire":
			if step.size()!=5 or absf(step[3])>1 or Vector2(step[1],step[2]).is_zero_approx(): return false
		"left","right","wait","interact":
			if step.size()!=2: return false
		_: return false
	return step[-1]>=1 and step[-1]==int(step[-1])

func before(_tick: int) -> void:
	if done: return
	if live and index == steps.size():
		_read_live()
		if done: return
	var step: Array = steps[index]
	jump = false
	fired = false
	accepted = ""
	aim = Vector2.ZERO
	match step[0]:
		"retry":
			room.restart(1,false,true)
			axis = 0.0
			limit = 1
		"port":
			if room.exit_id != int(step[1]):
				_error("Expected crossing before re-entry")
				return
			room.restart(int(step[1]),false)
			axis = 0.0
			limit = 1
		"walk":
			if age == 0:
				axis = signf(step[1]-player.position.x)
				limit = int(step[2]) if step.size()>2 else 180
		"left","right","wait","interact":
			axis = {"left":-1.0,"right":1.0,"wait":0.0,"interact":0.0}[step[0]]
			limit = int(step[1])
			if age==0 and step[0]=="interact": actor.router.request_action(&"interact")
		"boost","fire":
			axis = step[3]
			limit = int(step[4])
			if age == 0:
				aim = Vector2(step[1],step[2]).normalized()
				if step[0] == "boost": aim = -aim
		_:
			axis = step[1]
			limit = int(step[2]) if step.size()>2 else 120
			if step[0]=="jump": jump = age < (int(step[3]) if step.size()>3 else limit)
			if step[0]=="drop": jump = age == 0
	actor.router.set_move_axis(axis)
	actor.router.set_look_axis(DEVICE,1.0 if step[0]=="drop" and jump else 0.0)
	actor.router.set_jump_held(DEVICE,jump)
	if not aim.is_zero_approx():
		actor.router.request_action(&"shoot_release",aim)

func after(tick: int) -> void:
	if done: return
	var step: Array = steps[index]
	var p := player.position
	var row := PackedStringArray([tick,index,age,step[0],axis,int(jump),aim.x,aim.y,accepted,int(fired),
		p.x,p.y,int(player.is_on_floor()),actor.action_resources.shot_charges,
		actor.actor_resources.health.current,int(room.mechanics.cleared),room.exit_id,room.port])
	# HP is pre-commit. capture.gd samples events after the damage policy.
	for enemy in room.mechanics.enemies:
		var at: Vector2 = enemy.motor.position
		row.append_array(PackedStringArray([at.x,at.y,enemy.health.current,
			enemy.attack_behavior.state if enemy.attack_behavior else ""]))
	trace.store_csv_line(row)
	age += 1
	var reached := false
	match step[0]:
		"walk": reached = (step[1]-p.x)*axis <= 0
		"land": reached = player.is_on_floor()
	if reached or age >= limit or room.exit_id:
		index += 1
		age = 0
	if live and index == steps.size(): return
	if index >= steps.size() or (room.exit_id and steps[index][0] != "port"):
		done = true
		trace.close()

# Block between physics ticks so submitting more steps cannot reset held keys
# or advance the threat while someone is inspecting the last captured frame.
func _read_live() -> void:
	var dest := OS.get_environment("CW_OUT")
	var req := dest.path_join("next")
	trace.flush()
	FileAccess.open(dest.path_join("ready"),FileAccess.WRITE).store_line("ready")
	while not FileAccess.file_exists(req): OS.delay_msec(25)
	var value: Variant = JSON.parse_string(FileAccess.get_file_as_string(req))
	DirAccess.remove_absolute(req)
	if not value is Array or not value.all(_valid):
		_error("Invalid steps")
		return
	if value.is_empty():
		done = true
		trace.close()
	else:
		steps.append_array(value)
