extends Node2D
## The gold ridge stays on the actual one-way surface. The two wing cases
## telescope underneath it, so even a tucked beetle remains a reliable step.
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

var _voice := AudioStreamPlayer2D.new()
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
	_voice.bus = &"SFX"
	_voice.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	_voice.max_distance = 1200.0
	_voice.panning_strength = .83
	_voice.top_level = true
	add_child(_voice)
	_last_x = global_position.x
	process_physics_priority = 201
	_listen.call_deferred()

func _listen() -> void:
	if is_inside_tree() and actor.attack_behavior and not actor.attack_behavior.cue.is_connected(_cue):
		actor.attack_behavior.cue.connect(_cue)
		_fold = float(actor.attack_behavior.state == &"rest")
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
			_steps.clear()
			_fold = float(actor.attack_behavior.state == &"rest")
			_running = 0
			_stride = 0
			_last_clock = -1
			_pin_time = 0
			_last_x = global_position.x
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
	if _voice.playing:
		if not is_instance_valid(_mix) or _mix.volume <= 0 or not b._active():
			_voice.stop()
		else:
			_voice.volume_db = _gain + linear_to_db(_mix.volume)
	if b.clock == _last_clock: return
	_last_clock = b.clock
	scale = Vector2(-b.facing,1)
	_pin_time = maxf(0, _pin_time - delta)
	var moving: bool = b.state in [&"run", &"dash"] and not b.pinned
	if moving:
		_stride += absf(global_position.x - _last_x)
		_shadow = _ground_span()
	elif not b.pinned:
		_shadow = Vector2(0,21)
	_last_x = global_position.x
	_running = move_toward(_running, float(moving), delta * 17)
	_fold = move_toward(_fold, float(b.pinned or b.state == &"rest"), delta * (14 if b.pinned else 8))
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
	var air := state in [&"hop",&"drop"]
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
	if air:
		_wings(fall, time)
	_legs(true, sink, lift, fall)
	_oval(Vector2(2,-14+sink), 18,10, INK)
	_oval(Vector2(4,-14+sink), 14,8, INDIGO)
	for x in [4,10,15]:
		draw_line(Vector2(x,-14+sink), Vector2(x-2,-7+sink), INK, 2)
	_legs(false, sink, lift, fall)
	_carapace(sink, lift, time)
	var head := Vector2(-13-3*lift+7*_fold-1.5*_running, -14+sink-3*lift+fall)
	var sniff: float = pow(maxf(0,sin(time*2.65)),4) if state==&"watch" else 0.0
	head += Vector2(-sniff*2, sniff*3)
	_face(head, time, lift, sniff, fall, dip)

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

func _carapace(sink: float, lift: float, time: float) -> void:
	var p := Vector2(0,-27+sink*.5)
	_oval(p,22.4,13.9+sink*.5,INK)
	_oval(p,20.7,12.2+sink*.5,BRONZE)
	_oval(p-Vector2(0,.85),20.6,11.7+sink*.5,HONEY)
	_oval(p-Vector2(0,2),20.5,11.7+sink*.5,INDIGO)
	_oval(p-Vector2(1,3),19,9.6+sink*.5,Color("186175"))
	_oval(p-Vector2(4,4),14,7.6+sink*.45,Color("37a69b"))
	_oval(p-Vector2(10,5),6,3.2,MINT)
	_oval(p-Vector2(12,5.5),2.7,1.4,MILK)
	for i in 3:
		var spot := p+Vector2(1+i*6,-1-i*i*.9)
		_oval(spot,3.5-i*.57,4.5-i*.7,INK)
		_oval(spot,2.2-i*.45,3.1-i*.6,HONEY)
		_oval(spot-Vector2(.35,.75),1.45-i*.3,1.8-i*.25,MILK)
	# A continuous, low-contrast patina below a level, sunlit ridge.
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
	var shine := fposmod(time*.47,1)
	var glint := Vector2(lerpf(-15,15,shine),-41)
	draw_line(glint,glint+Vector2(0,3+lift),Color(MILK,sin(PI*shine)),1.7)

func _face(p: Vector2, time: float, lift: float, sniff: float, fall: float, dip: float) -> void:
	for i in 2:
		var root := p + Vector2(-6+7*i,-6)
		var bend := root + Vector2(-5,-6+sniff*8)
		var sway := sin(time*5.3+1.8*i)*2.4 + sniff*11 - lift*5 - fall*6 + dip*3
		var tip := bend + Vector2(-8+2*i+8*_fold+6*_running, -1-i*5+sway+_fold*4)
		draw_polyline(PackedVector2Array([root,bend,tip]),INK,2.2)
		draw_circle(tip,3.1,INK)
		draw_circle(tip,2.1,HONEY)
		draw_circle(tip-Vector2(.55,.55),1.15,MILK)
	_oval(p,11,9.7,INK)
	_oval(p-Vector2(.5,1),9.5,7.7,Color("355675"))
	_oval(p-Vector2(1.5,2),8.8,6.8,Color("559aa2"))
	_oval(p-Vector2(.85,-.2),9.8,7.5,INK)
	var blink := dip>.58 or fposmod(time+.9,3.41)<.105
	for i in 2:
		var eye := p+Vector2(-6+7.7*i,-.4)
		if blink:
			draw_line(eye-Vector2(1.7,0),eye+Vector2(1.7,-.5),MILK,1.35)
		else:
			_oval(eye,2.1+i*.45,3.3+lift,MILK)
			_oval(eye+Vector2(-.5,sniff-lift),1.1,1.8,INK)
			draw_circle(eye-Vector2(.95,1+lift-sniff),.63,Color.WHITE)
	_oval(p+Vector2(5,3.3),1.85,.9,Color("eb8a74"))
