class_name GameAudio
extends Node
## Local presentation consumer: bounded voices, no gameplay or random-stream writes.
const MAX_VOICES := 12
const MECHANISM_BELL_SOUND := preload("res://assets/audio/ambience_v1/plains_chime_a.wav")
# Existing quiet-02 bell recording: lift only the accepted mechanism transient,
# without changing the selected ambience asset/mix or any other cue's gain.
const MECHANISM_BELL_GAIN_DB := 12.0
const CLOCK_RESONANCE := preload("res://assets/plains_v07/audio/clock_resonance.wav")
const ACQUISITION_FANFARE := preload("res://assets/world_interactions/major_acquisition/field_fanfare.wav")
const REST_CUES := {
	&"rest_contact": preload("res://assets/player_presentation_01/charging/audio/contact.wav"),
	&"rest_current": preload("res://assets/player_presentation_01/charging/audio/current.wav"),
	&"rest_restore": preload("res://assets/player_presentation_01/charging/audio/restore.wav"),
}
const RENEWAL_CUES := {
	&"boss_arrival_roar": preload("res://assets/audio/vfx_renewal/boss_roar.wav"),
	&"boss_arrival_land": preload("res://assets/audio/vfx_renewal/boss_land.wav"),
	&"boss_gate": preload("res://assets/audio/vfx_renewal/gate.wav"),
	&"boss_arrival_air": preload("res://assets/audio/vfx_renewal/boss_air.wav"),
	&"boss_impact": preload("res://assets/audio/vfx_renewal/boss_land.wav"),
	&"chest_reveal": preload("res://assets/audio/vfx_renewal/chest.wav"),
	&"loot_scatter": preload("res://assets/audio/vfx_renewal/spill.wav"),
	&"coin_bounce": preload("res://assets/audio/vfx_renewal/bounce.wav"),
	&"coin": preload("res://assets/audio/vfx_renewal/coin.wav"),
}
const FOCUS_CUES := {
	&"heal_gather": preload("res://assets/audio/vfx_renewal/gather.wav"),
	&"heal_release": preload("res://assets/audio/vfx_renewal/restore.wav"),
}
# Per-origin death timbre; the existing accepted cue still owns timing/pooling.
const CUE_STREAM_OVERRIDES_META := &"audio_cue_stream_overrides"
const CUES := [&"focus_start", &"focus_end", &"enemy_defeat", &"door", &"warning", &"boss_impact", &"click", &"confirm", &"coin", &"note", &"victory", &"jump", &"land", &"step", &"hurt", &"shot", &"impact", &"armour", &"core", &"enemy_shot", &"heal", &"death", &"bell", &"denied", &"roar"]
const REGIONAL_CUE_PATHS := {
	&"plains_water_splash": "res://assets/plains_v07/audio/water_splash.ogg",
	&"forest_wind": "res://assets/forest_bible_v2/audio/forest_wind.wav",
	&"forest_fruit": "res://assets/forest_bible_v2/audio/forest_fruit.wav",
	&"forest_web": "res://assets/forest_bible_v2/audio/forest_web.wav",
}
var volume := 0.7:
	set(value):
		volume = clampf(value, 0.0, 1.0) if is_finite(value) else 0.0
		if is_instance_valid(ambience): ambience.session_volume = volume
		for voice: AudioStreamPlayer in _voices:
			voice.volume_db = linear_to_db(maxf(0.0001, volume)) - float(voice.get_meta("attenuation", 7.0))
var ambience: GameAmbience
var played: Dictionary = {}
var _voices: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _last: Dictionary = {}
var _clock := 0.0
var _shutting_down := false
var _playbacks: Array[WeakRef] = []
var audio_profile := "original"
var director_events: Array[Dictionary] = []
var director_dropped := 0
var director_preemptions := 0
var _director_bank: Dictionary = {}
var _director_rules: Dictionary = {}
var _director_last: Dictionary = {}
var _director_variants: Dictionary = {}
var _director_clock := 0.0
var _director_random := RandomNumberGenerator.new()
var _director_profiles: Array[String] = ["A", "B"]
var _director_suppressed: Array[StringName] = []
var _audition_focus: StringName = &""
var _selected_profiles: Dictionary = {}
var _selected_configured := false
## Scoped plains material cues share this same12voice pool and ownership.
var material_events: Array[Dictionary] = []
var material_dropped := 0
var material_preemptions := 0
var _candidate_revisions: Dictionary = {}

