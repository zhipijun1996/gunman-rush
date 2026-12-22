extends "res://tests/room_play_world.gd"
## One live stage. Only viewport fingers and F6 drive this run.
const Record = preload("res://game/room_play/stage/record.gd")
const Replay = preload("res://game/room_play/replay.gd")
var folder := OS.get_cmdline_user_args()[0]
var tape := Replay.new()
var sampler := Record.new()
var frame := -1
const SWAPS := [146,242,630,756,922,1042,1530,1662,1910,2030,2940,3072]
var actions := []
var stage: Stage

class Fingers extends Touch:
	var log := []
	var tick := -1

	func finger(index: int, point: Vector2, down: bool) -> void:
		log.append([tick,index,"press" if down else "lift",point.x,point.y])
		super.finger(index,point,down)

	func drag(index: int, point: Vector2) -> void:
		log.append([tick,index,"drag",point.x,point.y])
		super.drag(index,point)

func rebind(id: String) -> void:
	super.rebind(id)
	var ctrl := host.active.controller
	ctrl.jump_ability.jumped.connect(func(): stage.events.append("jump"))
	ctrl.shoot_ability.shot_fired.connect(func(_a,_b): stage.events.append("shot"))
	ctrl.landed.connect(func(): stage.events.append("land"))

func advance() -> void:
	frame += 1
	stage.tick = frame
	(touch as Fingers).tick = frame
	if frame in SWAPS or frame-1 in SWAPS:
		var event := InputEventKey.new()
		event.keycode = KEY_F6
		event.pressed = frame in SWAPS
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		if Input.is_key_pressed(KEY_F6):
			stage.select(not stage.geometry)
			actions.append([frame,"F6",stage.geometry])

func observe() -> void:
	if frame < 0: return
	sampler.observe(tape)
	if frame%120 == 0:
		print(frame," ",stage.active.room.room_id," ",player.position," hp=",tape.trace.back().hp)

func start_host() -> void:
	seed(86)
	Engine.max_physics_steps_per_frame = 1
	touch = Fingers.new()
	stage = Stage.new()
	stage.start_room = "P05"
	stage.start_edge = "right"
	stage.slot = profile
	host = stage
	host.room_changed.connect(rebind)
	root.add_child(host)
	current_scene = host
	slot = host.storage.path
	host.add_child(sampler)
	sampler.setup(stage,{"visible":true,"frames":folder+"/raw","step":2})
	physics_frame.connect(advance)
	process_frame.connect(observe)
	await ticks(22)

func approach() -> bool:
	# Viewport fingers adapted from the M8 P05/01 main route.
	touch.move(-1)
	await ticks(85)
	touch.fire(Vector2.DOWN)
	await ticks(35)
	touch.fire(Vector2(1,.60))
	await ticks(25)
	touch.fire(Vector2(1,.1))
	await ticks(88)
	touch.move(0)
	await ticks(31)
	touch.move(1)
	touch.jump(true)
	await ticks(22)
	touch.fire(Vector2.DOWN)
	await ticks(34)
	touch.jump(false)
	touch.move(0)
	await ticks(22)
	return await stand(136)

func route() -> void:
	if not verify(await approach(),"reach the launch shelf from the east"): return
	print("P05 shelf ",frame," ",player.position)
	touch.jump(true)
	if not verify(await cross("P06","d005") and await stand(1638),"jump through grate"): return
	if not verify(await walk(1320) and await collect("coin20_P06",35),"one ordinary cache"): return
	if not verify(await walk(845) and await stand(1638),"walk to grate"): return
	if not verify(await play(ROAD) and await stand(1232),"take the original low road"): return
	if not verify(await play([["walk",2335],["jump",1,14],["boost",1,-0.9,1,20],["land",1],
			["right",1],["jump",1,14],["boost",1,-0.89,1,17],["land",1]]) and await stand(834),"climb to arena"): return
	if not verify(await side("P07","d006",1) and await stand(484),"P07 receiving apron"): return
	if not verify(await arena_route(),"fight and return"): return
	if not verify(host.active.services.ledger().gold==70,"receive the arena purse"): return
	if not verify(await side("P06","d006",-1) and await stand(834),"back to P06"): return
	if not verify(await play([["walk",2740],["jump",-1,15],["boost",-1,-1,-1,36],["walk",1420]]) and await stand(1152),"cross bridge"): return
	if not verify(await walk(934),"walk to the well"): return
	await ticks(60)
	if player.position.y < 1500: await drop()
	if not verify(await stand(1638) and await walk(845),"walk back to grate"): return
	await drop()
	if not verify(await cross("P05","d005") and await stand(136),"return to P05"): return
	await ticks(90)

func run() -> void:
	await start_host()
	await route()
	if frame % 2: await physics_frame
	physics_frame.disconnect(advance)
	process_frame.disconnect(observe)
	var file := FileAccess.open(folder+"/trace.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"rows":tape.trace,"inputs":(touch as Fingers).log,"swaps":actions}))
	file.close()
	await stop_host()
	print("LINKED CAPTURE failures=",failures," checks=",checks," ticks=",frame)
	quit(1 if failures else 0)
