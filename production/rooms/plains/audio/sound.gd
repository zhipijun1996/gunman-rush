extends Node
## WorldAudio keeps the exploration score, battle score and wind alive across
## doors. Only these four positional effects belong to the current room.
const BELL := preload("bell.wav")
const GUST := preload("gust.wav")
const CHICK := preload("chick.wav")
const DUET := preload("duet.wav")
const PLANK := preload("plank.wav")
const BOLT := preload("bolt.wav")
const TOOTH := preload("tooth.wav")
const SCUTTLE := preload("scuttle.wav")
const WING := preload("wing.wav")
const Winch := preload("../p07/east_winch.gd")
const Ferry := preload("../p06/ferry.gd")
const Beetle := preload("../p06/hazard.gd")

class Voice extends AudioStreamPlayer2D:
	var level: float
	var service: GameAudio

	func setup(parent: Node, mix: GameAudio) -> void:
		service = mix
		bus = &"SFX"
		playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		# Let offscreen arrivals carry back across the valley.
		max_distance = 2800.0
		panning_strength = 0.83
		parent.add_child(self)

	func cue(clip: AudioStream, at: Vector2, db: float, pitch := 1.0) -> void:
		if service.volume <= 0.0 or not can_process(): return
		stream = clip
		global_position = at
		level = db
		volume_db = db + linear_to_db(service.volume)
		pitch_scale = pitch
		play()

var _bell := Voice.new()
var _air := Voice.new()
var _impact := Voice.new()
var _detail := Voice.new()
var _session: OrdinaryRoomSession

var _crossing: Node
var _ferry: Ferry
var _bug: Beetle
var _phase: int
var _step_x: float
var _called := false
var _gust_side := ""
var _lift_phase := ""
var _ratchet_y := 0.0

var _fight: WorldRoomEncounter
var _east: WorldDandelionPlatform
var _sealed := false
var _heard_wave := -1
var _plunge := false
var _raised: float
var _echo := 0.0

func attach(s: OrdinaryRoomSession) -> void:
	_session = s
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = 201
	for voice: Voice in [_bell, _air, _impact, _detail]:
		voice.setup(self, s.audio_service)
	s.controller.died.connect(_silence)
	_crossing = s.get_node_or_null("Plains06")
	if _crossing:
		_ferry = _crossing.ferry
		_bug = _crossing.hazard
		_phase = _bug.phase
		_step_x = _bug.position.x
		_lift_phase = _ferry.phase
		_crossing.mechanism.bell_struck.connect(_strike)
		_crossing.mechanism.dock_raised.connect(_dock)
		_crossing.mechanism.bridge_opened.connect(_bridge)
		_crossing.mechanism.shortcut_raised.connect(_shortcut)
		_ferry.departed.connect(_depart)
		_ferry.reunited.connect(_reunite)
	else:
		_fight = s.encounters[0]
		_sealed = _fight.arena.sealed
		_east = s.get_node("Carrier7").right
		_raised = 1.0 - _east.sink / _east.max_sink
		var host := s.get_parent() as WorldGameHost
		if host: host.crossing_finished.connect(_blocked.bind(host))

func _physics_process(delta: float) -> void:
	if not _session.lifetime.active or _session.controller.actor_resources.health.terminal:
		_silence()
		return
	if _crossing:
		_valley()
	else:
		_arena(delta)
	for voice: Voice in [_bell, _air, _impact, _detail]:
		if not voice.playing: continue
		if _session.audio_service.volume <= 0.0:
			voice.stop()
		else:
			voice.volume_db = voice.level + linear_to_db(_session.audio_service.volume)

func _silence() -> void:
	_echo = 0.0
	for voice: Voice in [_bell, _air, _impact, _detail]:
		voice.stop()
		voice.stream = null

func _exit_tree() -> void:
	_silence()

func _strike(side: String) -> void:
	var bell: Dictionary = _crossing.mechanism.bells[side]
	_bell.cue(BELL, bell.pos, -6, 1.5 if side == "R" else 1.0)
	_gust_side = side
	var travel := absf(bell.pos.x - bell.path[-1].x) / float(bell.speed)
	_air.cue(GUST, bell.pos, -18, GUST.get_length() / (travel + 0.52))

func _dock(side: String) -> void:
	_gust_side = ""
	_air.stop()
	var bell: Dictionary = _crossing.mechanism.bells[side]
	_impact.cue(PLANK, bell.board.rect.get_center(), -5, 1.08 if side == "R" else .91)
	if not _ferry.saved:
		_called = true
		_detail.cue(CHICK, _ferry.deck.get_center(), -17, 1.07)

