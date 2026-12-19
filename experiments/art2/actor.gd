extends Node2D
## Mount the ordinary-room avatar on the existing Space2 Motor, in world space.
const BODY_Z := 15
var body: PlayerMotionCandidateVisual
var motor: PlayerMotor
var controller: PlayerController
var feedback: PlayerWeaponFeelV2
var marker: Node2D

func install(room: Node2D) -> void:
	motor = room.player
	controller = room.actor
	marker = room.hero
	# Keep the simulation, camera, collision tree and relative transforms intact.
	room.show()
	room.self_modulate.a = 0.0
	for item in room.get_children():
		if item is CanvasItem and item != motor and item != room.camera:
			item.hide()
		elif item is CanvasLayer:
			item.hide()
	marker.hide()
	# The old marker also hides every real projectile from its shot callback.
	controller.shoot_ability.shot_fired.disconnect(Callable(marker, "_fired"))
	motor.get_node("CourierVisual").hide()
	motor.get_node("PlayerVisualAdapter").process_mode = Node.PROCESS_MODE_DISABLED
	motor.get_node("PlayerFeedback").hide()

	# Follow ordinary_room_session.gd. attach() requires the scoped audio service.
	room.add_child(PlayerWeaponFeelAudioV2.new())
	body = PlayerPresentationRuntime.make_body(motor, controller, "PlayerBody") as PlayerMotionCandidateVisual
	motor.add_child(body)
	PlayerPresentationRuntime.attach(motor)
	feedback = motor.get_node("WeaponFeel") as PlayerWeaponFeelV2
	body.z_index = BODY_Z
	feedback.z_index = BODY_Z + 1
	var guide := PlayerAimGuide.new()
	guide.controller = controller
	guide.z_index = BODY_Z + 1
	motor.add_child(guide)
	controller.shoot_ability.shot_fired.connect(_raise_trail)

func _raise_trail(_aim: Vector2, serial: int) -> void:
	for leaf in feedback.leaves:
		if is_instance_valid(leaf) and leaf.projectile.shot_id == serial:
			leaf.projectile.z_index = BODY_Z + 1

func present(_g: Dictionary, s: Dictionary) -> void:
	body.self_modulate = s.hero_light

## Call after frame_post_draw. displayed_* includes the real distance-based gait,
## authored poses and heavy-landing frame chosen by the production _draw().
func evidence() -> Dictionary:
	var receipt := body.candidate_receipt()
	var base := body.animation_receipt()
	var anchor := motor.get_node("CourierVisual") as CourierVisual
	var tint := body.self_modulate
	var fx: Array[StringName] = []
	for effect in feedback.effects:
		fx.append(effect.kind)
	return {
		"state":receipt.state, "frame":receipt.frame, "facing":int(body.facing),
		"base_state":base.state, "action":String(controller.traversal.state),
		"motor":[motor.global_position.x, motor.global_position.y], "normal_x":motor.normal_velocity.x,
		"foot_world":[receipt.foot_world.x, receipt.foot_world.y],
		"muzzle_world":[receipt.muzzle.x, receipt.muzzle.y],
		"aim":[anchor.aim_direction.x,anchor.aim_direction.y], "grounded":motor.is_on_floor(),
		"gait_distance":receipt.gait_distance, "jumps":receipt.accepted_jumps,
		"lands":receipt.accepted_lands, "heavy_lands":body.heavy_land_count,
		"dust":receipt.dust_count, "effects":fx.size(), "effect_kinds":fx,
		"recoil":motor.recoil_velocity.length_squared() > 0.0,
		"height":base.body_height_wu, "tint":tint.to_html(), "rgb":[tint.r,tint.g,tint.b],
		"visible":body.is_visible_in_tree(), "marker_visible":marker.is_visible_in_tree(),
		"renderer":body.get_script().resource_path,
		"formal":receipt.enabled and PlayerPresentationRuntime.current_body(motor) == body
			and motor.get_node("MotionFeel").visual == body and feedback.renderer.catch_visual == body,
	}
