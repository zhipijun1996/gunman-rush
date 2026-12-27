extends "carriage.gd"
## P21 only. Neither the animation nor its effects advance an encounter clock.
const TUNING := preload("res://resources/bosses/bellstrider.tres")
const Signals = preload("flights.gd")
var yard: WorldRoomEncounter
var boss: BellstriderEncounter
var cues := Signals.new()
var state: Dictionary
var shots: Array[BossProjectile] = []
var bursts: Array[Dictionary] = []
var _finished := false

func bind_yard(session: OrdinaryRoomSession, fight: WorldRoomEncounter, actor: BellstriderEncounter) -> void:
	yard = fight
	boss = actor
	# A committed hit updates BellCore and may start the death pose this tick.
	process_physics_priority = session.policy.process_physics_priority + 1
	z_as_relative = false
	z_index = -7
	cues.z_as_relative = false
	cues.z_index = 14
	add_child(cues)
	if boss:
		boss.presentation_event.connect(_watch)
		boss.projectile_created.connect(_projectile)
		_sample()
	elif yard.arena.cleared:
		# Re-entering a cleared room has no live motor or saved death x.
		# Use the installed berth and the rig's final jammed pose.
		position = FixedWorldProvider.point(yard.boss_spec.at)
		pose = BellstriderRigPose.sample({
			"mode":&"dead","phase":2,"direction":-1,
			"death_age":TUNING.death_seconds,"death_duration":TUNING.death_seconds,
			"transition_from":BellstriderRigPose.sample({"direction":-1})
		})
		_finish()
	visibility_changed.connect(_refresh)

func _refresh() -> void:
	if not is_inside_tree() or not is_visible_in_tree(): return
	if not _finished and is_instance_valid(boss): _sample()
	queue_redraw()
	cues.queue_redraw()

func _projectile(shot: BossProjectile) -> void:
	if shot is BellstriderRingProjectile or shot is BellstriderBellProjectile:
		shots.append(shot)

func _watch(event: Dictionary) -> void:
	if event.event == &"bellstrider_audio_cancel":
		shots.clear()
		bursts.clear()
		return
	if event.event in [&"bellstrider_bell_hit", &"bellstrider_armour_hit", &"bellstrider_lob_impact",
		&"bellstrider_lob_release", &"bellstrider_ring_strike", &"bellstrider_brake",
		&"bellstrider_roll_start", &"bellstrider_death_jam", &"bellstrider_death_impact"]:
		bursts.append(event)

func _physics_process(_delta: float) -> void:
	if _finished or not is_instance_valid(boss): return
	for i in range(shots.size()-1,-1,-1):
		if not is_instance_valid(shots[i]) or shots[i].spent:
			shots.remove_at(i)
	if not is_visible_in_tree(): return
	if not boss.active and not boss.health.terminal and not state.get("active",false): return
	_sample()

func _sample() -> void:
	state = boss.presentation_state().as_dictionary()
	pose = state.rig
	position = boss.motor.position
	var age := float(pose.fight_age)
	while bursts and age-float(bursts[0].age)>.72:
		bursts.pop_front()
	var intro := boss.presentation_intro()
	vulnerable = boss.accepts_combat_damage()
	power = 1.0 if vulnerable else 0.0
	if intro.active:
		position += BossArrivalPresentation.pose_offset(intro.progress,true,boss.direction)
		power = smoothstep(.20,.80,intro.progress)
	elif state.terminal:
		power = 1-smoothstep(.0,.5,pose.death_progress)
	loading = 0.0
	thrust = 0.0
	open = 0.0
	if pose.phase >= 2:
		open = smoothstep(.0,.72,state.warning_progress) if boss.mode==&"phase_transition" else 1.0
	match boss.mode:
		&"lob_aim": loading = state.warning_progress*.69
		&"lob_lock": loading = .69+.31*state.warning_progress
		&"roll_warning", &"combo_warning": thrust = state.warning_progress
		&"roll": thrust = 1
	if not vulnerable:
		loading = 0.0
		thrust = 0.0
	# Recess into blue iron as the lamps go out; leave the wreck in the room.
	self_modulate = Color.WHITE.lerp(Color("8296aa"),smoothstep(.19,.93,pose.death_progress))
	cues.position = -position
	cues.observe(boss,state,shots,bursts,position)
	if float(pose.death_progress)>=1.0:
		_finish()
	else:
		queue_redraw()

func _finish() -> void:
	_finished = true
	vulnerable = false
	loading = 0
	thrust = 0
	power = 0
	cues.hide()
	self_modulate = Color("8296aa")
	queue_redraw()
	set_physics_process(false)

func _draw() -> void:
	if not pose.is_empty():
		_carriage()
