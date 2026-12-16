extends Node
## Original procedural mono effects. Only a confirmed strike can start a bell
## or its gust. Changing entrances silences the old tails but keeps the breeze.
const RATE := 24000
const FRAME := 800 # capture.gd records 30 frames per second
var _player: PlayerMotor
var _ferry
var _heard_chick := false
var _fall := 0.0
var _voices := {}
var _pcm := {}
var _positions := {}
var _record: FileAccess

func setup(room) -> void:
	_player = room.player
	_ferry = room.ferry
	var folder := OS.get_environment("SPACE_FRAMES")
	if not folder.is_empty():
		_record = FileAccess.open(folder.path_join("room.s16"), FileAccess.WRITE)
		if not _record:
			push_error("Cannot record room sound")
			get_tree().quit(2)
			return
		RenderingServer.frame_post_draw.connect(_mix_frame)
	_make("air", _wind(11.0, false))
	_make("gust", _wind(2.8, true))
	_make("L", _bell(440.0))
	_make("R", _bell(659.25))
	_make("kick", _impact(0.24, 134.0, 0.27, 0.38))
	_make("land", _impact(0.12, 104.0, 0.14, 0.19))
	_make("wood", _impact(0.34, 203.0, 0.24, 0.13))
	_make("sail", _sail())
	_bird_calls()
	_cue("air")
	room.actor.shoot_ability.shot_fired.connect(func(_direction, _id): _cue("kick"))
	var mechanism = room.mechanism
	mechanism.bell_struck.connect(_strike)
	mechanism.bridge_opened.connect(func(): _cue("wood"))
	mechanism.dock_raised.connect(_release)
	mechanism.shortcut_raised.connect(func(): _cue("wood"))
	_ferry.departed.connect(func(): _cue("sail"))
	_ferry.reunited.connect(func(): _cue("duet"))

func _release(_side: String) -> void:
	_heard_chick = true
	_cue("wood")
	_cue("reply")

func _strike(side: String) -> void:
	_cue(side)
	_cue("gust")

func reset(fresh := false) -> void:
	if fresh: _heard_chick = false
	_fall = 0.0
	for key in _voices:
		if key != "air": _voices[key].stop()
	for key in _positions.keys():
		if key != "air": _positions.erase(key)

func advance() -> void:
	if not _heard_chick and _ferry.phase == "bound" and _ferry.age >= 0.3:
		if _player.position.distance_to(_ferry.deck.get_center()) < 270.0:
			_heard_chick = true
			_cue("chick")
	if _player.is_on_floor():
		if _fall > 170.0: _cue("land")
		_fall = 0.0
	else:
		_fall = _player.velocity.y

func _make(key: String, samples: PackedFloat32Array) -> void:
	var bytes := PackedByteArray()
	bytes.resize(2 * samples.size())
	for i in samples.size():
		bytes.encode_s16(2*i, roundi(samples[i] * 32767.0))
	if _record:
		_pcm[key] = bytes
		return
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = RATE
	wave.data = bytes
	if key == "air":
		wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wave.loop_end = samples.size()
	var voice := AudioStreamPlayer.new()
	voice.stream = wave
	add_child(voice)
	_voices[key] = voice

func _cue(key: String) -> void:
	if _record:
		_positions[key] = 0
	else:
		_voices[key].play()

# The Dummy driver has no wall-clock relation to fixed-fps rendering.
# Commit one block per captured image, including the final paused frames.
func _mix_frame() -> void:
	var mix := PackedInt32Array()
	mix.resize(FRAME)
	if not get_tree().paused:
		for key in _positions.keys():
			var bytes: PackedByteArray = _pcm[key]
			var start: int = _positions[key]
			var count := mini(FRAME, (bytes.size() - start) >> 1)
			for i in count:
				mix[i] += bytes.decode_s16(start + 2*i)
			var end := start + 2*count
			if end < bytes.size():
				_positions[key] = end
			elif key == "air":
				_positions[key] = 0
			else:
				_positions.erase(key)
	var block := PackedByteArray()
	block.resize(2*FRAME)
	for i in FRAME:
		block.encode_s16(i*2, clampi(mix[i], -32768, 32767))
	_record.store_buffer(block)

func _exit_tree() -> void:
	if _record:
		RenderingServer.frame_post_draw.disconnect(_mix_frame)
		_record.close()

