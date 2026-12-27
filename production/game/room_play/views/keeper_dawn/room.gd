extends Node2D
## P22, over the sails. The motor, attack shapes and hit sample are native.
const HideArt = preload("skin.gd")
const Mantle = preload("mantle.gd")
const Weather = preload("../crest_dawn/weather.gd")
const Signals = preload("signals.gd")
const Thorns = preload("thorns.gd")
const Bed = preload("res://game/bosses/windkeeper/windcourt_floor.gd")
static var shine: Texture2D
var _boss: WindkeeperPressureEncounter
var _native: WindkeeperPressurePresentation
var _fight: WorldRoomEncounter
var _player: Node2D
var _weather: Weather
var _curl: PlainsWindField
var _body := HideArt.new()
var _rear := Mantle.new()
var _rotor := Mantle.new()
var _face := Mantle.new()
var _floor: Bed
var _thorns := Thorns.new()
var _pressure := Signals.new()
var _sparks := Signals.new()
var _age := 0.
var _gone := 0.

func _plane(art: Node2D, depth: int) -> void:
	art.z_as_relative = false
	art.z_index = depth
	add_child(art)

func bind_court(s: OrdinaryRoomSession, fight: WorldRoomEncounter, boss: WindkeeperPressureEncounter, native: WindkeeperPressurePresentation, bed: Bed) -> void:
	_boss = boss
	_floor = bed
	_native = native
	for layer in native.get_children():
		if layer is PlainsWindField: _curl = layer
	_player = s.player
	_weather = s.room.get_node("PlayScenery").weather
	_fight = fight
	if not shine:
		var light := preload("res://rooms/plains/p06/visual/light.gd").new()
		shine = light._map(1)
		light.free()
	_rear.layer = Mantle.Layer.REAR
	_face.layer = Mantle.Layer.FACE
	_rotor.layer = Mantle.Layer.ROTOR
	_plane(_pressure,-6)
	_pressure.follow(boss,true,shine)
	_plane(_rear,-6)
	add_child(_body)
	_plane(_rotor,-2)
	_plane(_face,-1)
	_body.cut_from(native.body,_rotor)
	_plane(_thorns,-1)
	_plane(_sparks,-1)
	_sparks.follow(boss,false,shine)
	visibility_changed.connect(_refresh)
	_refresh()

func _refresh() -> void:
	var live := is_visible_in_tree() and _gone < 1.
	set_process(live)
	if is_instance_valid(_curl): _curl.self_modulate.a = .22 if live else 1.
	if live:
		if not RenderingServer.frame_pre_draw.is_connected(_body.fit):
			RenderingServer.frame_pre_draw.connect(_body.fit)
		_present()
	elif RenderingServer.frame_pre_draw.is_connected(_body.fit):
		RenderingServer.frame_pre_draw.disconnect(_body.fit)

func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_body.fit):
		RenderingServer.frame_pre_draw.disconnect(_body.fit)

func _physics_process(delta: float) -> void:
	_age += delta
	if _fight.arena.cleared:
		_gone = minf(1.,_gone+delta*1.5)
		modulate.a = 1.-smoothstep(0.,1.,_gone)
		if _gone >= 1.:
			_refresh()
			set_physics_process(false)

func _process(_delta: float) -> void:
	if not get_tree().paused: _present()

func _present() -> void:
	var pose := _boss.rig_pose()
	var wind := _weather.sample(global_position-_weather.origin)
	var flash := _native.hit_template.sample.flash_strength()
	var wake := 1.-_fight.arena.drop_warning/_fight.arena.warning_seconds if _fight.arena.started else 0.
	var recover := sin(PI*float(pose.progress)) if pose.mode == &"recover" else 0.
	var rest := smoothstep(.04,1.45,pose.death_age)
	var deploy := float(pose.progress) if pose.phase == 2 and pose.mode == &"phase_transition" else 1.
	var storm := smoothstep(.0,.9,_boss._state_age) if _boss.mode == &"phase_transition" else 1.
	if pose.phase < 3: storm = 0.
	_rotor.visible = pose.phase >= 2 and deploy > .46
	var force := sin(PI*float(pose.progress)) if pose.mode == &"gust" else 0.
	var drift := clampf(_boss.motor.velocity.x/360.,-1,1)
	var up := clampf(_boss.motor.velocity.y/360.,-1,1)
	var cloth := Vector4(_age,-(wind*10.+drift*8.)*float(pose.direction),
		-wind*7.-up*14.-force*16.-float(pose.sail_open)*5.+rest*18.,pose.sail_tension)
	_body.dress(_player.global_position,flash,recover,storm,rest,cloth,smoothstep(.08,.46,deploy))
	var slab: Rect2 = pose.get("support_rect",Rect2(0,_fight.boss.bounds.end.y,_fight.boss.bounds.size.x,0))
	slab.position = to_local(slab.position)
	_rear.deck = slab
	_thorns.present(_floor)
	_pressure.present(pose)
	_sparks.present(pose)
	for art: Mantle in [_rear,_face,_rotor]:
		if not art.visible: continue
		if art == _rotor and not art.pose.is_empty() and art.unfurl == deploy and art.force == force and art.rest == rest and art.storm == storm:
			continue # The spindle keeps turning, only the batten geometry is cached.
		art.modulate = Color.WHITE.lerp(Color(.39,.57,.63),rest*.88) if art==_rear else Color.WHITE
		art.halo = shine
		art.pose = pose
		art.age = _age
		art.wind = wind
		art.force = force
		art.wake = wake
		art.player = to_local(_player.global_position)
		art.recovery = recover
		art.rest = rest
		art.unfurl = deploy
		art.storm = storm
		art.queue_redraw()
