extends Node2D
## Optional skin. Read the same target and warning time as the live attack.
const Dive = preload("fixed_dive.gd")
const Plumage = preload("finch_dawn.gd")
const Cel = preload("avian_cel.gd")
var cel := Cel.new()
var plume := Plumage.new()
var attack: Dive
var dawn := false
var defeat_at := -1
const BELL = preload("res://assets/audio/ambience_v1/plains_chime_a.wav")

func setup(behavior: Dive) -> void:
	attack = behavior
	cel.bind(self, attack.actor, &"diver")
	cel.add_child(plume)
	z_index = -2
	attack.chime.connect(ring)
	attack.actor.defeated.connect(func(_actor): defeat_at = get_parent().get_meta("tick"))

func paint_tick() -> int:
	# The room runs during arrivals while the diver waits. Keep the original
	# study clock, but read the live flight for the finished warning and wings.
	if not dawn: return get_parent().get_meta("tick")
	if defeat_at < 0: return attack.tick
	# A defeated actor stops ticking. Let only its last hit rays finish.
	return attack.tick + int(get_parent().get_meta("tick")) - defeat_at

func _physics_process(_delta: float) -> void:
	queue_redraw()

func ring(pitch):
	var a:=AudioStreamPlayer.new()
	a.stream=BELL
	a.pitch_scale=pitch
	a.volume_db=-7
	add_child(a)
	a.finished.connect(a.queue_free)
	a.play()

func patch(a,c):
	draw_colored_polygon(PackedVector2Array(a),Color(c))

func _draw():
	var tick := paint_tick()
	var b := attack
	var p:Vector2=b.actor.motor.position
	var age:int=tick-b.since
	var face:float=b.face
	var alert:bool=b.state=="ready"
	var swift:bool=b.state=="strike"
	var rest:bool=b.state=="rest"
	if dawn and tick > 0:
		var view := (get_canvas_transform().affine_inverse() * get_viewport_rect()).grow(72.)
		if not view.has_point(p) and not view.has_point(b.attack_goal):
			cel.hide()
			return
	if not dawn or b.state == &"down": cel.hide()
	if dawn:
		Plumage.flower(self, b.attack_goal, tick)
	else:
		draw_set_transform(b.attack_goal)
		draw_line(Vector2(0,24),Vector2(0,5),Color("3f6053"),3)
		for i in 6:
			var d=Vector2.from_angle(i*TAU/6)
			draw_circle(d*6,5,Color("a03540"))
			draw_circle(d*5,4,Color("f45137"))
		draw_circle(Vector2.ZERO,4,Color("ffef87"))
		draw_set_transform(Vector2.ZERO)
	if alert or swift:
		draw_line(b.attack_goal,p,Color("a6003099"),3,true)
		for i in 14:
			var q=p.lerp(b.attack_goal,fmod((i+tick*.038)/14.0,1))
			draw_line(q,q+Vector2(-6*face,0),Color("fff0a1"),2,true)
		draw_arc(b.attack_goal,15,0,TAU,28,Color("d42b27"),2,true)
	if tick-b.hit<21:
		var u=(tick-b.hit)/21.0
		for i in 11:
			var v=Vector2.from_angle(i*TAU/11)*u*(32+i%3*7)
			draw_line(p+v,p+v*1.32,Color(1,.95,.72,1-u),4,true)
	if b.state=="down":return
	if b.state=="return":face=-face
	draw_set_transform(p,0,Vector2(face,1))
	var ink="46243e"
	var coat="c53835" if swift or alert else ("72587c" if rest else "963455")
	if alert:
		draw_arc(Vector2.ZERO,25,0,TAU*age/b.tuning.warning_frames,40,Color("fff9c1"),3,true)
		for i in 2:
			var r=(age+16*i)%32
			draw_arc(Vector2.ZERO,26+r,0,TAU,40,Color(1,.29,.18,1-r/32.),2,true)
	if swift:
		for i in 4:
			draw_line(Vector2(-16,6*i-10),Vector2(-44-8*(i%2),6*i-10),Color("fffbccbf"),2)
	if dawn:
		plume.paint_dive(self,cel,tick,b,face)
		draw_set_transform(Vector2.ZERO)
		return
	patch([Vector2(-8,-2),Vector2(-35,-7),Vector2(-28,0),Vector2(-36,6),Vector2(-8,9)],ink)
	draw_circle(Vector2.ZERO,18,Color(ink))
	draw_circle(Vector2.ZERO,16,Color(coat))
	draw_circle(Vector2(3,5),10,Color("ffc967"))
	draw_circle(Vector2(4,5),8,Color("fff5c1"))
	draw_circle(Vector2(6,-5),8,Color(ink))
	if rest:
		draw_line(Vector2(2,-4),Vector2(11,-5),Color.WHITE,2)
	else:
		draw_circle(Vector2(8,-5),3,Color.WHITE)
	var h=(4 if rest else (-6 if swift else -14+sin(tick*.41)*13))
	patch([Vector2(-4,-3),Vector2(-29,h-8),Vector2(-24,h+4),Vector2(-12,11),Vector2(-4,7)],ink)
	patch([Vector2(-6,-1),Vector2(-25,h-4),Vector2(-6,7)],coat)
	draw_line(Vector2(-9,3),Vector2(-22,h+1),Color("ffad58"),2)
	var w=33 if swift else (21 if rest else 27)
	patch([Vector2(12,-7),Vector2(w,0),Vector2(12,7)],ink)
	patch([Vector2(14,-4),Vector2(w-3,0),Vector2(14,4)],"fff889" if not swift else "ff4a19")
	if swift:draw_circle(Vector2(29,0),3,Color("ffffdd"))
	draw_set_transform(Vector2.ZERO)