static func for_origin(origin: Node) -> Node:
	# The existing game_audio registration is scoped by ancestry, not by the
	# order unrelated worlds entered the tree. A closing owner still owns its
	# origin: return it and let its playback methods reject new work. Skipping
	# it would incorrectly send cues/stops into an ancestor or sibling world.
	# Return Node to retain the existing Bellstrider service test-double API.
	if not is_instance_valid(origin) or not origin.is_inside_tree(): return null
	var scope := origin
	while scope != null:
		if scope is GameAudio or scope.is_in_group(&"game_audio"): return scope
		for child: Node in scope.get_children():
			if child is GameAudio or child.is_in_group(&"game_audio"): return child
		scope = scope.get_parent()
	return null

static func cue_committed_reward(origin: Node, event_id: StringName, legacy_cue: StringName) -> void:
	# Only call after COMMITTED. Reward confirmation belongs to the accepted
	# menu transaction, so it can finish while that menu still pauses the world.
	if event_id not in [&"chest_open", &"item_get"] or legacy_cue not in [&"confirm", &"note"]: return
	if not is_instance_valid(origin) or not origin.is_inside_tree(): return
	var service := for_origin(origin) as GameAudio
	if service == null: return
	if service.is_director_event_suppressed(event_id): return
	if service.director_profile_for_event(event_id) != "original":
		service.play_director_event(event_id, "", origin, false, true)
	else:
		service._play_original(legacy_cue, null, true, origin)

func configure_candidate_revision(event_id: StringName, candidate: Dictionary) -> bool:
	# Explicit feedback revision within the same bank/voice pool. The original
	# user selection and audition A/B/C candidates remain available unchanged.
	var revision_id: Variant = candidate.get("id")
	if _shutting_down or not has_director_event(event_id) or not revision_id is String or revision_id.is_empty(): return false
	var paths: Variant = candidate.get("variants")
	if not paths is Array or paths.is_empty(): return false
	for path: Variant in paths:
		if not path is String or not ResourceLoader.exists(path, "AudioStream"): return false
	_candidate_revisions[event_id] = candidate.duplicate(true)
	return true

static func ensure_buses() -> void:
	# Unity buses preserve the original mix; candidates can be balanced separately.
	for bus_name: StringName in [&"SFX", &"UI", &"Ambience", &"Music"]:
		if AudioServer.get_bus_index(bus_name) >= 0: continue
		# Godot4.7.2 Web Sample addAt(-1) incorrectly moves the appended bus.
		# Growing the count keeps the native and browser bus indices aligned.
		var index := AudioServer.bus_count
		AudioServer.bus_count = index + 1
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, &"Master")

static func cue_event(origin: Node, event_id: StringName, legacy_cue: StringName) -> void:
	if not is_instance_valid(origin) or not origin.is_inside_tree(): return
	var service := for_origin(origin) as GameAudio
	if service == null: return
	if service.is_director_event_suppressed(event_id): return
	if service.director_profile_for_event(event_id) != "original":
		service.play_director_event(event_id, "", origin)
	else:
		# The semantic event selected original, even if its shared fallback cue
		# has a different selection (e.g. chest_open -> confirm).
		service._play_original(legacy_cue, service._origin_stream_override(origin, legacy_cue))

static func cue_cinematic(origin: Node, id: StringName) -> bool:
	# Explicit paused-world presentation; still uses this world's bounded voice pool.
	if id not in [&"mechanism_bell", &"clock_resonance", &"armour"] or not is_instance_valid(origin) or not origin.is_inside_tree(): return false
	var service := for_origin(origin) as GameAudio
	return service._play_original(id, null, false, origin, true) if service != null else false


static func cue_acquisition(origin: WorldAcquisitionPresentation) -> bool:
	var service := for_origin(origin) as GameAudio
	return service._play_original(&"major_acquisition",null,false,origin,true) if service!=null else false

static func cue_rest(origin: WorldRestSequence, id: StringName) -> bool:
	if not is_instance_valid(origin) or not origin.is_inside_tree() or not origin.active or not REST_CUES.has(id): return false
	if id==&"rest_restore" and not origin.committed: return false
	var service:=for_origin(origin) as GameAudio
	return service._play_original(id,null,false,origin,true) if service!=null else false

static func cue_focus(origin: WorldFocusHeal, id: StringName) -> bool:
	if not is_instance_valid(origin) or not FOCUS_CUES.has(id):return false
	if (id==&"heal_gather" and origin.elapsed<=0) or (id==&"heal_release" and origin.flash<=0):return false
	var service:=for_origin(origin) as GameAudio
	if service!=null:service._reserve_focus_voice()
	return service._play_original(id,null,false,origin) if service!=null else false

func _reserve_focus_voice()->void:
	var victim:AudioStreamPlayer
	for voice:AudioStreamPlayer in _voices:
		if not voice.playing and not voice.stream_paused:return
		if int(voice.get_meta("audio_priority",50))<80 and (victim==null or int(voice.get_meta("audio_priority",50))<int(victim.get_meta("audio_priority",50))):victim=voice
	if victim!=null:
		victim.stop();victim.stream=null;_clear_director_metadata(victim)

