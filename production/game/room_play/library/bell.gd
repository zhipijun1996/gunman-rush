extends "bell_art.gd"
## A live skin for one sentry. It follows its own attack even when several
## sentries share a room, independently of the room's scenery or camera.
const Sentry = preload("interruptible_sentry.gd")
var adult: EnemyActor
var attack: Sentry
var room: FixedWorldRoom
var hurt_at := -100
var defeat_at := -100
var last_phase := &"idle"
var last_time := 0.0

func setup(behavior: Sentry, owner_room: FixedWorldRoom) -> void:
	attack = behavior
	adult = attack.actor
	room = owner_room
	z_index = -3
	install_chime()
	adult.damageable.damaged.connect(func(_hit): hurt_at = t)
	adult.defeated.connect(func(_actor): defeat_at = room.get_meta("tick"))

func _physics_process(_delta: float) -> void:
	t = room.get_meta("tick")
	if attack.state == &"telegraph":
		var echo := adult.definition.telegraph_duration * 5.0 / 22.0
		if last_phase != attack.state:
			ring(.72)
		elif last_time < echo - 1e-8 and attack.state_time >= echo - 1e-8:
			ring(.85)
	last_phase = attack.state
	last_time = attack.state_time
	queue_redraw()

func charge_progress() -> float:
	if attack.state != &"telegraph": return 0.0
	return clampf(attack.state_time / adult.definition.telegraph_duration, 0.0, 1.0)

func lock_progress() -> float:
	var track: float = attack.tuning.track
	if attack.state != &"telegraph" or attack.state_time < track: return -1.0
	var duration := adult.definition.telegraph_duration - track
	return clampf((attack.state_time - track) / duration, 0.0, 1.0) if duration > 0 else 1.0

func _draw() -> void:
	if not is_instance_valid(adult): return
	if not adult.health.terminal:
		var a := attack
		var state:=a.state
		bird(adult.motor.position+Vector2(0,16),adult.brain.direction,false,state==&"attack",charge_progress(),state==&"ruffled",state==&"recovery")
		if lock_progress() >= 0:
			var u := lock_progress()
			var tip:=adult.motor.position+a.locked_direction*23+Vector2(0,-4)
			draw_set_transform(tip,a.locked_direction.angle())
			var h:=6.-u*4.
			polygon([Vector2(0,-h),Vector2(45+26*u,0),Vector2(0,h)],"c24324")
			draw_line(Vector2.ZERO,Vector2(38+22*u,0),Color("fffe9f"),2.8,true)
			draw_set_transform(Vector2.ZERO)
		if state==&"ruffled":
			for i in 3:
				var u:=fposmod(a.state_time/a.tuning.interruption+i*.3,1.)
				feather(adult.motor.position+Vector2((i-1)*u*37,-12-35*sin(u*PI)),u*6+i)
	if adult.health.terminal and t-defeat_at>=0 and t-defeat_at<23:
		bird(adult.motor.position+Vector2(0,16),adult.brain.direction,false,false,0.,true,false,(t-defeat_at)/23.)
	if t-hurt_at<28:
		for i in 12:
			var d:=Vector2.from_angle(i*TAU/12.)
			var q:=adult.motor.position+d*(t-hurt_at)*2
			draw_line(q,q+Vector2(6,-4),Color(1,.96,.7,1.-(t-hurt_at)/28.),3,true)
