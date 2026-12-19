extends Node2D
## All effects belong to the current room. The session owns the player and camera.
var vista := preload("vista.gd").new()
var stage := preload("stage.gd").new()
var light := preload("light.gd").new()
var wind := preload("wind.gd").new()
var room
var _geometry: Dictionary
var _jumped := false
var _last_floor := true
var _previous_velocity := Vector2.ZERO
var _body: UnderworldPlayer
var _original_tint := Color.WHITE

func attach(host: Node2D) -> void:
	name = "MorningTide"
	room = host
	if not get_parent(): host.add_child(self)
	# Preserve the formal actor and projectile z order around body z = 0.
	z_index = -15
	stage.z_index = 5
	light.z_index = 11
	wind.z_index = 18
	add_child(vista)
	add_child(stage)
	add_child(light)
	add_child(wind)
	process_physics_priority = 1260 # after WorldCamera
	room.actor.jump_ability.accepted_jump.connect(_on_jump)
	room.ferry.gift_granted.connect(stage.offer_gift)
	var entities: Dictionary = host.session.active_document.entities
	_geometry = room.layout.duplicate()
	_geometry.lips = [entities.west_lip.properties.points, entities.east_lip.properties.points]
	_geometry.bearer = entities.landing_bearer.properties.rect
	_geometry.cap = entities.landing_cap.properties.rect
	_geometry.crown = [entities.crown_west.properties.rect, entities.crown_east.properties.rect]
	_present()

func _on_jump(_kind: StringName, _serial: int, _at: Vector2) -> void:
	_jumped = true

func _bell(side: String) -> Dictionary:
	var item: Dictionary = room.mechanism.bells[side]
	return {"state":item.state, "age":item.age, "wave":item.wave,
		"hoist":clampf(item.hoist / room.mechanism.HOIST,0,1)}

func _physics_process(_delta: float) -> void:
	_present()

func _present() -> void:
	var player: PlayerMotor = room.player
	var camera: Camera2D = room.camera
	var center := camera.global_position + camera.offset
	var size := get_viewport_rect().size / camera.zoom
	var grounded := player.is_on_floor()
	var ferry = room.ferry
	var tick: int = room.tick
	var state := {
		"tick":tick, "time":tick/60.0, "center":center, "atlas":room.atlas,
		"view":Rect2(center-size*.5,size),
		"hero":player.global_position, "velocity":player.velocity, "floor":grounded,
		"L":_bell("L"), "R":_bell("R"), "bridge":room.mechanism.bridge_state,
		"shortcut":room.mechanism.shortcut_open, "latch":room.latch_open,
		"active":room.session.lifetime.active and room.actor.active, "flight":ferry.FLIGHT,
		"windup":clampf(ferry.offer_age/ferry.WINDUP,0,1), "beak":ferry.beak(),
		"phase":ferry.phase, "age":ferry.age, "deck":ferry.deck, "nest":ferry.nest, "saved":ferry.saved,
		"jump":_jumped, "recoil":player.recoil_burst_remaining>0,
		"landed":grounded and not _last_floor, "prev_v":_previous_velocity,
	}
	_previous_velocity = player.velocity
	_last_floor = grounded
	_jumped = false
	var tint := light.sample(_geometry,state)
	var body := PlayerPresentationRuntime.current_body(player)
	if body:
		if body != _body:
			_body = body
			_original_tint = body.self_modulate
		body.self_modulate = _original_tint * tint
	wind.advance(_geometry,state)
	vista.present(state)
	stage.present(_geometry,state)
	light.present(state)
	wind.present(state)

func _exit_tree() -> void:
	if is_instance_valid(_body):
		_body.self_modulate = _original_tint
