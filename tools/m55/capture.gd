extends "res://tests/m5/take.gd"
## Record default shell, camera and HUD. Skip GPU work in the preroll only.
var begin := int(OS.get_environment("DRAW_TICK"))
var previous_phase := ""
var previous_state := ""
var previous_loose := -1

func _initialize() -> void:
	RenderingServer.render_loop_enabled = false
	RenderingServer.frame_post_draw.connect(_track_frame)
	super._initialize()

func _track_frame() -> void:
	print("DRAW ",Engine.get_process_frames())

func record() -> void:
	super.record()
	RenderingServer.render_loop_enabled = index >= begin
	if host.active.room.room_id != "P06": return
	var phase: String = host.active.get_node("Plains06").ferry.phase
	var state: String = host.active.room.creatures.beetle.attack_behavior.state
	var loose := 0
	for unit: Dictionary in host.active.room.loot.pickups:
		if unit.source != "P06/reunion" or unit.claimed: continue
		assert(unit.amount == 1 and unit.kind == "coin")
		loose += 1
	if phase != previous_phase or state != previous_state or loose != previous_loose:
		print("EVENT tick=",index," frame=",Engine.get_process_frames()," nest=",phase,
			" beetle=",state," loose=",loose)
		previous_phase = phase
		previous_state = state
		previous_loose = loose