func _bridge() -> void:
	var ends: Array = _crossing.layout.bridge
	_impact.cue(PLANK, FixedWorldProvider.point(ends[0]).lerp(FixedWorldProvider.point(ends[1]), .5), -5, .72)

func _shortcut() -> void:
	_impact.cue(PLANK, FixedWorldProvider.rect(_crossing.layout.shortcut[0]).get_center(), -6, 1.24)

func _depart() -> void:
	_ratchet_y = _ferry.deck.get_center().y
	_air.cue(GUST, _ferry.deck.get_center(), -18, GUST.get_length() / _ferry.RISE)

func _reunite() -> void:
	_detail.cue(DUET, _ferry.nest.get_center(), -15)

func _valley() -> void:
	if not _gust_side.is_empty():
		_air.global_position = _crossing.mechanism.bells[_gust_side].wave
	var deck := _ferry.deck.get_center()
	if not _called and _ferry.phase == "bound" and _ferry.age >= .3 and _session.player.position.distance_to(deck) < 270:
		_called = true
		_detail.cue(CHICK, deck, -17)
	if _ferry.phase == "rising":
		_air.global_position = deck
		if _ratchet_y - deck.y >= 92:
			_ratchet_y = deck.y
			_impact.cue(TOOTH, deck, -14, 1.0 + _ferry.age * .08)
	elif _lift_phase == "rising":
		_air.stop()
		_impact.cue(PLANK, deck, -9, 1.12 if _ferry.phase == "high" else .76)
	_lift_phase = _ferry.phase

	if _phase != _bug.phase:
		_phase = _bug.phase
		if _phase == _bug.REAR:
			_detail.cue(SCUTTLE, _bug.position, -6, .76)
		elif _phase in [_bug.DASH, _bug.REST]:
			_impact.cue(PLANK, _bug.position, -8, .84 if _phase == _bug.DASH else .62)
	if _bug.pinned and _detail.stream == SCUTTLE:
		_detail.stop()
	elif _phase in [_bug.RUN, _bug.DASH] and _step_x - _bug.position.x >= 40:
		_step_x = _bug.position.x
		_detail.cue(SCUTTLE, _bug.position, -8, 1.02 if _phase == _bug.RUN else 1.22)

func _blocked(room_id: String, edge: String, ok: bool, host: WorldGameHost) -> void:
	if ok or room_id != "P07" or edge != "d007" or host.active != _session: return
	if host.last_error != "passage_requirements_unmet" or not _fight.arena.cleared: return
	if _session.state.has(_fight.encounter.completion_flag): return
	_impact.cue(BOLT, Winch.HEAD, -5, .86)
	_echo = .67 # Cable reflection reaches the bell.

func _arena(delta: float) -> void:
	var arena := _fight.arena
	if not _sealed and arena.sealed:
		_sealed = true
		_impact.cue(BOLT, arena.entry_gate.bounds.get_center(), -5, .73)
	# The arena owns its warning bell. Wait for Flock7 to resolve the side
	# and for the second wave's dive to commit before voicing each approach.
	if not arena.warning_points.is_empty():
		if _heard_wave != _fight.next_wave and arena.remaining <= .96:
			_heard_wave = _fight.next_wave
			_air.cue(WING, arena.warning_points[0], -8)
		if not _plunge and arena.warning_points.size() == 3 and arena.remaining <= .49:
			_plunge = true
			_air.cue(WING, arena.warning_points[2], -6, .84)
	if not arena.cleared: return
	if _session.state.has(_fight.encounter.completion_flag):
		_echo = 0
		_wind_up()
	elif _echo > 0:
		_echo = maxf(0, _echo - delta)
		if _echo == 0: _bell.cue(BELL, Winch.BELL, -10, 1.5)

func _wind_up() -> void:
	var now := 1.0 - _east.sink / _east.max_sink
	if now <= _raised: return
	# Leave space for the committed coin cue. Only actual travel advances
	# the drum, including a stroke interrupted at the wall.
	if _raised < .13 and now >= .13: _bell.cue(BELL, Winch.BELL, -7, 2.0)
	if _raised < .24 and now >= .24: _impact.cue(BOLT, Winch.HEAD, -9, 1.28)
	if now >= 1.0:
		_impact.cue(PLANK, _east.global_position, -6, .87)
	elif floori(_raised * 9) != floori(now * 9):
		_detail.cue(TOOTH, Winch.DRUM, -12, .84 + now * .38)
	_raised = now
