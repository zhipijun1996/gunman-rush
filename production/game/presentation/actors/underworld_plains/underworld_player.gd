class_name UnderworldPlayer
extends PixelPlainsActor
## Actual generated body keyframes. Body faces accepted locomotion; the existing
## weapon remains independent, using CourierVisual's authoritative muzzle.
const BUILD_PATH := "res://assets/underworld_plains/player_animation/animation_build.json"
const RUN_SHEET := preload("res://assets/underworld_plains/player_animation/run_sheet.png")
const STATES_SHEET := preload("res://assets/underworld_plains/player_animation/states_sheet.png")
var animation_state := "idle"
var frame_index := 0
var facing := 1.0
var _state_age := 0.0
var _landing_remaining := 0.0
var _build: Dictionary = {}
var feedback: DamageFeedbackDefinition = preload("res://game/combat/damage/feedback.tres")
var _damage_flash_remaining := 0.0
var _impact := preload("res://game/presentation/actors/art/player_hurt.gd").new()
var _fatal_impact := false
var _hurt_origin := Vector2.ZERO
var _accepted_hurt_count := 0
var _return_fade_remaining := 0.0
var return_echo_count := 0
var _frames_by_state: Dictionary = {}
var authored_pose := PlayerAuthoredPoses.new()
var _stair_weight := 0.0

func _ready() -> void:
	super._ready()
	_build = JSON.parse_string(FileAccess.get_file_as_string(BUILD_PATH))
	for frame: Dictionary in _build.frames:
		var state: String = frame.state
		if not _frames_by_state.has(state): _frames_by_state[state] = []
		_frames_by_state[state].append(frame)
	controller.landed.connect(_accepted_landing)
	controller.segment_returned.connect(_segment_returned)
	motor.repositioned.connect(_clear_impact)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _accepted_landing() -> void:
	if not _dead: _landing_remaining = .16

func _segment_returned() -> void:
	authored_pose.clear()
	# HP commits before the synchronous segment relocation. Keep an actual old
	# body silhouette in the old world while the safe-spawn body fades in.
	if _hurt_remaining > 0 and not _frames_by_state.is_empty():
		var frame: Dictionary = _frames_by_state["hurt"][0]
		var r: Array = frame.rect
		var echo := DamageReturnEcho.new()
		echo.name = "AcceptedEnvironmentReturnEcho"
		echo.source = STATES_SHEET
		echo.source_rect = Rect2(r[0],r[1],r[2],r[3])
		var factor := UnderworldActors.HUMANOID_HEIGHT/float(_build.standing_body_source_height)
		echo.destination = Rect2(Vector2(-float(_build.anchor[0]),-float(_build.anchor[1]))*factor+Vector2(0,18),Vector2(_build.canvas[0],_build.canvas[1])*factor)
		echo.facing = facing
		echo.duration = feedback.return_transition_seconds
		motor.get_parent().add_child(echo)
		echo.global_position = _hurt_origin
		return_echo_count += 1
		_return_fade_remaining = echo.duration
	_landing_remaining = 0.0
	_state_age = 0.0
	frame_index = 0
	_hurt_origin = motor.global_position

func _health_changed(result: ActorResourceResult) -> void:
	super._health_changed(result)
	if result == null or result.status != ActorResourceResult.Status.APPLIED or result.operation != &"damage" or result.amount_applied >= 0: return
	var camera := get_viewport().get_camera_2d() as WorldCamera
	_impact.quiet = PixelVfx.reduced(self) or (camera != null and camera.reduced_effects)
	_hurt_origin = motor.global_position
	_fatal_impact = result.snapshot.terminal
	if _fatal_impact:
		_damage_flash_remaining = 0.0
		animation_state = "death"
		_state_age = 0.0
		frame_index = 0
		return
	_hurt_remaining = feedback.hurt_seconds
	animation_state = "hurt"
	_state_age = 0.0
	frame_index = 0
	_damage_flash_remaining = feedback.flash_seconds
	_accepted_hurt_count += 1

func _clear_impact() -> void:
	_damage_flash_remaining = 0
	_fatal_impact = false
	queue_redraw()

func _notification(what: int) -> void:
	# The accepted terrain-return sequence explicitly keeps its body running.
	if what == NOTIFICATION_APPLICATION_PAUSED or (what == NOTIFICATION_PAUSED and process_mode != PROCESS_MODE_ALWAYS):
		_clear_impact()

func _draw_impact() -> void:
	if _dead:
		if _fatal_impact:
			_impact.draw(self, to_local(_hurt_origin), _death_age / feedback.death_body_seconds, true)
	elif _damage_flash_remaining > 0:
		_impact.draw(self, to_local(_hurt_origin), 1.0 - _damage_flash_remaining / feedback.flash_seconds, false)

