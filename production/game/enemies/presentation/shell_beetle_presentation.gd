extends Node2D
## Keep the gold lip at y=-42, even as the shutters close over the belly.
## A world-space spark and a separate metallic voice survive the next footstep.
@export var actor: EnemyActor

const INK := Color("18152e")
const INDIGO := Color("333154")
const BRONZE := Color("a55739")
const HONEY := Color("ffb646")
const MILK := Color("fff6cd")
const MINT := Color("a9efd2")
const SCUTTLE := preload("res://rooms/plains/audio/scuttle.wav")
const PLANK := preload("res://rooms/plains/audio/plank.wav")
const TICK := preload("res://rooms/plains/audio/tooth.wav")

const RING := preload("res://resources/enemies/shell_beetle_ring.tres")
const CORAL := Color("fa5341")
@onready var _ring := AudioStreamPlayer2D.new()
var _sparks: Array[Vector3] = []
var _hit := 0.0
@onready var _voice := AudioStreamPlayer2D.new()
var _mix: GameAudio
var _gain: float
var _steps: Array[Vector4] = [] # world x/y, elapsed, impact
var _shadow := Vector2(0,21) # center and radius of the grounded span
var _last_x := 0.0
var _last_clock := -1.0
var _stride := 0.0
var _fold := 0.0
var _running := 0.0
var _pin_time := 0.0

func _ready() -> void:
	EnemyPresentationBinding.bind_existing(actor, self, &"scene")
	for player in [_voice, _ring]:
		player.bus = &"SFX"
		player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		player.max_distance = 1200.0
		player.panning_strength = .83
		player.top_level = true
		add_child(player)
	_last_x = global_position.x
	process_physics_priority = 201
	_listen.call_deferred()

func _listen() -> void:
	if is_inside_tree() and actor.attack_behavior and not actor.attack_behavior.cue.is_connected(_cue):
		actor.attack_behavior.cue.connect(_cue)
		_fold = float(actor.attack_behavior.tucked_left > 0)
		_last_x = global_position.x

func _play(clip: AudioStream, gain: float, pitch: float) -> void:
	_mix = GameAudio.for_origin(self) as GameAudio
	if not _mix or _mix.volume <= 0 or not can_process(): return
	_voice.global_position = global_position
	_voice.stream = clip
	_gain = gain
	_voice.volume_db = gain + linear_to_db(_mix.volume)
	_voice.pitch_scale = pitch
	_voice.play()

func _cue(event: StringName) -> void:
	match event:
		&"reset":
			_voice.stop()
			_ring.stop()
			_sparks.clear()
			_hit = 0.0
			_steps.clear()
			_fold = float(actor.attack_behavior.tucked_left > 0)
			_running = 0
			_stride = 0
			_last_clock = -1
			_pin_time = 0
			_last_x = global_position.x
		&"block":
			var point: Vector2 = actor.attack_behavior.block_point
			if _sparks.size() >= 4: _sparks.pop_front()
			_sparks.append(Vector3(point.x,point.y,0))
			_mix = GameAudio.for_origin(self) as GameAudio
			if _mix and _mix.volume > 0 and can_process():
				_ring.global_position = point
				_ring.stream = RING
				_ring.volume_db = -3 + linear_to_db(_mix.volume)
				_ring.pitch_scale = 1.0 + .04*(_sparks.size()-1)
				_ring.play()
		&"tuck", &"empty":
			_hit = .23
			_play(PLANK, -4, 1.43 if event == &"tuck" else .52)
		&"peek": _play(TICK, -8, 1.42)
		&"emerge": _play(SCUTTLE, -8, 1.24)
		&"contact":
			_pin_time = .21
			_play(TICK, -7, .68)
		&"rear": _play(SCUTTLE, -9, .77)
		&"run": _play(SCUTTLE, -9, 1.02)
		&"pin":
			_pin_time = .21
			_play(TICK, -13, .86)
		&"land", &"rest":
			_play(PLANK, -8, .92 if event == &"land" else .68)
		&"step":
			# Leave the lower landing resonance intact through the short dash.
			if actor.attack_behavior.state == &"run": _play(SCUTTLE, -10, 1.12)
	if event in [&"step", &"land", &"rest", &"run"]:
		_steps.append(Vector4(global_position.x, global_position.y, 0, float(event in [&"land", &"rest"])))
	queue_redraw()

func _ground_span() -> Vector2:
	# Mask the contact shadow where the feet overhang the last piece of turf.
	var space := get_world_2d().direct_space_state
	var left := 22.0
	var right := -22.0
	for x in range(-18, 19, 6):
		var at := global_position + Vector2(x,0)
		var probe := PhysicsRayQueryParameters2D.create(at + Vector2.UP * 2, at + Vector2.DOWN * 2, 1)
		if space.intersect_ray(probe).is_empty(): continue
		left = minf(left, x-3)
		right = maxf(right, x+3)
	return Vector2((right+left)*.5, (right-left)*.5)