func pause_origin(origin: Node, value: bool) -> void:
	for voice: AudioStreamPlayer in _voices:
		if not voice.has_meta("director_origin"):continue
		var reference: Variant=voice.get_meta("director_origin")
		if reference is WeakRef and reference.get_ref()==origin:voice.stream_paused=value

static func cue(origin: Node, id: StringName) -> void:
	if not is_instance_valid(origin) or not origin.is_inside_tree(): return
	var service := for_origin(origin) as GameAudio
	if service:
		var event_id := service.director_event_for_cue(id)
		if service.is_director_event_suppressed(event_id): return
		if service.director_profile_for_event(event_id) != "original":
			service.play_director_event(event_id, "", origin)
			return
		service._play_original(id, service._origin_stream_override(origin, id),false,origin)

func _origin_stream_override(origin: Node, id: StringName) -> AudioStream:
	if id != &"enemy_defeat": return null
	var overrides: Variant = origin.get_meta(CUE_STREAM_OVERRIDES_META, {})
	if overrides is Dictionary:
		var candidate: Variant = overrides.get(id)
		if candidate is AudioStream: return candidate
	return null

static func stop_region(origin: Node) -> void:
	if not is_instance_valid(origin) or not origin.is_inside_tree(): return
	var service := for_origin(origin) as GameAudio
	if service: service.stop_regional_cues()

static func stop_origin(origin: Node, sustained_only: bool = true) -> void:
	if not is_instance_valid(origin) or not origin.is_inside_tree(): return
	var service := for_origin(origin) as GameAudio
	if service: service.stop_director_cues(origin, sustained_only)

static func hook_connected(origin: Node) -> void:
	if not is_instance_valid(origin) or not origin.is_inside_tree(): return
	var service := for_origin(origin) as GameAudio
	if service == null: return
	if service.director_profile_for_event(&"hook_connect") == "original":
		service._play_original(&"bell")
	else:
		service.play_director_event(&"hook_connect", "", origin)
	if service.director_profile_for_event(&"hook_pull") != "original":
		service.play_director_event(&"hook_pull", "", origin, true)

func stop_regional_cues() -> void:
	clear_ambience()
	stop_director_cues(null, false, true)
	for voice: AudioStreamPlayer in _voices:
		if REGIONAL_CUE_PATHS.has(voice.get_meta("cue_id", &"")):
			voice.stop()
			voice.stream = null

## Candidate ambience is lazy and opt-in; original formal consumers allocate none.
func configure_ambience(manifest_path: String) -> bool:
	if _shutting_down or not is_inside_tree() or not FileAccess.file_exists(manifest_path): return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(manifest_path))
	if not parsed is Dictionary: return false
	if not is_instance_valid(ambience):
		var component := GameAmbience.new()
		add_child(component)
		if not component.configure(parsed):
			component.free()
			return false
		ambience = component
	else:
		if not ambience.configure(parsed): return false
	ambience.session_volume = volume
	return true

func set_ambience_region(region_id: String, profile: String, origin: Node, listener: Node2D) -> bool:
	if _shutting_down or not is_instance_valid(ambience): return false
	return ambience.select_region(region_id, profile, origin, listener)

func clear_ambience() -> void:
	if is_instance_valid(ambience): ambience.clear()

func _ready() -> void:
	ensure_buses()
	_director_random.randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(&"game_audio")
	for id: StringName in CUES:
		_streams[id] = load("res://assets/audio/kenney/%s.ogg" % id)
	for id: StringName in REGIONAL_CUE_PATHS:
		_streams[id] = load(REGIONAL_CUE_PATHS[id])
	_streams[&"mechanism_bell"] = MECHANISM_BELL_SOUND
	_streams[&"clock_resonance"] = CLOCK_RESONANCE
	_streams[&"major_acquisition"] = ACQUISITION_FANFARE
	_streams.merge(REST_CUES)
	_streams.merge(FOCUS_CUES)
	_streams.merge(RENEWAL_CUES,true)
	for index: int in MAX_VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	get_tree().node_added.connect(_observe_button)
	_observe_subtree(get_tree().root)

func _observe_subtree(node: Node) -> void:
	_observe_button(node)
	for child: Node in node.get_children(): _observe_subtree(child)

func _observe_button(node: Node) -> void:
	if not node is BaseButton or node.get_meta("audio_skip_click", false): return
	var callback := _click_from_button.bind(node)
	if not node.pressed.is_connected(callback): node.pressed.connect(callback)