func _process(delta: float) -> void:
	super._process(delta)
	if _damage_flash_remaining > 0:
		_damage_flash_remaining = maxf(0, _damage_flash_remaining - delta / maxf(Engine.time_scale, .001))
	if _fatal_impact and (not _dead or _death_age >= feedback.death_body_seconds):
		_fatal_impact = false
	_return_fade_remaining = maxf(0, _return_fade_remaining-delta)
	modulate = Color.WHITE
	if _return_fade_remaining > 0: modulate.a *= lerpf(.25,1.0,1-_return_fade_remaining/feedback.return_transition_seconds)
	if _build.is_empty(): return
	_landing_remaining = maxf(0.0, _landing_remaining-delta)
	# normal_velocity is the Motor's accepted locomotion channel; recoil and aim
	# cannot make an A-held body look right. At rest retain the last move facing.
	if not _dead:
		if absf(motor.normal_velocity.x)>5.0:
			facing = signf(motor.normal_velocity.x)
		elif controller.active and absf(controller.router.sample_axes())>.1:
			facing = signf(controller.router.sample_axes())
	var stair := motor.stair_support
	if is_instance_valid(stair) and motor.grounded_contact() and not _dead and _hurt_remaining <= 0.0:
		var hip_height: float = stair.weight_height(motor.global_position.x)
		_stair_weight = clampf(hip_height - (motor.global_position.y + 18.0), -10.0, 12.0)
	else:
		_stair_weight = 0.0
	position.y = _stair_weight
	var next := _select_state()
	if next != animation_state:
		animation_state = next
		_state_age = 0.0
	else:
		_state_age += delta
	var clip: Dictionary = _build.animations[animation_state]
	var count: int = _frames_by_state[animation_state].size()
	var fps := float(clip.fps)
	if animation_state == "run":
		# One full authored gait follows travelled locomotion at ordinary speeds.
		fps = clampf(absf(motor.normal_velocity.x) / 96.0 * count, 10.0, 24.0)
	var wanted := int(_state_age*fps)
	frame_index = posmod(wanted,count) if bool(clip.loop) else mini(wanted,count-1)
	authored_pose.advance(delta,self)

func _select_state() -> String:
	if _dead: return "death"
	if _hurt_remaining>0.0: return "hurt"
	if not motor.is_on_floor(): return "rise" if motor.velocity.y < -10.0 else "fall"
	if _landing_remaining>0.0 and absf(motor.normal_velocity.x)<50.0: return "land"
	if absf(motor.normal_velocity.x)>10.0: return "run"
	return "idle"

func animation_receipt() -> Dictionary:
	# Read-only real renderer state for captures; no test-only state injection.
	var frame: Dictionary = _frames_by_state[animation_state][frame_index] if _frames_by_state.has(animation_state) else {}
	return {"state":animation_state,"frame_index":frame_index,"facing":facing,
		"source_atlas":frame.get("atlas",""),"source_rect":frame.get("rect",[]),
		"source_pixel_sha256":frame.get("pixel_sha256",""),"state_age":_state_age,
		"body_height_wu":UnderworldActors.HUMANOID_HEIGHT,
		"muzzle_world":(motor.get_node("CourierVisual") as CourierVisual).visible_muzzle_position(),
		"motor_position":motor.position,"normal_velocity":motor.normal_velocity,
		"aim":controller.router.aim_direction,"router_epoch":controller.router.epoch,
		"hurt_remaining":_hurt_remaining,"flash_remaining":_damage_flash_remaining,"accepted_hurt_count":_accepted_hurt_count,
		"return_fade_remaining":_return_fade_remaining,"return_echo_count":return_echo_count,
		"damage_remaining":motor.damage_remaining,"damage_velocity":motor.damage_velocity,
		"dead":_dead,"generated_body_keyframes":int(_build.get("generated_keyframes",0))}

func draw_aim_afterimage(canvas_item: Node2D, point: Vector2) -> void:
	if _build.is_empty() or not _frames_by_state.has(animation_state): return
	var frame: Dictionary = _frames_by_state[animation_state][frame_index]
	var coords: Array = frame.rect
	var rect := Rect2(coords[0],coords[1],coords[2],coords[3])
	var canvas: Array = _build.canvas
	var pivot: Array = _build.anchor
	var scale_factor := UnderworldActors.HUMANOID_HEIGHT / float(_build.standing_body_source_height)
	var target := Rect2(Vector2(-float(pivot[0]),-float(pivot[1]))*scale_factor+Vector2(0,18),Vector2(canvas[0],canvas[1])*scale_factor)
	canvas_item.draw_set_transform(point,0,Vector2(facing,1.0))
	canvas_item.draw_texture_rect_region(RUN_SHEET if frame.atlas=="run_sheet.png" else STATES_SHEET,target,rect,Color(.68,.85,.98,.42))
	canvas_item.draw_set_transform(Vector2.ZERO)