func _physics_process(delta: float) -> void:
	var b = actor.attack_behavior
	if not b: return
	if not b.cue.is_connected(_cue): _listen()
	var empty: bool = b.state == &"empty"
	var active: bool = b._active() if not empty else b.lifetime.active and b.controller.active and not b.controller.actor_resources.health.terminal
	if _voice.playing or _ring.playing:
		if not is_instance_valid(_mix) or _mix.volume <= 0 or not active:
			_voice.stop()
			_ring.stop()
		else:
			_ring.volume_db = -3 + linear_to_db(_mix.volume)
			_voice.volume_db = _gain + linear_to_db(_mix.volume)
	# The living actor clock stops on death. Let the last burst decay
	# while the hollow shell coasts, then stop repainting the shell.
	if b.clock == _last_clock:
		if not empty or not active: return
		if b._rolling == &"rest" and _hit <= 0 and _steps.is_empty() and _sparks.is_empty(): return
	_last_clock = b.clock
	scale = Vector2(-b.facing,1)
	_pin_time = maxf(0, _pin_time - delta)
	var phase: StringName = b._rolling if empty else b.state
	var moving: bool = phase in [&"run", &"dash"] and not b.pinned and b.tucked_left <= 0
	if moving:
		_stride += absf(global_position.x - _last_x)
		_shadow = _ground_span()
	elif not b.pinned:
		_shadow = Vector2(0,21)
	_last_x = global_position.x
	_running = move_toward(_running, float(moving), delta * 17)
	_hit = maxf(0,_hit-delta)
	_fold = move_toward(_fold, float(b.tucked_left > 0), delta*16)
	for i in range(_sparks.size()-1,-1,-1):
		_sparks[i].z += delta
		if _sparks[i].z >= .21: _sparks.remove_at(i)
	# Dust stays behind when the body moves off the ledge.
	for i in range(_steps.size()-1, -1, -1):
		_steps[i].z += delta
		if _steps[i].z >= .32: _steps.remove_at(i)
	queue_redraw()

func _oval(at: Vector2, x: float, y: float, color: Color) -> void:
	draw_set_transform(at, 0, Vector2(1,y/x))
	draw_circle(Vector2.ZERO, x, color, true, -1, x > 3)
	draw_set_transform(Vector2.ZERO)

func _dust() -> void:
	for step in _steps:
		var heavy := step.w > 0
		var t := step.z/.32
		var root := to_local(Vector2(step.x,step.y))
		for i in (8 if heavy else 3):
			var d := -1 if heavy and i%2 else 1
			var pos := root + Vector2(d*(13+t*(12+i*4)), -1-4*t*(1-t)*(5+i%3*5))
			var size := 1.8*(1-t)
			draw_line(pos, pos+Vector2(d*size*2, (t-.5)*4), Color(HONEY if i%3 else MILK, 1-t), size)

func _draw() -> void:
	var b = actor.attack_behavior
	# Standalone species previews may be drawn before binding an encounter.
	_dust()
	var time: float = b.clock if b else 0
	var state: StringName = b.state if b else &"watch"
	var phase: StringName = b._rolling if state == &"empty" else state
	var air := phase in [&"hop",&"drop"]
	var progress := 0.0
	if air or state == &"rear":
		progress = clampf(b.state_time/maxf(.001,b.duration()),0,1)
	var lift := sin(PI*smoothstep(0,.85,progress)) if state == &"rear" else 0.0
	var brace := smoothstep(.45,.86,progress) if state == &"rear" else 0.0
	var fall := sin(PI*progress) if air else 0.0
	var dip := maxf(b.pulse if b else 0, sin(PI*_pin_time/.21))
	var bounce := sin(_stride*2*TAU/actor.definition.stride)*_running
	var bob := .58*sin(time*4.4) * (1-_fold) + .82*bounce
	var sink := minf(4.2, 2.6*_fold + 3.5*dip + 2*brace - 2*lift + bob - fall)
	if not air and _shadow.y > 0:
		var center := Vector2(_shadow.x * scale.x,0)
		_oval(center, _shadow.y, 2.4, Color(INK,.46))
		_oval(center + Vector2.UP, _shadow.y*.7, 1.8, Color(INK,.65))
	var empty := state == &"empty"
	var tucked: bool = b and b.tucked_left > 0
	if air and not empty and not tucked: _wings(fall, time)
	if empty:
		_hollow()
	elif tucked:
		_shutters(smoothstep(actor.definition.peek_seconds,0,b.tucked_left), time)
	else:
		_legs(true, sink, lift, fall)
		_belly(sink)
		_legs(false, sink, lift, fall)
		var head := Vector2(-13-1.5*lift, -14+.52*sink-1.3*lift+fall)
		_face(head, time, lift, dip)
	_carapace(empty, time)
	_flashes()

