extends "res://game/room_play/run.gd"
## A process-local probe, never included in the production art registry.
const Camera = preload("res://game/room_play/views/camera.gd")
const Details = preload("res://game/room_play/views/waterside.gd")
var failures := 0
var checks := 0

class Probe extends Node2D:
	var calls := 0
	var jumps := 0
	var actor: PlayerMotor
	var early := false
	var late := false

	func setup(data: Dictionary, flags: Dictionary) -> void:
		early = data.id == "P02" and flags.visible
		# Editing scratch inputs must never change live data or launch options.
		data.entrance.left[0] = -900
		flags.visible = false

	func observe(room: FixedWorldRoom, player: PlayerMotor, controller: PlayerController, data: Dictionary) -> void:
		calls += 1
		actor = player
		late = room == get_parent() and not room.enemies.is_empty() and data.entrance.left[0] > 0
		controller.jump_ability.jumped.connect(func(): jumps += 1)

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	for i in 3: await process_frame

func canal() -> Details:
	for node in visit.room.get_children():
		if node is Details: return node
	check(false, "missing canal layer")
	return null

func check_canal() -> void:
	var guide := canal()
	if not guide: return
	var sentries := guide.get_children().filter(func(c): return c is Details.Bell)
	check(sentries.size() == 1, "missing or duplicate sentry after retry")
	if sentries.size() != 1: return
	var bird: Details.Bell = sentries.front()
	check(guide.dawn and bird.dawn, "retry did not restore the finished canal")
	# A toggle must take effect immediately, even between physics updates.
	var original := guide.get_children()
	var tick := visit.tick
	var age := guide.age
	var phase := bird.attack.state_time
	_toggle()
	check(not guide.dawn and not bird.dawn and guide.visible and bird.visible, "F6 left a finished skin on the study")
	_toggle()
	check(guide.dawn and bird.dawn and original == guide.get_children(), "F6 replaced a canal observer")
	check(visit.tick == tick and guide.age == age and bird.attack.state_time == phase and bird.adult == visit.room.enemies.bell,
		"switching brushes moved a clock or replaced the sentry")
	# Suppress only the observers' periodic redraws so they cannot mask a
	# missing F6 refresh. The room, sentry and controller continue running.
	guide.set_physics_process(false)
	bird.set_physics_process(false)
	await process_frame
	var painted := {}
	guide.draw.connect(func(): painted.guide = guide.dawn, CONNECT_ONE_SHOT)
	guide.art.draw.connect(func(): painted.cover = guide.dawn, CONNECT_ONE_SHOT)
	bird.draw.connect(func(): painted.bird = bird.dawn, CONNECT_ONE_SHOT)
	_toggle()
	await process_frame
	await process_frame
	check(painted == {"guide":false,"cover":false,"bird":false}, "study switch waited for a physics redraw")
	if not _arrive("P02","p16"): return
	guide = canal()
	if not guide: return
	check(not guide.dawn and guide.open == 1, "entry from P16 lost the study or closed the shaft")
	for child in guide.get_children():
		if child is Details.Bell:
			check(not child.dawn and child.adult == visit.room.enemies.bell, "study entry reused the retired skin")
			_toggle()
			check(guide.dawn and child.dawn and guide.open == 1, "first draw after re-entry lost the selected brush")
			return
	check(false, "missing sentry on study entry")

func _start() -> void:
	var original: Dictionary = Visit.Views.ART
	Visit.Views.ART = original.duplicate()
	Visit.Views.ART["P02"] = Probe
	_prepare(["P02","left","legacy"])
	Visit.Views.ART = original
	for i in 6: await process_frame
	var room := visit.room
	var art := room.get_node("PlayScenery") as Probe
	var geometry := room.get_node("PlayGeometry") as Node2D
	check(art != null and art.visible and not geometry.visible,"registered scenery did not replace the base")
	if not art: return quit(1)
	check(art.early and art.late and art.actor == visit.player and options.visible,"invalid setup or observer stage")
	var camera := room.get_children().filter(func(c): return c is Camera)
	var details := room.get_children().filter(func(c): return c is Details)
	check(details.size() == 1 and not details[0].dawn, "a replacement backdrop enabled the canal brush")
	var solids := room.get_children().filter(func(c): return c is StaticBody2D)
	check(camera.size() == 1 and details.size() == 1 and not solids.is_empty(),"missing original camera, details or solids")
	var body := visit.player
	var enemy: EnemyActor = room.enemies.values()[0]
	var first_tick := visit.tick
	await key(KEY_F6,true)
	await key(KEY_F6,false)
	check(geometry.visible and not art.visible and details[0].visible,"F6 hid a live observer")
	await key(KEY_SPACE,true)
	await key(KEY_SPACE,false)
	check(art.jumps == 1 and not body.is_on_floor(),"hidden art missed the real jump")
	await key(KEY_F6,true)
	await key(KEY_F6,false)
	check(art.visible and not geometry.visible and art.calls == 1 and art.jumps == 1,"restoring art restarted subscriptions")
	check(visit.room == room and visit.player == body and visit.tick > first_tick,"F6 rebuilt the visit")
	check(camera[0].get_parent() == room and room.enemies.values()[0] == enemy,"camera or actor changed")
	check(solids == room.get_children().filter(func(c): return c is StaticBody2D),"support bodies changed")
	await key(KEY_F5,true)
	await key(KEY_F5,false)
	check(not is_instance_valid(art) and not visit.room.get_node("PlayScenery") is Probe,"probe escaped its visit")
	await check_canal()
	print("room_play_art: %d checks, %d failures" % [checks,failures])
	quit(int(failures > 0))
