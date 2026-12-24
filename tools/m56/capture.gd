extends "res://tests/m5/take.gd"
## No camera, game state or actor overrides. The probe uses the same input schedule.
var begin := int(OS.get_environment("DRAW_TICK"))
var actor: EnemyActor
var previous := ""

func _initialize() -> void:
	RenderingServer.render_loop_enabled = false
	RenderingServer.frame_post_draw.connect(_draw_tick)
	super._initialize()

func _draw_tick() -> void:
	print("DRAW ",Engine.get_process_frames())

func _cue(event: StringName) -> void:
	print("CUE tick=",index," frame=",Engine.get_process_frames()," ",event)

func _shot(direction: Vector2, shot_id: int) -> void:
	print("SHOT tick=",index," frame=",Engine.get_process_frames()," id=",shot_id," aim=",direction)

func record() -> void:
	super.record()
	RenderingServer.render_loop_enabled = index >= begin
	if host.active.room.room_id != "P06": return
	if not actor:
		actor = host.active.room.creatures.beetle
		actor.attack_behavior.cue.connect(_cue)
		host.active.controller.shoot_ability.shot_fired.connect(_shot)
	var p := host.active.player
	var on_shell := false
	for i in p.get_slide_collision_count():
		var h := p.get_slide_collision(i)
		if h.get_collider() == actor.motor.get_node("Shell") and h.get_normal().y < -0.9: on_shell = true
	var status := str(actor.attack_behavior.state," shell_hp=",actor.health.current,
		" support=",on_shell," hp=",host.active.controller.actor_resources.health.current," floor=",p.grounded_contact())
	if previous != status or index % 10 == 0:
		print("EVENT tick=",index," frame=",Engine.get_process_frames()," ",status,
			" p=",p.position," b=",actor.motor.position)
		previous = status