func _wings(spread: float, time: float) -> void:
	# The folded hindwings flutter out from under the back edge on descent.
	var hinge := Vector2(13,-24)
	for i in 2:
		var angle := -.32 - .55*i + .35*sin(time*53+i)
		var tip := hinge + Vector2.from_angle(angle)*(21-i*4)*spread
		var side := (tip-hinge).orthogonal()*.20
		var mid := hinge.lerp(tip,.64)
		var membrane := PackedVector2Array([hinge,mid-side,tip,mid+side,hinge])
		if spread <= .04: continue
		draw_colored_polygon(membrane,Color(MINT,.76))
		draw_polyline(membrane,INK,1.2,true)
		draw_line(hinge,tip,MILK,1,true)

func _legs(far: bool, sink: float, lift: float, fall: float) -> void:
	for i in 3:
		var root := Vector2(-11+12*i+(3 if far else 0), -11+sink)
		# Alternating tripods. During stance toe speed exactly cancels travel.
		var phase := fposmod(_stride/actor.definition.stride + .5*(i+int(far)), 1)
		var step := ((phase-.15) if phase < .30 else .15-.3*smoothstep(.30,1,phase)) * float(actor.definition.stride)
		var rise := maxf(0,sin(PI*(phase-.30)/.70))
		var toe := Vector2(root.x + (i-1)*(4+fall*4) + step*_running, -1.6 - 6*rise*_running - fall*3)
		if i==0: toe += Vector2(-4,-7)*lift
		var knee := root.lerp(toe,.46)+Vector2(i*3-3, -3-2*rise*_running)
		draw_polyline(PackedVector2Array([root,knee,toe]), INK, 4)
		if not far: draw_line(knee,toe, BRONZE, 1.7)
		_oval(toe,3.5,1.85,INK)
		if not far: _oval(toe-Vector2(.5,.3),2.35,.9,HONEY)

func _plate(points: PackedVector2Array, color: Color, width := 0.0) -> void:
	draw_colored_polygon(points,color)
	if width > 0:
		points.append(points[0])
		draw_polyline(points,INK,width,true)

func _belly(sink: float) -> void:
	var offset := sink*.7
	_oval(Vector2(2,-14+offset),20,11,INK)
	for i in 3:
		var p := Vector2(15-7*i,-15+offset)
		_oval(p,6,9,Color("952d3e"))
		_oval(p-Vector2(.6,1),4.7,7,CORAL)
		draw_line(p+Vector2(-2,0),p+Vector2(0,4),HONEY,2)
	draw_set_transform(Vector2(0,offset))
	_plate([Vector2(13,-13),Vector2(21,-21),Vector2(20,-12),Vector2(17,-8)],CORAL,1.6)
	draw_line(Vector2(20,-18),Vector2(17,-13),MILK,1.6)
	draw_set_transform(Vector2.ZERO)

func _face(p: Vector2, time: float, lift: float, dip: float) -> void:
	_oval(p,11,10.4,INK)
	_oval(p-Vector2(0,1),9,8.4,Color("914039"))
	_oval(p-Vector2(1,0),9,7,INK)
	# A hooked horn with a pale cutting edge, anchored in the hit box.
	_plate([Vector2(-31,-24),Vector2(-24,-18),p+Vector2(2,-3),p+Vector2(-5,4),Vector2(-29,-13)],CORAL,2)
	draw_line(Vector2(-29,-21),p+Vector2(-2,-2),MILK,1.9,true)
	draw_line(Vector2(-24,-14),p+Vector2(-3,2),BRONZE,2)
	if fposmod(time+.9,3.41)<.09 or dip>.66:
		draw_line(p+Vector2(-1,1),p+Vector2(6,-1),MILK,1.6)
	else:
		_oval(p+Vector2(2,0),4.4,4.7+lift,HONEY)
		_oval(p+Vector2(1,.3),3,3.5,MILK)
		_oval(p+Vector2(0,.5),1.45,2.5,INK)
	draw_line(p+Vector2(-3,-1),p+Vector2(6,-6-lift),CORAL,2.8,true)

