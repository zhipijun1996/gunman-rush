extends "res://tests/plains_p06.gd"
## From repository root:
## bash tools/godot.sh --headless --path production --fixed-fps 60 --script "$PWD/tools/m56/compare.gd"
## P05 south approach, initial gun. Reset the same actors between pit trials.
## Times in cues are physics frames from the first aim opportunity in each trial.

var landing: Vector2
var beetle: EnemyActor
var origin_tick: int
var events: Array
var cues: Array[StringName]

func cue(kind: StringName) -> void:
	events.append([kind, Engine.get_physics_frames() - origin_tick])
	cues.append(kind)

func prepare() -> bool:
	host.active.controller.reset_at(landing)
	beetle.reset()
	beetle.attack_behavior.reset()
	await ticks(3)
	var approach := [
		["walk",1470],["jump",1,20],["land",1],["walk",1775],["walk",1750],["land",0],["wait",150]
	]
	if not verify(await play(approach) and beetle.attack_behavior.state == &"rest"
			and beetle.motor.position == Vector2(1818,1680) and beetle.health.current == 9
			and hp() == 5, "reach pit before any damage"):
		return false
	events.clear()
	cues.clear()
	origin_tick = Engine.get_physics_frames()
	return true

func hp() -> float:
	return host.active.controller.actor_resources.health.current

func aim(kind: String, delay: int) -> void:
	if kind != "none":
		touch.fire(Vector2(1,-0.31))
	await ticks(24)
	if kind == "weak":
		touch.fire(Vector2.RIGHT)
	await ticks(delay)

func compare(kind: String, delay: int, action: String = "cross") -> void:
	if not await prepare():
		return
	await aim(kind, delay)
	var start := player.position
	var tuck: float = beetle.attack_behavior.tucked_left
	var stop: Vector2
	var should_hurt := action == "cross" and (kind != "weak" or delay >= 70)
	match action:
		"cross":
			await play([["right",47]])
			stop = player.position
			await ticks(44)
			verify(player.position.x > 1840 and await stand(1662), "walk past the beetle")
		"back":
			await play([["jump",1,15],["land",0]])
			stop = player.position
			verify(absf(stop.y - 1620) < 2, "land on the living back")
			await play([["jump",1,28],["land",1]])
			verify(await stand(1482), "reach east step from back")
		"direct":
			await play([["jump",1,28],["land",1]])
			stop = player.position
			verify(stop.x > 1880 and await stand(1662), "long jump still ends in the pit")
	print(action, " ", kind, " delay=", delay, " from=", start, " tuck=", tuck,
		" stop=", stop, " end=", player.position, " hp=", hp(), " beetle_hp=", beetle.health.current,
		" cues=", events)
	verify(kind == "none" or start.distance_to(Vector2(1740,1662)) < 1, "same start after recoil")
	verify(cues.has(&"block") == (kind != "none") and cues.has(&"tuck") == (kind == "weak")
			and beetle.health.current == (4 if kind == "weak" else 9), "aim and response")
	verify(hp() == (4 if should_hurt else 5) and cues.has(&"contact") == should_hurt, "contact outcome")

func recover(mode: String) -> void:
	if not await prepare():
		return
	await aim("weak", 70 if mode == "late" else 20)
	if mode == "hold":
		await play([["right",18]])
		await ticks(130)
		print("hold ", player.position, " hp=", hp(), " cues=", events)
		verify(absf(player.position.x - 1818) < 2 and hp() == 5 and cues.has(&"peek")
				and not cues.has(&"emerge"), "stay overlapped through peek")
		await play([["right",28]])
	else:
		await play([["right",56]])
	await ticks(60)
	var from_here := player.position
	var then_hp := hp()
	verify(cues.has(&"emerge") and from_here.x > 1880 and then_hp == (4 if mode == "late" else 5),
			"clear to the far wall and let the beetle emerge")
	await play([["jump",-1,15],["land",0]])
	var on_top := player.position
	await play([["jump",1,28],["land",1]])
	print(mode, " after cross=", from_here, " hp=", then_hp, " to back=", on_top,
		" bank=", player.position, " hp=", hp(), " cues=", events)
	verify(absf(on_top.y - 1620) < 2 and await stand(1482) and hp() == then_hp
			and beetle.health.current == 4, "return via living back without further damage")

func route() -> void:
	if not verify(await preload("res://tests/plains_start_input.gd").take_ground_gun(host),"P01 gun"):
		return
	if not await enter_from_south():
		return
	landing = player.position
	beetle = host.active.room.creatures.beetle
	beetle.attack_behavior.cue.connect(cue)
	for kind in ["none","armor","weak"]:
		await compare(kind,20)
	for delay in [5,30,40,50,60,70,80,95]:
		await compare("weak",delay)
	for action in ["back","direct"]:
		for kind in ["none","weak"]:
			await compare(kind,20,action)
	for mode in ["early","late","hold"]:
		await recover(mode)

func test_label() -> String:
	return "P06 PIT COMPARISON"
