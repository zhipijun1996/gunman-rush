extends Node2D
## Original mono samples, spatialised by the same world viewport during play and recording.
const RATE := 24000
var bank := {}
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 11750
	bank.paw = _bell(785, .23)
	bank.ready = _bell(910, .26)
	bank.bell = _bell(621, 1.46)
	bank.dock = _bell(517, .54)
	bank.load = _rustle(.38, 2, .24, .61)
	bank.hoof = _rustle(.155, 1, .85, .28)
	bank.charge = _rustle(.42, 4, .77, .5)
	bank.mount = _rustle(.81, 2, .28, .75)
	bank.unload = _rustle(.57, 3, .12, .89)
	bank.sink = _rustle(.48, 1, .32, .36)
	bank.bird = _bird(1630, 1)
	bank.flee = _bird(2010, 2)
	bank.flock = _bird(1320, 3)

func cue(kind: String, at: Vector2, data: Dictionary) -> void:
	var tune := 1.0 - .027 * int(data.get("i", 0))
	if kind == "paw" or kind == "dock":
		_emit("hoof", at, tune)
	if bank.has(kind):
		_emit(kind, at, tune)

func _emit(kind: String, at: Vector2, tune: float) -> void:
	var voice := AudioStreamPlayer2D.new()
	add_child(voice)
	voice.global_position = at
	voice.max_distance = 880.0
	voice.attenuation = 1.4
	voice.pitch_scale = tune
	voice.stream = bank[kind]
	voice.finished.connect(voice.queue_free)
	voice.play()

func _sample(pcm: PackedByteArray) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = pcm
	return stream

func _write(pcm: PackedByteArray, i: int, amp: float) -> void:
	var fade := clampf(minf(i / 30.0, (pcm.size() * .5 - i) / 240.0), 0, 1)
	pcm.encode_s16(2*i, roundi(32767 * fade * clampf(amp, -.95, .95)))

func _bell(hz: float, seconds: float) -> AudioStreamWAV:
	var pcm := PackedByteArray()
	pcm.resize(2 * roundi(RATE * seconds))
	for i in pcm.size() / 2:
		var t := float(i) / RATE
		var p := TAU * hz * t
		var metal := .235 * sin(p) + .075 * sin(1.009*p)
		metal += (.145 * sin(1.508*p) + .057 * sin(2.717*p)) * exp(-7*t)
		var tap := (.085 * sin(3.95*p) + .1 * rng.randf_range(-1, 1)) * exp(-170*t)
		_write(pcm, i, metal * exp(-4.75*t/seconds) + tap)
	return _sample(pcm)

func _rustle(seconds: float, strokes: int, weight: float, air: float) -> AudioStreamWAV:
	var pcm := PackedByteArray()
	pcm.resize(2 * roundi(RATE * seconds))
	var low := 0.0
	var high := 0.0
	for i in pcm.size() / 2:
		var t := float(i) / RATE
		var u := fmod(t * strokes / seconds, 1.0)
		var noise := rng.randf_range(-1, 1)
		low = lerpf(low, noise, .055)
		high = lerpf(high, noise, .54)
		var thud := weight * (.63*sin(110*u - 47*u*u) + .36*high) * minf(80*u, 1) * exp(-7*u)
		var wash := air * (.85*low + .23*high) * sin(PI*u)
		_write(pcm, i, (thud + wash) * (1 - .45*t/seconds))
	return _sample(pcm)

func _bird(hz: float, notes: int) -> AudioStreamWAV:
	var pcm := PackedByteArray()
	pcm.resize(2 * roundi(RATE * .145 * notes))
	var phase := 0.0
	for i in pcm.size() / 2:
		var age := float(i) / RATE / .145
		var u := fmod(age, 1.0)
		phase += TAU * hz / RATE * (1 + .093*floor(age) + .28*sin(4.8*u))
		var env := sin(PI * minf(1, u*1.36))
		_write(pcm, i, (.201*sin(phase) + .036*sin(phase*2)) * env * env)
	return _sample(pcm)