# Bake the pauses into the same PCM for live play and capture. A reset stops
# the whole exchange, including any reply which hasn't sounded yet.
func _bird_calls() -> void:
	var call := PackedFloat32Array()
	call.resize(roundi(RATE*0.45))
	_chirp(call, 0.0, 0.11, 1650, 2240, 1960, 0.066)
	_chirp(call, 0.19, 0.20, 1820, 2410, 1480, 0.059)
	_make("chick", call)
	call.fill(0.0)
	# Give the wooden dock transient space before the chick answers.
	_chirp(call, 0.12, 0.17, 1570, 2270, 2100, 0.053)
	_make("reply", call)
	call.fill(0.0)
	call.resize(roundi(RATE*1.4))
	_chirp(call, 0.12, 0.16, 1650, 2240, 1960, 0.063)
	# The parent answers in a lower register as the chick crosses the gap.
	_chirp(call, 0.43, 0.31, 990, 1480, 1180, 0.083)
	_chirp(call, 0.78, 0.22, 1250, 1380, 880, 0.069)
	_chirp(call, 1.04, 0.19, 1820, 2410, 1760, 0.056)
	_make("duet", call)

func _chirp(out: PackedFloat32Array, start: float, duration: float,
		from_hz: float, crest: float, to_hz: float, level: float) -> void:
	var offset := roundi(start*RATE)
	var phase := 0.0
	for i in roundi(duration*RATE):
		var t := float(i)/RATE
		var u := t/duration
		var hz := lerpf(from_hz, crest, smoothstep(0.0, 0.36, u))
		hz = lerpf(hz, to_hz, smoothstep(0.36, 1.0, u))
		phase += TAU/RATE * hz * (1.0 + 0.013*sin(TAU*32*t))
		var envelope := smoothstep(0.0, 0.13, u)*(1.0-smoothstep(0.45, 1.0, u))
		out[offset+i] = level*envelope*(sin(phase) + 0.14*sin(2.0*phase))

func _sail() -> PackedFloat32Array:
	# A pair of soft canvas beats, fading into a single puff of wind.
	var out := _wind(1.35, true)
	for i in out.size():
		var t := float(i)/RATE
		var flutter := (1.0-smoothstep(0.28, 0.67, t))*sin(TAU*5.5*t)
		out[i] *= 0.68 + 0.41*flutter
	return out

# A low hum and a beating pair carry the tail after the brighter skirt fades.
func _bell(hz: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(RATE*3)
	for i in out.size():
		var t := float(i)/RATE
		var p := TAU * hz * t
		var body := 0.11*sin(0.501*p) + 0.16*sin(p) + 0.062*sin(1.004*p)
		var skirt := 0.087*sin(1.192*p) + 0.104*sin(2.013*p) + 0.055*sin(2.714*p)
		var edge := 0.10*sin(3.972*p) + 0.075*sin(5.233*p) + 0.045*sin(6.16*p)
		out[i] = minf(1.0,t*850.0) * (body*exp(-2.05*t) + skirt*exp(-4.6*t) + edge*exp(-16.0*t))
	return out

# Two filtered noise bands, with a slower swell underneath the grass rustle.
func _wind(seconds: float, gust: bool) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 973 if gust else 183
	var out := PackedFloat32Array()
	out.resize(roundi(seconds*RATE))
	var low := 0.0
	var mid := 0.0
	var high := 0.0
	for i in out.size():
		var t := float(i)/RATE
		var n := rng.randf_range(-1.0,1.0)
		low += (n-low)*0.015
		mid += (n-mid)*0.084
		high += (n-high)*0.41
		var wave := TAU*t/seconds
		var level := 0.106 + 0.039*sin(2*wave) + 0.021*sin(5*wave) + 0.009*sin(13*wave)
		if gust:
			level = 0.38*smoothstep(0.025,0.49,t)*(1.0-smoothstep(0.65,seconds,t))
		out[i] = level * (mid-low + (high-mid)*(0.11+0.064*sin(7*wave)))
	# Crossfade the seam without changing the integer number of film frames.
	if not gust:
		for i in RATE:
			out[i] = lerpf(out[out.size()-RATE+i],out[i],smoothstep(0.0,RATE,i))
		out.resize(out.size()-RATE)
	return out

func _impact(seconds: float, hz: float, level: float, grit: float) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(hz)
	var out := PackedFloat32Array()
	out.resize(roundi(seconds*RATE))
	var noise := 0.0
	for i in out.size():
		var t := float(i)/RATE
		var p := TAU*hz*t
		noise += (rng.randf_range(-1.0,1.0)-noise)*0.55
		var tap := sin(p + 5.0*(1.0-exp(-140.0*t))) + 0.28*sin(2.46*p)
		out[i] = minf(1.0,2000.0*t)*exp(-6.0*t/seconds)*(level*tap+grit*noise)
	return out
