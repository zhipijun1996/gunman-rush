extends "res://game/room_play/run.gd"
## Run at --fixed-fps 60. Exercise live adapters, not replay commands or teleports.
const Geometry = preload("res://game/room_play/views/geometry.gd")
var failures := 0
var checks := 0

func check(ok: bool, what: String) -> void:
	checks += 1
	if ok: return
	failures += 1
	push_error(what)

func press(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func frames(count: int) -> void:
	for i in count: await process_frame

func walk(code: Key, target: String) -> void:
	press(code,true)
	for i in 60:
		await process_frame
		if stopped or visit.data.id == target: break
	press(code,false)
	await frames(2)
	check(visit.data.id == target,"Expected "+target+" after walking from previous seam")

func forest_latch() -> void:
	# Only the legacy forest-side arrival can operate d223.
	options.view = ""
	next_room = ["P01","left"]
	await frames(4)
	var gate := visit.parts.west
	var wall := gate.wall
	press(KEY_D,true)
	await frames(63)
	press(KEY_D,false)
	await frames(4)
	check(gate.at_latch() and gate.arch.visible and wall.collision_layer==1,"reach the closed forest gate")
	press(KEY_UP,true)
	await frames(10)
	press(KEY_UP,false)
	press(KEY_F6,true)
	await frames(2)
	press(KEY_F6,false)
	check(not gate.arch.visible and gate.lift>0 and gate.lift<gate.CLEAR and wall.position.y==902-gate.lift
		and wall.collision_layer==1,"study follows a moving locked gate")
	await frames(2)
	press(KEY_F6,true)
	await frames(2)
	press(KEY_F6,false)
	await frames(16)
	check(visit.parts.west==gate and gate.wall==wall and gate.arch.visible and gate.lift==gate.CLEAR
		and wall.collision_layer==0,"same gate finishes rising in the painted view")

func _start() -> void:
	_prepare(["P02","left","legacy","hp=3","energy=77","ammo=1","coins=5","gear=1","W","discovered"])
	await frames(3)
	check(replay == null and options.visible,"Expected playable entry")
	check(visit.player.get_node("KeyboardMouseAdapter").can_process(),"Keyboard inactive")
	check(visit.player.get_node("GamepadAdapter").can_process(),"Gamepad inactive")
	check(visit.player.is_on_floor(),"Failed to settle on entry")
	var first := visit.lifetime
	await walk(KEY_A,"P01")
	check(not first.active,"Prior room lifetime still active")
	check(visit.entry == "right" and visit.controller.shoot_ability.enabled,"Return lost sidearm")
	check(visit.resources_at_exit().hp == 3 and visit.resources_at_exit().W,"Return lost health or ability")
	check(not visit.known and not visit.coins and not visit.gear,"Other room inherited local pickups")
	await walk(KEY_D,"P02")
	check(visit.entry == "left" and visit.known and visit.coins == 5 and visit.gear == 1,"Local state lost")
	var previous := visit.lifetime
	press(KEY_F5,true)
	await frames(3)
	press(KEY_F5,false)
	await frames(2)
	check(not previous.active and visit.tick < 6 and visit.tick >= 2,"F5 did not retry exactly once")
	check(visit.entry == "left" and visit.resources_at_exit().hp == 3,"Retry lost entry state")
	var original := visit.room.platforms.duplicate()
	var start := visit.player.position
	options.view = "geometry"
	next_room = ["P02","left"]
	await frames(6)
	check(visit.room.get_children().any(func(node): return node is Geometry),"No alternate view")
	check(visit.room.platforms == original and visit.player.position == start,"View changed geometry or landing")
	next_room = ["P03","p04"]
	await frames(3)
	press(KEY_A,true)
	await frames(25)
	press(KEY_A,false)
	check(stopped and visit.passage == "d003","Unlinked exit did not stop")
	press(KEY_F5,true)
	await frames(2)
	press(KEY_F5,false)
	await frames(2)
	check(not stopped and visit.entry == "p04" and visit.player.is_on_floor(),"Failed to retry at boundary")
	await forest_latch()
	print("room_play_host: %d checks, %d failures" % [checks,failures])
	quit(int(failures > 0))
