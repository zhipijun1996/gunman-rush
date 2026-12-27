extends "res://game/room_play/run.gd"
## Real input adapters at --fixed-fps 60. No scripted motor control or teleport.
var checks := 0
var failures := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if ok: return
	failures += 1
	push_error("%s at %s t%d %s" % [label,visit.data.id,visit.tick,visit.player.position])

func press(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func frames(count: int) -> void:
	for i in count: await process_frame

func hold(code: Key, duration: int) -> void:
	press(code,true)
	await frames(duration)
	press(code,false)

func check_frozen() -> void:
	for actor: EnemyActor in visit.room.enemies.values():
		check(not actor.can_process(),"enemy still running after stop")

func restart() -> void:
	var old := visit.lifetime
	await hold(KEY_F5,2)
	await frames(1)
	check(not old.active and visit.tick < 4 and not stopped,"retry lifetime")

func start_at(id: String, entry: String) -> void:
	carry = {}
	next_room = [id,entry]
	await frames(1)
	check(visit.data.id == id and visit.entry == entry,"wrong entrance")

func test_seam() -> void:
	await frames(10)
	check(visit.player.is_on_floor(),"P02 landing")
	await hold(KEY_A,15)
	await frames(29)
	check(visit.data.id == "P19" and visit.entry == "top" and visit.player.is_on_floor(),"descend d330")
	check(visit.coins == 0 and visit.resources_at_exit().hp == 3 and visit.resources_at_exit().W,"carry into P19")
	await hold(KEY_SPACE,10)
	await frames(12)
	check(visit.data.id == "P02" and visit.entry == "p19","ascend d330")
	check(visit.coins == 5 and visit.resources_at_exit().hp == 3 and visit.resources_at_exit().W,"P02 local state")

func test_wind() -> void:
	for entry in ["right","left","top"]:
		await start_at("P05",entry)
		await frames(20)
		check(visit.player.is_on_floor(),"door support")
		var target: String = {"left":"d222","right":"d004","top":"d005"}[entry]
		await hold({"left":KEY_A,"right":KEY_D,"top":KEY_SPACE}[entry],26)
		check(visit.passage == target,"P05 crossing " + target)
		check_frozen()
		if entry == "top": return
		await restart()
		check(visit.entry == entry and visit.room.enemies.size() == 6,"retry with flock")

func test_hurt() -> void:
	await start_at("P19","top")
	await frames(17)
	await hold(KEY_A,28)
	await frames(22)
	await hold(KEY_D,23)
	await frames(24)
	check(visit.room.enemies.loft.attack_behavior.state == &"telegraph","upper warning")
	await frames(57)
	check(visit.resources_at_exit().hp == 4,"missed jump should cost one heart")
	await restart()
	check(visit.resources_at_exit().hp == 5 and not visit.parts.latch.lid.active,"hurt retry")

func check_latch_view(art: Node2D, geometry: bool) -> void:
	var latch := visit.parts.latch
	check(art.is_visible_in_tree() != geometry and art.latch == latch,"cistern observer")
	check(latch.is_visible_in_tree() == geometry and latch.plate.is_visible_in_tree() == geometry
		and latch.lid.hardware.is_visible_in_tree() == geometry,"native linkage visibility")
	check(latch.lid.visual.is_visible_in_tree() == (geometry and not latch.lid.active),"native lid visibility")

func test_latch() -> void:
	await start_at("P19","bottom")
	var latch := visit.parts.latch
	var art := visit.room.get_node("PlayScenery/CisternLatch") as Node2D
	check_latch_view(art,false)
	await frames(21)
	await hold(KEY_SPACE,34)
	press(KEY_D,true)
	await frames(12)
	await hold(KEY_SPACE,22)
	press(KEY_D,false)
	await frames(13)
	press(KEY_A,true)
	await frames(5)
	await hold(KEY_SPACE,20)
	for down in [true,false]:
		var shot := InputEventMouseButton.new()
		shot.position = visit.player.get_global_transform_with_canvas().origin + Vector2(500,0)
		shot.button_index = MOUSE_BUTTON_LEFT
		shot.pressed = down
		Input.parse_input_event(shot)
		Input.flush_buffered_events()
	await frames(13)
	press(KEY_A,false)
	await frames(7)
	check(latch.plate.sent_occupied and latch.lid.active and latch.lid.body.collision_layer == 0,"loaded plate opens lid")
	check(latch.travel > 0 and latch.travel < 1 and latch.step.collision_layer == 0,"no support while deploying")
	var travel := latch.travel
	var step := latch.step
	await hold(KEY_F6,2)
	check_latch_view(art,true)
	check(latch.travel > travel and latch.step.collision_layer == 0,"deployment continues in geometry")
	await frames(5)
	await hold(KEY_F6,1)
	check_latch_view(art,false)
	check(latch.travel < 1 and latch.step.collision_layer == 0,"F6 does not finish deployment")
	await frames(45)
	check(latch.step == step and step.collision_layer == 1,"extended original step")
	press(KEY_D,true)
	await hold(KEY_SPACE,36)
	press(KEY_D,false)
	await frames(40)
	check(not latch.plate.sent_active and latch.lid.active,"lid stays open")
	check(visit.player.is_on_floor() and absf(visit.player.position.y-582) < 1,"land on step")
	press(KEY_S,true)
	await hold(KEY_SPACE,12)
	press(KEY_S,false)
	check(visit.player.position.y > 620,"drop through deployed step")
	await hold(KEY_F6,1)
	await restart()
	check(not is_instance_valid(art),"old latch view survived retry")
	art = visit.room.get_node("PlayScenery/CisternLatch")
	check_latch_view(art,true)
	await hold(KEY_F6,1)
	check_latch_view(art,false)
	check(not visit.parts.latch.lid.active and not visit.parts.latch.step.collision_layer,"retry resets lid and step")
	press(KEY_S,true)
	await hold(KEY_SPACE,18)
	press(KEY_S,false)
	check(stopped and visit.passage == "d331","bottom center drop stops at boundary")
	check_frozen()

func _start() -> void:
	_prepare(["P02","p19","legacy","hp=3","W","coins=5"])
	await test_seam()
	await test_hurt()
	await test_latch()
	await test_wind()
	print("room_play_branches: %d checks, %d failures" % [checks,failures])
	quit(int(failures > 0))