func _click_from_button(button: BaseButton) -> void:
	# Resolve at the actual press so reparented controls follow their new host.
	# All services may observe tree additions, but only the local owner plays.
	if for_origin(button) == self: _click()

func _click() -> void:
	# Explicit accepted confirm/denied consumers own candidate UI feedback.
	# A generic BaseButton press cannot also announce a successful transaction.
	if audio_profile in ["original", "selected"] or has_director_event(&"click"): play(&"click")

func _process(delta: float) -> void:
	if is_instance_valid(ambience): ambience.session_volume = volume
	_clock += delta
	_director_clock += delta / maxf(0.001, Engine.time_scale)
	for voice: AudioStreamPlayer in _voices:
		if not voice.has_meta("director_origin"): continue
		var owner_ref: Variant = voice.get_meta("director_origin")
		# Paused AudioStreamPlayer.playing is false while its playback and stream
		# remain owned. Unloading during pause must release those tails too.
		if not owner_ref is WeakRef: continue
		var origin := (owner_ref as WeakRef).get_ref() as Node
		if not is_instance_valid(origin) or not origin.is_inside_tree():
			voice.stop()
			voice.stream = null
	_playbacks = _playbacks.filter(func(reference: WeakRef) -> bool: return reference.get_ref() != null)

func play(id: StringName, stream_override: AudioStream = null) -> bool:
	var event_id := director_event_for_cue(id)
	if is_director_event_suppressed(event_id): return false
	if director_profile_for_event(event_id) != "original":
		return play_director_event(event_id)
	return _play_original(id, stream_override)

func play_enemy_material(kind: StringName, stream: AudioStream, origin: Node, species: StringName) -> bool:
	if _shutting_down or stream == null or volume <= 0 or not is_instance_valid(origin) or not origin.is_inside_tree() or get_tree().paused: return false
	if kind not in [&"hurt", &"death", &"land"]: return false
	var semantic := &"enemy_death" if kind == &"death" else &"enemy_hurt" if kind == &"hurt" else &"land"
	if is_director_event_suppressed(semantic): return false
	# Explicit lab audition may replace only this accepted hurt layer. Normal
	# gameplay and original auditions retain the current species material.
	if kind == &"hurt" and _audition_focus == &"enemy_hurt" and director_profile_for_event(semantic) != "original":
		return play_director_event(semantic, "", origin)
	var event := StringName("plains_enemy_" + String(kind))
	var priority := 80 if kind == &"death" else 45 if kind == &"hurt" else 35
	var cap := 3 if kind in [&"death", &"hurt"] else 2
	var active: Array[AudioStreamPlayer] = []
	var selected: AudioStreamPlayer
	for voice: AudioStreamPlayer in _voices:
		if not voice.playing:
			if selected == null: selected = voice
		elif voice.get_meta("director_event", &"") == event:
			active.append(voice)
	if active.size() >= cap:
		if kind != &"death":
			material_dropped += 1
			return false
		# Rapid kills replace the oldest material-death tail, never grow a pool.
		selected = active[0]
		for voice: AudioStreamPlayer in active:
			if float(voice.get_meta("material_started", 0.0)) < float(selected.get_meta("material_started", 0.0)): selected = voice
	elif selected == null and kind == &"death":
		# Existing critical player death/hurt/warning cues carry priority90;
		# material kills can preempt ordinary shots/steps and light reactions only.
		var lowest := priority
		for voice: AudioStreamPlayer in _voices:
			var candidate := int(voice.get_meta("audio_priority", 100))
			if candidate < lowest:
				lowest = candidate
				selected = voice
	if selected == null:
		material_dropped += 1
		return false
	if selected.playing:
		selected.stop()
		selected.stream = null
		material_preemptions += 1
	_clear_director_metadata(selected)
	selected.process_mode = Node.PROCESS_MODE_PAUSABLE
	selected.set_meta("director_event", event)
	selected.set_meta("director_family", &"enemy_material")
	selected.set_meta("director_origin", weakref(origin))
	selected.set_meta("director_sustained", false)
	selected.set_meta("material_started", _clock)
	selected.set_meta("audio_priority", priority)
	var legacy := &"enemy_defeat" if kind == &"death" else &"hurt" if kind == &"hurt" else &"land"
	selected.set_meta("cue_id", legacy)
	selected.bus = &"SFX"
	selected.stream = stream
	var attenuation := 8.0 if kind == &"death" else 11.0
	selected.set_meta("attenuation", attenuation)
	selected.volume_db = linear_to_db(volume) - attenuation
	selected.play()
	if selected.has_stream_playback(): _playbacks.append(weakref(selected.get_stream_playback()))
	played[legacy] = int(played.get(legacy, 0)) + 1
	material_events.append({"event": String(event), "species": String(species), "origin_id": origin.get_instance_id(), "clock": _clock, "stream": stream.resource_path})
	if material_events.size() > 128: material_events.pop_front()
	return true