## On the stairs the torso moves between the real tread centres. Each
## lower leg takes its share of the difference between this height and the
## tread below its sole. All poses reuse the original opaque atlas pixels.
func draw_body_frame(atlas: Texture2D, target: Rect2, source: Rect2) -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0))
	var flight := motor.stair_support
	if not is_instance_valid(flight) or not motor.grounded_contact() or animation_state not in ["idle", "run"]:
		var tint := Color.WHITE
		if animation_state == "hurt" and _damage_flash_remaining > 0 and not _impact.quiet:
			# One flush on the fabric, never on the gun, guide or terrain.
			tint = Color(1.65,.43,.41).lerp(Color.WHITE, smoothstep(.02,.24,feedback.flash_seconds-_damage_flash_remaining))
		draw_texture_rect_region(atlas, target, source, tint)
	else:
		# The top half of the native cell, including coat, stays rigid. Only
		# the original trouser/boot pixels below the knees change reach.
		var knee := 5.0
		var upper := Rect2(target.position, Vector2(target.size.x, knee - target.position.y))
		var upper_source := Rect2(source.position, Vector2(source.size.x, source.size.y * upper.size.y / target.size.y))
		draw_texture_rect_region(atlas, upper, upper_source)
		var points := [target.position.x, -9.0, 0.0, 9.0, target.end.x]
		var previous_drop := 0.0
		for i in points.size():
			var at: float = points[i]
			var sample_x := motor.global_position.x + facing * clampf(at, -9.0, 9.0)
			var sole: float = flight.surface_at(sample_x)
			var drop := clampf(sole - global_position.y - 18.0, -5.0, 5.0)
			if i > 0:
				var left: float = points[i-1]
				var u0 := (source.position.x + source.size.x*(left-target.position.x)/target.size.x)/atlas.get_width()
				var u1 := (source.position.x + source.size.x*(at-target.position.x)/target.size.x)/atlas.get_width()
				var v0 := upper_source.end.y / atlas.get_height()
				var v1 := source.end.y / atlas.get_height()
				var quad := PackedVector2Array([Vector2(left,knee), Vector2(at,knee), Vector2(at,target.end.y+drop), Vector2(left,target.end.y+previous_drop)])
				draw_colored_polygon(quad, Color.WHITE, PackedVector2Array([Vector2(u0,v0),Vector2(u1,v0),Vector2(u1,v1),Vector2(u0,v1)]), atlas)
			previous_drop = drop
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	if _build.is_empty() or not _frames_by_state.has(animation_state): return
	_draw_impact()
	var frame: Dictionary = _frames_by_state[animation_state][frame_index]
	var coords: Array = frame.rect
	var rect := Rect2(coords[0],coords[1],coords[2],coords[3])
	var canvas: Array = _build.canvas
	var pivot: Array = _build.anchor
	var scale_factor := UnderworldActors.HUMANOID_HEIGHT / float(_build.standing_body_source_height)
	var target := Rect2(Vector2(-float(pivot[0]),-float(pivot[1]))*scale_factor+Vector2(0,18),Vector2(canvas[0],canvas[1])*scale_factor)
	if authored_pose.frame >= 0 and not authored_pose.uses_existing_idle():
		authored_pose.draw(self)
	else:
		draw_body_frame(RUN_SHEET if frame.atlas=="run_sheet.png" else STATES_SHEET, target, rect)
	if _dead or authored_pose.resting: return
	if not controller.shoot_ability.enabled:return
	var anchor := motor.get_node("CourierVisual") as CourierVisual
	var muzzle := to_local(anchor.visible_muzzle_position())
	var aim := controller.router.aim_direction.normalized()
	if aim.is_zero_approx(): aim=anchor.aim_direction
	var hand := Vector2(facing*4,-1)
	draw_line(hand,muzzle,Color("101816"),4.0,false)
	draw_line(hand+aim*8-Vector2(0,2),muzzle-Vector2(0,2),Color("9b7740"),2.0,false)
	if _flash>0: PixelVfx.glint(self,muzzle+aim*3,2,Color("ead8a3"),minf(1,_flash*16))

	# Formal regions deliberately hide PlayerFeedback's legacy particle canvas.
	# Keep the accepted grapple/guide on this actual visible body, with the
	# same world-space hand used by its weapon arm. No traversal state writes.
	PlayerFeedback.draw_grapple(self, controller, to_global(hand))
