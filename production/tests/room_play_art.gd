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
	print("room_play_art: %d checks, %d failures" % [checks,failures])
	quit(int(failures > 0))