## Bellstrider's event producer supplies authored streams; the shared service
## retains voice ownership, priorities, pause and origin teardown.
func play_boss_cue(event_id: StringName, stream: AudioStream, origin: Node, priority: int = 90, attenuation_db: float = 7.0) -> bool:
	if _shutting_down or stream == null or volume <= 0 or not is_instance_valid(origin) or not origin.is_inside_tree() or get_tree().paused: return false
	if not String(event_id).begins_with("bellstrider_") or not is_finite(attenuation_db): return false
	priority = clampi(priority,0,90)
	var selected: AudioStreamPlayer
	var replaceable: AudioStreamPlayer
	var lowest := priority
	var event_count := 0
	for voice: AudioStreamPlayer in _voices:
		if not voice.playing:
			if selected == null: selected = voice
			continue
		if voice.get_meta("director_event",&"") == event_id: event_count += 1
		var current := int(voice.get_meta("audio_priority",100))
		if current < lowest:
			lowest = current
			replaceable = voice
	if event_count >= 2: return false
	if selected == null:
		selected = replaceable
		if selected == null: return false
		selected.stop()
		selected.stream = null
		director_preemptions += 1
	_clear_director_metadata(selected)
	selected.process_mode = Node.PROCESS_MODE_PAUSABLE
	selected.set_meta("director_event",event_id)
	selected.set_meta("director_family",&"bellstrider")
	selected.set_meta("director_origin",weakref(origin))
	selected.set_meta("director_sustained",false)
	selected.set_meta("audio_priority",priority)
	selected.set_meta("cue_id",event_id)
	selected.set_meta("attenuation",clampf(attenuation_db,0.0,24.0))
	selected.bus = &"SFX"
	selected.stream = stream
	selected.volume_db = linear_to_db(volume)-clampf(attenuation_db,0.0,24.0)
	selected.play()
	if selected.has_stream_playback(): _playbacks.append(weakref(selected.get_stream_playback()))
	played[event_id] = int(played.get(event_id,0))+1
	director_events.append({"id":event_id,"candidate":"bellstrider_01","variant":0,"path":stream.resource_path,"tick":Engine.get_physics_frames(),"bus":&"SFX","priority":priority})
	if director_events.size()>256: director_events.pop_front()
	return true

