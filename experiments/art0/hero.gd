extends Node2D
## Neutral marker, drawn after the production controller has resolved actions.
const AMBER := Color("ffd458")
const INK := Color("151b22")
const HOOK := Color("b8cbdd")
const LOOT := Color("70e5cb")
var actor: PlayerController
var face := 1.0
var stride := 0.0
var flash := 0.0
var pickup := 0.0
var last := Vector2.RIGHT

func setup(controller: PlayerController) -> void:
	actor = controller
	actor.shoot_ability.shot_fired.connect(_fired)

func reset(port: int) -> void:
	face = -1.0 if port in [1,2] else 1.0
	stride = 0
	flash = 0
	pickup = 0
	queue_redraw()

func _fired(direction: Vector2,_id: int) -> void:
	flash = 0.15
	last = direction
	for bolt in actor.shoot_ability.get_projectiles():
		bolt.hide()

func advance(delta: float) -> void:
	flash = maxf(0,flash-delta)
	pickup = maxf(0,pickup-delta)
	var motion := actor.motor.normal_velocity.x
	if absf(motion)>1.0:
		face = signf(motion)
		stride += absf(motion)*delta*0.09
	queue_redraw()

func _draw() -> void:
	var aim := actor.router.aim_direction
	var rest := not actor.router.aim_engaged and flash <= 0
	if rest or aim.is_zero_approx(): aim = Vector2(face,0)
	if flash > 0: aim = last
	var side := face if is_zero_approx(aim.x) else signf(aim.x)
	var step := sin(stride)*3 if actor.motor.grounded_contact() else 2.0
	if absf(actor.motor.normal_velocity.x)<1.0: step = 0
	_signals(aim)
	for sign_x in [-1,1]:
		var foot := Vector2(sign_x*(6+step),15-maxf(0,step*sign_x))
		draw_line(Vector2(sign_x*4,4),foot,INK,9)
		draw_line(Vector2(sign_x*4,4),foot,AMBER,6)
		draw_rect(Rect2(foot-Vector2(3,1),Vector2(7,4)),AMBER)
	draw_rect(Rect2(-12,-18,24,28),INK)
	draw_rect(Rect2(-10,-16,20,24),AMBER)
	draw_rect(Rect2(0 if side>0 else -11,-12,11,6),INK)
	draw_rect(Rect2(5 if side>0 else -8,-11,3,3),Color.WHITE)
	draw_line(Vector2.ZERO,aim*16,INK,7)
	draw_line(Vector2.ZERO,aim*16,Color.WHITE if actor.action_resources.shot_charges else HOOK.darkened(.5),4)

func _signals(aim: Vector2) -> void:
	var traversal := actor.traversal
	var origin := Vector2(0,-6)
	if String(traversal.state).begins_with("hook_"):
		var tip := to_local(traversal.hook_tip)
		draw_line(origin,tip,INK,5,true)
		draw_line(origin,tip,HOOK,2,true)
		draw_circle(tip,4,AMBER)
	if traversal.guide_active and actor.router.aim_mode == &"grapple":
		var goal := to_local(traversal.guide_point)
		var tint := LOOT if traversal.guide_target_valid else HOOK
		draw_dashed_line(origin,goal,tint,2,5)
		draw_circle(goal,7,tint,false,2,true)
	elif actor.router.aim_engaged:
		draw_dashed_line(aim*19,aim*95,Color.WHITE,1.5,6)
		if actor.action_resources.shot_charges > 0:
			var push := PlayerMotor.ground_shot_motion(-aim,actor.motor.grounded_contact())
			if push.length() > .1:
				var tip := push.normalized()*46.0
				var wing := tip.orthogonal().normalized()*6
				draw_line(tip*0.4,tip,AMBER,2,true)
				draw_polyline(PackedVector2Array([tip*.8+wing,tip,tip*.8-wing]),AMBER,3,true)
	if flash > 0:
		draw_line(aim*18,aim*62,Color(AMBER,flash/.15),4,true)
	for bolt in actor.shoot_ability.get_projectiles():
		var point := to_local(bolt.global_position)
		draw_line(point-bolt.direction*13,point,AMBER,3,true)
		draw_circle(point,3,Color.WHITE)
	if pickup > 0:
		var t := pickup / .5
		draw_circle(Vector2.ZERO,48-t*36,Color(LOOT,t),false,3,true)
		for i in 8:
			var ray := Vector2.from_angle(i*PI*.25)
			draw_line(ray*(58-t*44),ray*(66-t*44),Color(LOOT,t),2,true)