func _shutters(peek: float, time: float) -> void:
	var open := 2.0 + 7*peek + 8*(1.0-_fold)
	_oval(Vector2(0,-16),21.5,16,INK)
	_oval(Vector2(0,-14),19,12,INDIGO)
	_oval(Vector2(0,-7),17,5,Color("256874"))
	draw_line(Vector2(-12,-7),Vector2(13,-7),MINT,1.2)
	var p := Vector2(-9,-12)
	_oval(p,8,4.3,INK)
	if peek > .08:
		_oval(p,4.2,3.8*peek,HONEY)
		_oval(p+Vector2(-1,0),1.2,2.3*peek,INK)
	else:
		draw_line(p-Vector2(3,0),p+Vector2(3,0),MINT,1.3)
	var y := -12-open+.45*sin(time*11)
	_plate([Vector2(-21,-28),Vector2(21,-28),Vector2(19,y-3),Vector2(7,y+2),Vector2(-14,y+2),Vector2(-20,y)],Color("17777d"),2)
	draw_line(Vector2(-17,y-2),Vector2(7,y),MINT,1.7,true)

func _hollow() -> void:
	_plate([Vector2(-21,-28),Vector2(21,-28),Vector2(19,-12),Vector2(22,-2),Vector2(8,-1),Vector2(11,-9),Vector2(4,-17),Vector2(-7,-16),Vector2(-12,-10),Vector2(-9,-2),Vector2(-21,-2),Vector2(-18,-13)],Color("546378"),2.6)
	draw_polyline([Vector2(-16,-3),Vector2(-17,-13),Vector2(-9,-21),Vector2(5,-22),Vector2(14,-14),Vector2(15,-5)],INDIGO,4)
	draw_line(Vector2(-19,-20),Vector2(-17,-15),MILK,1.4)
	draw_line(Vector2(14,-14),Vector2(16,-6),BRONZE,2.4)

func _carapace(empty: bool, time: float) -> void:
	_plate([Vector2(-21,-39),Vector2(19,-39),Vector2(22,-29),Vector2(19,-23),Vector2(8,-20),Vector2(-10,-21),Vector2(-22,-25)],INDIGO,2)
	_plate([Vector2(-20,-38),Vector2(18,-38),Vector2(20,-30),Vector2(15,-26),Vector2(5,-24),Vector2(-17,-26),Vector2(-20,-29)],Color("61677a") if empty else Color("146978"))
	if empty:
		draw_polyline([Vector2(-3,-38),Vector2(-9,-31),Vector2(-2,-30),Vector2(-7,-21)],INK,3,true)
		draw_line(Vector2(-6,-31),Vector2(-1,-36),MILK,1.4,true)
	else:
		_oval(Vector2(-5,-32),14,5.2,Color("399f93"))
		draw_line(Vector2(-18,-32),Vector2(-8,-35),MINT,2.8,true)
		draw_line(Vector2(-16,-32),Vector2(-12,-33),MILK,1.6,true)
		for i in 3:
			var p := Vector2(-3+7*i,-27-i*i*.6)
			draw_line(p,p+Vector2(6,-7+i),INDIGO,4.2,true)
			draw_line(p,p+Vector2(5,-6+i),HONEY,2.1,true)
			draw_line(p+Vector2(4,-5+i),p+Vector2(5,-6+i),MILK,2,true)
	draw_polyline([Vector2(-20,-26),Vector2(-9,-23),Vector2(9,-22),Vector2(19,-25)],BRONZE if empty else HONEY,1.4,true)
	var a := Vector2(-19,-39.5)
	var z := Vector2(19,-39.5)
	draw_line(a,z,INK,6)
	draw_line(a,z,BRONZE,3.8)
	draw_line(a-Vector2(0,1),z-Vector2(0,1),HONEY,2.3)
	draw_line(a-Vector2(-1,1.7),z-Vector2(1,1.7),MILK,1.5)
	for x in [-18,18]:
		_oval(Vector2(x,-39.5),2.7,3,INK)
		_oval(Vector2(x,-39.7),1.6,1.9,HONEY)
		_oval(Vector2(x-.4,-40.4),1,.95,MILK)

func _flashes() -> void:
	for s in _sparks:
		var p := to_local(Vector2(s.x,s.y))
		var t := s.z/.21
		if t < .34: draw_circle(p,6*(1-t),MILK)
		for i in 7:
			var d := Vector2.from_angle(i*TAU/7-.58)
			var tip := p+d*(5+(1-(1-t)*(1-t))*(14+i%3*7))+Vector2.DOWN*12*t*t
			draw_line(tip,tip-d*(1-t)*10,Color(HONEY,1-t),2.8,true)
			draw_line(tip,tip-d*(1-t)*8,Color(MILK,1-t),1.3,true)
	if _hit > 0:
		var t := 1-_hit/.23
		if t<.3: _oval(Vector2(0,-14),20,11,Color(MILK,1-t*3))
		for i in 8:
			var p := Vector2((-1 if i%2 else 1)*(11+(16+i)*t),-10-(4+i)*sin(PI*t))
			draw_circle(p,2.5*(1-t),CORAL if i%3 else HONEY)