func _play_original(id: StringName, stream_override: AudioStream = null, committed_reward: bool = false, origin: Node = null, cinematic: bool = false) -> bool:
	if _shutting_down or not _streams.has(id) or volume <= 0: return false
	var menu_reward := committed_reward and id in [&"confirm", &"note"]
	var rest_cinematic: bool = cinematic and origin is WorldRestSequence and origin.active and REST_CUES.has(id)
	var acquisition := cinematic and id==&"major_acquisition" and origin is WorldAcquisitionPresentation
	var pause_safe: bool = menu_reward or rest_cinematic or acquisition or (cinematic and id in [&"mechanism_bell", &"clock_resonance", &"armour"])
	if get_tree().paused and not pause_safe and id not in [&"click", &"confirm", &"denied"]: return false
	var interval := 0.16 if id in [&"step", &"denied", &"armour"] else 0.055
	if _clock - float(_last.get(id, -100.0)) < interval: return false
	if RENEWAL_CUES.has(id):
		var active:=0
		for voice:AudioStreamPlayer in _voices:
			if (voice.playing or voice.stream_paused) and voice.get_meta("cue_id",&"")==id:active+=1
		if active>=(1 if id in [&"chest_reveal",&"boss_arrival_air",&"boss_arrival_land",&"boss_arrival_roar",&"boss_gate",&"boss_impact"] else 2):return false
	for voice: AudioStreamPlayer in _voices:
		if voice.playing or voice.stream_paused: continue
		_last[id] = _clock
		played[id] = int(played.get(id, 0)) + 1
		voice.process_mode = Node.PROCESS_MODE_ALWAYS if pause_safe or id in [&"click", &"confirm", &"denied"] else Node.PROCESS_MODE_PAUSABLE
		voice.set_meta("cue_id", id)
		_clear_director_metadata(voice)
		if (FOCUS_CUES.has(id) or RENEWAL_CUES.has(id)) and is_instance_valid(origin):
			voice.set_meta("director_event",id)
			voice.set_meta("director_origin",weakref(origin))
			voice.set_meta("director_sustained",id==&"heal_gather")
		if cinematic and is_instance_valid(origin):
			voice.set_meta("director_event", id if rest_cinematic or acquisition else &"cinematic")
			voice.set_meta("director_origin", weakref(origin))
			voice.set_meta("director_sustained",id==&"rest_current")
		if menu_reward:
			voice.set_meta("committed_reward", true)
			voice.set_meta("director_event", &"legacy_committed_reward")
			if is_instance_valid(origin): voice.set_meta("director_origin", weakref(origin))
		voice.set_meta("audio_priority", 90 if id in [&"hurt", &"death", &"warning", &"enemy_defeat", &"boss_impact", &"boss_arrival_roar", &"mechanism_bell", &"clock_resonance"] else 70 if rest_cinematic else 20 if id == &"step" else 50)
		if FOCUS_CUES.has(id):voice.set_meta("audio_priority",80)
		if acquisition: voice.set_meta("audio_priority",90)
		voice.bus = &"Ambience" if REGIONAL_CUE_PATHS.has(id) else &"UI" if id in [&"click", &"confirm", &"denied"] else &"SFX"
		voice.stream = stream_override if stream_override != null else _streams[id]
		var attenuation := -MECHANISM_BELL_GAIN_DB if id == &"mechanism_bell" else 3.0 if id == &"clock_resonance" else 16.0 if id == &"forest_wind" else 11.0 if REGIONAL_CUE_PATHS.has(id) else 18.0 if id == &"step" else 10.0 if id in [&"shot", &"land", &"jump", &"click"] else 7.0
		if FOCUS_CUES.has(id):attenuation=1.0
		if id==&"boss_arrival_roar":attenuation=2.5
		voice.set_meta("attenuation", attenuation)
		voice.volume_db = linear_to_db(volume) - attenuation
		voice.play()
		if voice.has_stream_playback(): _playbacks.append(weakref(voice.get_stream_playback()))
		return true
	# A/B keeps unselected critical legacy cues audible under candidate load.
	# Original profile deliberately retains its existing full-pool drop policy.
	if rest_cinematic or acquisition or (audio_profile != "original" and id in [&"death", &"warning", &"boss_impact"]) or id in [&"mechanism_bell", &"clock_resonance", &"boss_arrival_roar"]:
		var replaceable: AudioStreamPlayer
		var lowest_priority := 70 if rest_cinematic else 90
		for voice: AudioStreamPlayer in _voices:
			var priority := int(voice.get_meta("audio_priority", 100))
			if priority < lowest_priority:
				replaceable = voice
				lowest_priority = priority
		if replaceable != null:
			replaceable.stop()
			replaceable.stream = null
			director_preemptions += 1
			return _play_original(id, stream_override, committed_reward, origin, cinematic)
	return false

func has_director_event(event_id: StringName) -> bool:
	return not event_id.is_empty() and _director_bank.has(event_id)

func director_profile_for_event(event_id: StringName) -> String:
	if not has_director_event(event_id): return "original"
	if audio_profile == "selected": return str(_selected_profiles.get(event_id, "original"))
	return audio_profile if audio_profile in _director_profiles else "original"

func configure_selected_profiles(profiles: Dictionary) -> bool:
	# Validate the complete proposal before touching playback, the current
	# profile, or an earlier valid selection. No user file is read implicitly.
	if _shutting_down or _director_bank.is_empty(): return false
	var selected: Dictionary = {}
	for key: Variant in profiles:
		if not key is String and not key is StringName: return false
		var event_id := StringName(key)
		var profile: Variant = profiles[key]
		if not has_director_event(event_id) or not profile is String: return false
		if profile not in ["original", "A", "B", "C"]: return false
		if profile != "original":
			if profile not in _director_profiles: return false
			var candidate_id := "%s_%s" % [event_id, str(profile).to_lower()]
			var found := false
			for candidate: Dictionary in _director_bank[event_id].get("candidates", []):
				if str(candidate.get("id", "")) == candidate_id:
					found = true
					break
			if not found: return false
		selected[event_id] = profile
	_clear_profile_playback()
	_selected_profiles = selected
	_selected_configured = true
	return true

func is_director_event_suppressed(event_id: StringName) -> bool:
	return event_id in _director_suppressed

func set_audition_focus(event_id: StringName) -> void:
	# Explicit lab-only isolation. The normal game never calls this method.
	# Both original and candidates isolate the same accepted damage layer.
	_audition_focus = event_id
	_director_suppressed.clear()
	if event_id == &"enemy_hit": _director_suppressed.append(&"enemy_hurt")
	elif event_id == &"enemy_hurt": _director_suppressed.append(&"enemy_hit")

