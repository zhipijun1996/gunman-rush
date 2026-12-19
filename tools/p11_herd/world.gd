extends FixedWorldRoom
# Use the formal room's projectile field scope, with no document assembly.
class WingField extends ProjectileGrate:
	func _ready(): pass
	func _draw(): pass

class EndOfStep extends Node:
	func _physics_process(_dt):
		get_parent().finish()

var tick := -1
var delta := 1.0 / 60.0
var port: int
var exit_port := 0
const Wallet = preload("res://wallet.gd")
var wallet: Wallet
var hp: int:
	get: return int(ctrl.actor_resources.health.current)
var args: Dictionary
var events: Array = []
var log_extra := {}
var camera: Vector2
var player: PlayerMotor
var ctrl: PlayerController
var level
var scene
var beasts
var film
var damage := FrameDamagePolicy.new()
var _modules := []
var _replay := false
var _steps := {}
var _lead := 0.0
var _height := 0.0
var _pan := false

func _ready():
	process_physics_priority = -500

func setup(entry, session, options, route, replay):
	port = entry
	wallet = session
	args = options
	_replay = replay
	_pan = args.get("pan","0") == "1"
	for row in route.get("inputs",[]):
		_steps[int(row[0])] = row
	if args.get("gameaudio","0" if DisplayServer.get_name() == "headless" else "1") == "1":
		add_child(PlayerWeaponFeelAudioV2.new())
	player = load("res://game/player/player.tscn").instantiate()
	if _replay:
		for adapter in ["KeyboardMouseAdapter","GamepadAdapter"]:
			player.get_node(adapter).free()
	player.z_index = 5
	player.position = Vector2(3352,750) if port == 2 else Vector2(48,500)
	add_child(player)
	ctrl = player.get_node("Controller")
	ctrl.enable_shot_energy()
	player.get_node("CourierVisual").hide()
	player.get_node("PlayerVisualAdapter").process_mode = Node.PROCESS_MODE_DISABLED
	player.add_child(PlayerPresentationRuntime.make_body(player,ctrl,"PlayerBody"))
	PlayerPresentationRuntime.attach(player)
	var guide := PlayerAimGuide.new()
	guide.controller = ctrl
	player.add_child(guide)
	assert(ctrl.shoot_ability.weapon.id == &"pulse_gun" and ctrl.shoot_ability.weapon.rounds == 1)
	assert(player.get_node("CollisionShape2D").shape.size == Vector2(24,36))
	assert(player.tuning.max_jumps == 1 and player.tuning.max_air_shots == 1)
	assert(not ctrl.traversal.wall_enabled and not ctrl.traversal.hook_enabled)
	damage.lifetime = DemoLifetime.new()
	add_child(damage)
	damage.register_player_controller(ctrl)
	damage.register_target(&"courier",ctrl.actor_resources.health,true)
	damage.player_fatal.connect(ctrl.die)
	damage.batch_resolved.connect(_resolved)
	ctrl.jump_ability.jumped.connect(func(): event("jump",player.position))
	ctrl.landed.connect(func(): event("land",player.position))
	ctrl.shoot_ability.shot_fired.connect(func(d, id): event("shot",ctrl.shoot_ability.last_muzzle,{"dx":d.x,"dy":d.y,"id":id}))
	ctrl.shoot_ability.shot_rejected.connect(func(why): event("reject", player.position, {"why":why}))
	ctrl.shoot_ability.projectile_impacted.connect(func(p,d): event("impact",p,{"dx":d.x,"dy":d.y}))
	_lead = -85.0 if port == 2 else 85.0
	_height = player.position.y
	camera = Vector2(3000 if port == 2 else 400,_height-46)
	_follow()
	for key in ["level","beasts","scene","film"]:
		var path := "res://%s.gd" % key
		if not FileAccess.file_exists(path): continue
		var script = load(path)
		if not script or not script.can_instantiate():
			get_tree().quit(1)
			return
		var child = script.new()
		set(key,child)
		child.name = key
		if key == "beasts": child.z_index = 2
		if key == "scene": child.z_index = -10
		add_child(child)
		child.setup(self)
		_modules.append(child)
	if not _pan and DisplayServer.get_name() != "headless":
		var layer := CanvasLayer.new()
		layer.layer = 2
		add_child(layer)
		var hud = preload("res://hud.gd").new()
		hud.room = self
		layer.add_child(hud)
	var end = EndOfStep.new()
	end.process_physics_priority = 500
	add_child(end)

func passthrough(platform: StaticBody2D):
	var field = WingField.new()
	field.body = platform
	platform.add_child(field)

