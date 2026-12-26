extends RefCounted
## Scripted input replaces physical adapters only. The controller consumes it normally.
const SOURCE := &"keyboard_mouse"
var commands: Array
var segment := -1
var remaining := 0
var trace := []
var path: String

func setup(keys: String, output: String) -> String:
	var rows = JSON.parse_string(FileAccess.get_file_as_string(keys))
	if not rows is Array or rows.is_empty(): return "Missing replay input: "+keys
	for row in rows:
		if not row is Array or row.size() not in [2,4] or not row[1] is String:
			return "Expected [ticks, buttons, optional x, y]"
		if not str(row[0]).is_valid_float() or int(row[0]) < 1 or int(row[0]) != row[0]:
			return "Expected a positive integer tick count"
	commands = rows
	path = output
	return ""

func drive(router: InputRouter, active: bool) -> void:
	var edge := remaining <= 0
	if edge:
		segment += 1
		remaining = int(commands[segment][0])
	remaining -= 1
	if not active: return
	var command: Array = commands[segment]
	var keys: String = command[1]
	router.set_source_axis(SOURCE,int("R" in keys)-int("L" in keys),true)
	router.set_jump_held(SOURCE,"J" in keys)
	if not edge: return
	if "D" in keys: router.request_action(&"drop_through")
	if "E" in keys: router.request_action(&"interact")
	# A tap releases E / right mouse on the first tick. Aim is relative
	# to the hook origin, just like KeyboardMouseAdapter.world_hook_direction.
	if "H" in keys and router.grapple_available:
		var aim := Vector2(command[2],command[3]) if command.size() >= 4 else Vector2.UP
		router.cancel_actions_for(&"shoot_release")
		router.set_aim(SOURCE,aim,false)
		router.request_action(&"grapple",aim)
	elif "S" in keys:
		var dir := Vector2(command[2],command[3]) if command.size() >= 4 else Vector2.RIGHT
		router.set_aim(SOURCE,dir,false)
		router.request_action(&"weapon_skill",dir)
	elif "F" in keys:
		var dir := Vector2(command[2],command[3]) if command.size() >= 4 else Vector2.DOWN
		router.set_aim(SOURCE,dir,false)
		router.primary_release(dir)

func observe(visit, chain: bool) -> bool:
	var room: FixedWorldRoom = visit.room
	var player: PlayerMotor = visit.player
	var ctrl: PlayerController = visit.controller
	var enemies := []
	for uid: String in room.enemies:
		var actor: EnemyActor = room.enemies[uid]
		if actor.get_meta("fixed_dive",false): continue # reported through the flock trace
		enemies.append({"uid":uid, "x":actor.motor.position.x, "y":actor.motor.position.y,
			"hp":actor.health.current,"state":str(actor.attack_behavior.state) if actor.attack_behavior else "idle"})
	var row: Dictionary = visit.resources_at_exit()
	row.merge({"t":visit.tick,"x":player.position.x,"y":player.position.y,
		"vx":player.velocity.x,"vy":player.velocity.y,"floor":player.is_on_floor(),
		"wind_y":player.wind_velocity.y,"events":visit.events,"enemies":enemies,
		"cd":ctrl.shoot_ability.cooldown_remaining,"jumps":ctrl.jump_ability.used_jumps})
	if visit.data.has("gun"):
		# Opening meters predate the traversal columns.
		for key in ["W","gear","discovered"]: row.erase(key)
	else:
		row.wall = ctrl.traversal.state == &"wall_attach"
		row.state = str(ctrl.traversal.state)
		row.exit = visit.passage
	if chain:
		row.room = room.room_id
		row.exit = visit.passage
	row.merge(visit.parts.observe())
	for key in ["detail","extra"]:
		if room.has_meta(key+"_trace"): row[key] = room.get_meta(key+"_trace").duplicate(true)
	trace.append(row)
	return segment == commands.size()-1 and remaining == 0

func finish() -> String:
	var file := FileAccess.open(path+".part",FileAccess.WRITE)
	if not file: return "Cannot create trace: "+path
	file.store_string(JSON.stringify(trace))
	file.close()
	if DirAccess.rename_absolute(path+".part",path) != OK: return "Cannot publish trace: "+path
	return ""