func configure_candidate_bank(manifest_path: String, rules_path: String) -> bool:
	if _shutting_down or not FileAccess.file_exists(manifest_path) or not FileAccess.file_exists(rules_path): return false
	var manifest: Variant = JSON.parse_string(FileAccess.get_file_as_string(manifest_path))
	var rules: Variant = JSON.parse_string(FileAccess.get_file_as_string(rules_path))
	if not manifest is Dictionary or not rules is Dictionary: return false
	var bank: Dictionary = {}
	var profiles: Array[String] = []
	var declared_profiles: Variant = manifest.get("profiles", {"A": "A", "B": "B"})
	if not declared_profiles is Dictionary: return false
	for id: Variant in declared_profiles:
		if str(id) not in ["A", "B", "C"]: return false
		profiles.append(str(id))
	if profiles.is_empty(): return false
	for event: Dictionary in manifest.get("events", []):
		var id := StringName(event.get("id", ""))
		if id.is_empty() or bank.has(id): return false
		bank[id] = event
	if bank.is_empty() or not rules.get("events") is Dictionary: return false
	_clear_profile_playback()
	audio_profile = "original"
	_selected_profiles.clear()
	_selected_configured = false
	_director_bank = bank
	_candidate_revisions.clear()
	_director_profiles = profiles
	_director_rules = rules.events
	_director_variants.clear()
	_director_last.clear()
	return true

func set_audio_profile(profile: String) -> bool:
	if _shutting_down: return false
	if profile == "selected":
		if not _selected_configured: return false
	elif profile != "original" and profile not in _director_profiles: return false
	if profile != "original" and _director_bank.is_empty(): return false
	if profile == audio_profile: return true
	_clear_profile_playback()
	audio_profile = profile
	return true

func _clear_profile_playback() -> void:
	# Profile/bank/selection changes must not retain comparison tails.
	for voice: AudioStreamPlayer in _voices:
		voice.stop()
		voice.stream = null
		_clear_director_metadata(voice)
	_director_last.clear()
	_last.clear()

func director_event_for_cue(id: StringName) -> StringName:
	match id:
		&"shot": return &"shot"
		&"enemy_defeat": return &"enemy_death"
		&"jump", &"land", &"hurt", &"coin", &"heal", &"confirm", &"denied": return id
		&"click": return &"click" if has_director_event(&"click") else &""
		&"note": return &"reward"
	return &""

func play_director_event(event_id: StringName, candidate: String = "", origin: Node = null, sustained: bool = false, committed_reward: bool = false) -> bool:
	if _shutting_down or volume <= 0 or not _director_bank.has(event_id) or is_director_event_suppressed(event_id): return false
	var definition: Dictionary = _director_bank[event_id]
	var selected_profile := candidate if not candidate.is_empty() else director_profile_for_event(event_id)
	if selected_profile == "original":
		var legacy: Variant = definition.get("legacy_cue", "")
		var accepted_reward := committed_reward and event_id in [&"chest_open", &"item_get"]
		return _play_original(StringName(legacy), null, accepted_reward, origin) if legacy is String and not legacy.is_empty() else false
	var candidate_id := "%s_%s" % [event_id, selected_profile.to_lower()] if selected_profile in _director_profiles else selected_profile
	var chosen: Dictionary = {}
	for option: Dictionary in definition.get("candidates", []):
		if str(option.get("id", "")) == candidate_id:
			chosen = option
			break
	if candidate.is_empty() and audio_profile == "selected" and _candidate_revisions.has(event_id):
		chosen = _candidate_revisions[event_id]
		candidate_id = str(chosen.id)
	if chosen.is_empty(): return false
	var rule: Dictionary = _director_rules.get(str(event_id), {})
	var bus := StringName(rule.get("bus", "SFX"))
	var menu_reward := committed_reward and event_id in [&"chest_open", &"item_get"]
	if get_tree().paused and bus != &"UI" and not menu_reward: return false
	var interval := float(rule.get("interval", 0.055))
	if _director_clock - float(_director_last.get(event_id, -100.0)) < interval: return false
	var priority := int(rule.get("priority", 50))
	var event_count := 0
	var selected: AudioStreamPlayer
	var replaceable: AudioStreamPlayer
	var lowest_priority := priority
	for voice: AudioStreamPlayer in _voices:
		if voice.playing:
			if voice.get_meta("director_event", &"") == event_id: event_count += 1
			var voice_priority := int(voice.get_meta("audio_priority", 100))
			if voice_priority < lowest_priority:
				replaceable = voice
				lowest_priority = voice_priority
		elif selected == null: selected = voice
	if event_count >= int(rule.get("max_voices", 2)):
		director_dropped += 1
		return false
	if selected == null:
		selected = replaceable
		if selected != null:
			selected.stop()
			director_preemptions += 1
	if selected == null:
		director_dropped += 1
		return false
	var paths: Array = chosen.get("variants", [chosen.get("path", "")])
	if paths.is_empty(): return false
	var variant := _director_random.randi_range(0, paths.size() - 1)
	var previous := int(_director_variants.get(candidate_id, -1))
	if paths.size() > 1 and variant == previous:
		variant = (variant + _director_random.randi_range(1, paths.size() - 1)) % paths.size()
	var stream := load(str(paths[variant])) as AudioStream
	if stream == null: return false
	_clear_director_metadata(selected)
	selected.stream = stream
	selected.bus = bus
	selected.process_mode = Node.PROCESS_MODE_ALWAYS if bus == &"UI" or menu_reward else Node.PROCESS_MODE_PAUSABLE
	selected.set_meta("cue_id", StringName("director_" + event_id))
	selected.set_meta("director_event", event_id)
	selected.set_meta("director_family", &"motion" if event_id in [&"jump", &"land"] else &"weapon" if event_id in [&"shot", &"enemy_hit", &"shot_pulse", &"shot_shuriken", &"shot_bomb", &"bomb_explode"] else &"event")
	selected.set_meta("director_sustained", sustained)
	if menu_reward: selected.set_meta("committed_reward", true)
	selected.set_meta("audio_priority", priority)
	if is_instance_valid(origin): selected.set_meta("director_origin", weakref(origin))
	var attenuation := float(rule.get("attenuation_db", 8.0))
	selected.set_meta("attenuation", attenuation)
	selected.volume_db = linear_to_db(volume) - attenuation
	selected.play()
	if selected.has_stream_playback(): _playbacks.append(weakref(selected.get_stream_playback()))
	_director_last[event_id] = _director_clock
	_director_variants[candidate_id] = variant
	played[StringName("director_" + event_id)] = int(played.get(StringName("director_" + event_id), 0)) + 1
	director_events.append({"id": event_id, "candidate": candidate_id, "variant": variant, "path": paths[variant], "tick": Engine.get_physics_frames(), "bus": bus, "priority": priority})
	if director_events.size() > 256: director_events.pop_front()
	return true