func _physics_process(dt):
	delta = dt
	tick += 1
	events.clear()
	if exit_port or hp <= 0: return
	if tick == 0: event("enter",player.position,{"port":port})
	if _steps.has(tick):
		var row: Array = _steps[tick]
		ctrl.router.set_move_axis(float(row[1]))
		ctrl.router.set_jump_held(&"keyboard_mouse",row.size()>2 and bool(row[2]))
		var aim := Vector2(row[3],row[4]).normalized() if row.size()>4 else Vector2.ZERO
		ctrl.router.set_aim(&"keyboard_mouse",aim)
		if not aim.is_zero_approx(): ctrl.router.primary_release(aim)
	for child in _modules:
		if child.has_method("before"): child.before()

func finish():
	if not exit_port and hp > 0:
		_follow()
		for child in _modules:
			if child != film and child.has_method("after"): child.after()
		damage.resolve_batch()
		var p := player.position
		if hp > 0:
			if p.x <= 0 and p.y >= 300 and p.y <= 700: exit_port = 1
			if p.x >= 3400 and p.y >= 550 and p.y <= 950: exit_port = 2
			if exit_port:
				ctrl.active = false
				ctrl.air_focus_ability.stop()
				event("exit",p,{"port":exit_port})
	if film and film.has_method("after"): film.after()
	get_tree().complete_tick()

func _follow():
	if _pan:
		camera = Vector2(1700,587.5)
		get_viewport().canvas_transform = Transform2D.IDENTITY
		return
	# Smooth velocity lead, anchor short jumps to the takeoff surface and
	# follow drops before the player reaches the bottom of the viewport.
	var p := player.position
	var axis := ctrl.router.sample_axes()
	if absf(axis) > 0.1:
		_lead = lerpf(_lead,axis*98,1-exp(-5*delta))
	if player.is_on_floor(): _height = p.y
	_height = clampf(_height,p.y-55,p.y+100)
	var y := lerpf(_height,p.y,.49)-46.0
	y += clampf(player.normal_velocity.y/800,0,1) * 59
	var aim := Vector2(clampf(p.x+_lead,400,3000),clampf(y,225,950))
	camera.x = lerpf(camera.x,aim.x,1-exp(-9*delta))
	camera.y = lerpf(camera.y,aim.y,1-exp(-9*delta))
	get_viewport().canvas_transform = Transform2D(0,Vector2(400,225)-camera)

func hurt(kind: String, source: Vector2) -> bool:
	if not ctrl.active: return false
	var request := DamageRequest.new()
	request.token = damage.lifetime.token()
	request.actor_epoch = damage.lifetime.actor_epoch
	request.health_epoch = ctrl.actor_resources.health.epoch
	request.physics_tick = tick
	request.event_id = StringName("%s/%d" % [kind,tick])
	request.source_id = StringName(kind)
	request.target_id = &"courier"
	request.contact = true
	request.hit_direction = source.direction_to(player.position)
	return damage.submit(request)

func _resolved(results):
	for result in results:
		if result.hp_lost > 0:
			event("hurt",player.position,{"kind":result.request.source_id,"hp":hp})
		if result.lethal:
			event("death",player.position)

func collect():
	if wallet.claimed or not ctrl.active or hp <= 0 or beasts.cargo != "rack": return
	if not level.touching_coin() or not wallet.collect(): return
	var at: Vector2 = level.RACK
	beasts.cargo = "claimed"
	player.get_node("PlayerFeedback").reward_received(at)
	GameAudio.cue(player,&"coin")
	event("coin",at,{"id":wallet.unit.id,"amount":wallet.unit.amount,"gold":wallet.gold})

func event(kind: String, at: Vector2, data: Dictionary = {}):
	events.append({"tick":tick,"kind":kind,"x":at.x,"y":at.y,"data":data})
	if film and film.has_method("cue"): film.cue(kind,at,data)

func snapshot():
	var p := player.position
	var v := player.get_real_velocity()
	return {"tick":tick,"x":p.x,"y":p.y,"feet":p.y+18,"vx":v.x,"vy":v.y,
		"floor":player.is_on_floor(),"cx":camera.x,"cy":camera.y,"hp":hp,
		"coin_claimed":wallet.claimed,"gold":wallet.gold,"exit":exit_port,"events":events,"extra":log_extra,
		"axis":ctrl.router.axis,"shots":ctrl.action_resources.shot_charges,
		"jumps":ctrl.jump_ability.used_jumps,"burst":player.recoil_burst_remaining}

func _input(input):
	if _replay or not input is InputEventKey or not input.pressed or input.echo: return
	match input.keycode:
		KEY_ESCAPE: get_tree().quit()
		KEY_R: get_tree().retry(port)
		KEY_1: get_tree().retry(1)
		KEY_2: get_tree().retry(2)
		KEY_ENTER:
			if exit_port or hp <= 0: get_tree().retry(exit_port if exit_port else port)
