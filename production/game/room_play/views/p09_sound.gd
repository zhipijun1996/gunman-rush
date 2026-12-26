extends Node
## Temporary synthesized Foley, scoped to this visit. The orbit clock is the
## transport for both the four clicks and their visible highlights.
const Feed = preload("../stage/p09.gd").Feed
const RATE := 16000
const DROP := 1.50
const PULSE := .16
static var sounds := {}
var drive: WorldOrbitDrive
var player: PlayerMotor
var mixer: GameAudio
var mill := AudioStreamPlayer.new()
var click: Array[AudioStreamPlayer] = []
var thump: Array[AudioStreamPlayer] = []
var previous := 0.0

func setup(wheel: WorldOrbitDrive, feed: Feed, rider: PlayerMotor) -> void:
	drive = wheel
	previous = drive.motion_clock
	player = rider
	mixer = GameAudio.for_origin(self) as GameAudio
	if sounds.is_empty():
		sounds.tooth = _tone(724,.13)
		sounds.wood = _tone(237,.24)
		sounds.drum = _tone(108,.36)
		sounds.mill = _tone(62,1,true)
	for i in 4: click.append(_voice(sounds.tooth,1.0+i*.092))
	thump.append(_voice(sounds.wood,1.0))
	thump.append(_voice(sounds.drum,.88))
	thump.append(_voice(sounds.wood,.64))
	feed.sent.connect(_strike.bind(0))
	feed.landed.connect(_strike.bind(1))
	feed.delivered.connect(_strike.bind(2))
	mill.stream = sounds.mill
	add_child(mill)
	mill.volume_db = -80
	mill.play()

func _voice(sound: AudioStreamWAV, speed: float) -> AudioStreamPlayer:
	var voice := AudioStreamPlayer.new()
	voice.stream = sound
	voice.pitch_scale = speed
	add_child(voice)
	return voice

func _gain(energy: float) -> float:
	return linear_to_db(maxf(.0001,energy*(mixer.volume if mixer else .7)))

func _strike(i: int) -> void:
	thump[i].volume_db = _gain(.72 if i==1 else .55)
	thump[i].play()

func _physics_process(_delta: float) -> void:
	var age := drive.motion_clock
	var p := player.position
	var proximity := 1.0-smoothstep(100,520,p.distance_to(Vector2(1840,735)))
	mill.volume_db = _gain(.26*proximity)
	for i in 4:
		var offset := DROP+i*PULSE
		if age>=offset and floorf((previous-offset)/2)<floorf((age-offset)/2):
			var reach := 1.0-smoothstep(150,860,p.distance_to(Vector2(1570,490)))
			if reach>0:
				click[i].volume_db = _gain(.35*reach)
				click[i].play()
	previous = age

static func _tone(freq: float, length: float, motor := false) -> AudioStreamWAV:
	var sound := AudioStreamWAV.new()
	var buffer := PackedByteArray()
	var count := roundi(length*RATE)
	buffer.resize(count*2)
	sound.mix_rate = RATE
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	if motor:
		sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
		sound.loop_end = count
	for i in count:
		var t := float(i)/RATE
		var a := t*TAU*freq
		var wave := .38*sin(a)+.22*sin(a*1.62)+.12*sin(a*3.14)
		if motor:
			wave = (.22*sin(a)+.13*sin(a*2)+.065*sin(a*5))*(.8+.2*sin(t*TAU*4))
			wave += .18*sin(a*9)*exp(-fposmod(t*8,1)*6)
		else:
			wave = (wave+.25*sin(a*7.3)*exp(-t*100))*exp(-t*6/length)
		buffer.encode_s16(i*2,roundi(wave*32760))
	sound.data = buffer
	return sound