func stop_director_cues(origin: Node = null, sustained_only: bool = false, preserve_committed_rewards: bool = false) -> void:
	for voice: AudioStreamPlayer in _voices:
		if not voice.has_meta("director_event"): continue
		if preserve_committed_rewards and bool(voice.get_meta("committed_reward", false)): continue
		if sustained_only and not bool(voice.get_meta("director_sustained", false)): continue
		if is_instance_valid(origin):
			if not voice.has_meta("director_origin"): continue
			var owner_ref: Variant = voice.get_meta("director_origin")
			if not owner_ref is WeakRef or (owner_ref as WeakRef).get_ref() != origin: continue
		voice.stop()
		voice.stream = null
		_clear_director_metadata(voice)

func _clear_director_metadata(voice: AudioStreamPlayer) -> void:
	voice.stream_paused=false
	for key: StringName in [&"director_event", &"director_origin", &"director_sustained", &"director_family", &"material_started", &"committed_reward"]:
		if voice.has_meta(key): voice.remove_meta(key)

func stop_director_family(owner_id: int, family: StringName, sustained_only: bool = false) -> void:
	for voice: AudioStreamPlayer in _voices:
		if voice.get_meta("director_family", &"") != family: continue
		if sustained_only and not bool(voice.get_meta("director_sustained", false)): continue
		if not voice.has_meta("director_origin"): continue
		var owner_ref: Variant = voice.get_meta("director_origin")
		if not owner_ref is WeakRef: continue
		var origin := (owner_ref as WeakRef).get_ref() as Node
		if not is_instance_valid(origin) or origin.get_instance_id() != owner_id: continue
		voice.stop()
		voice.stream = null
		_clear_director_metadata(voice)

func shutdown(timeout_msec: int = 1000) -> bool:
	# stop() queues a fade/delete on AudioServer's independent mixing thread.
	# Fixed-FPS hosts can quit before that thread consumes it. Keep only weak
	# references and wait for actual release, with a wall-clock bound.
	_shutting_down = true
	var pending: Array[WeakRef] = _playbacks.duplicate()
	for voice: AudioStreamPlayer in _voices:
		if voice.has_stream_playback(): pending.append(weakref(voice.get_stream_playback()))
		voice.stop()
		voice.stream = null
	_streams.clear()
	var deadline := Time.get_ticks_msec() + timeout_msec
	if is_instance_valid(ambience) and not await ambience.shutdown(timeout_msec): return false
	while pending.any(func(reference: WeakRef) -> bool: return reference.get_ref() != null):
		if Time.get_ticks_msec() >= deadline: return false
		await get_tree().process_frame
	return true

func _exit_tree() -> void:
	clear_ambience()
	for voice: AudioStreamPlayer in _voices:
		voice.stop()
		voice.stream = null
	_streams.clear()
