extends "res://tests/plains_p06.gd"
## bash tools/godot.sh --headless --path production --fixed-fps 60 --script "$PWD/tools/m56/route_timing.gd"
## Timing probe only. Between runs reset the same actors at the south landing.
## The full save and travel regressions live in shell_beetle_room and plains_p06.

var landing: Vector2
var beetle: EnemyActor

func sample(path: String, delay: int) -> void:
	var c := host.active.controller
	c.reset_at(landing)
	beetle.reset()
	beetle.attack_behavior.reset()
	await ticks(3)
	var hp := c.actor_resources.health.current
	var steps := ROAD.slice(0,11)
	match path:
		"high":
			steps = [["walk",1470],["jump",1,20],["land",1],["walk",1660],["jump",1,20],["land",1],
				["jump",1,20],["land",1],["walk",1920],["jump",1,20],["walk",2120],["land",0]]
		"short":
			# A plain jump stops at x2007, eight frames after releasing right.
			steps += [["jump",1,23],["wait",8+mini(delay,0)]]
	if not await play(steps): return
	var at := player.position
	await ticks(maxi(0,delay))
	var phase := beetle.attack_behavior.state
	match path:
		"high": await play([["jump",1,20],["land",1]])
		"short": await play([["jump",1,11],["boost",1,-0.46,1,20],["land",1]])
		"low": await play([["jump",1,12],["boost",0,-1,1,12],["land",1]])
	await ticks(8)
	print(path," wait=",delay," at=",at," phase=",phase," stop=",player.position,
		" lost=",hp-c.actor_resources.health.current," beetle_hp=",beetle.health.current)

func route() -> void:
	if not verify(await preload("res://tests/plains_start_input.gd").take_ground_gun(host),"take the P01 weapon"): return
	if not await enter_from_south(): return
	landing = player.position
	beetle = host.active.room.creatures.beetle
	for delay in range(0,61,5): await sample("low",delay)
	for delay in range(-6,7): await sample("short",delay)
	for delay in [0,5,25,60,180]: await sample("high",delay)
