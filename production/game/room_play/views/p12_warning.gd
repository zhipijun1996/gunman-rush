extends Node2D
## Project each locked seed onto the near edge of the live camera. No aiming,
## damage or input here. An interrupted warning leaves no queued indicator.
var sentry: EnemyActor
var rays: Array[Vector2] = []
var points: Array[Vector2] = []
var angles := FanSentryAttackStrategy.new().projectile_angles()
var sweep := PhysicsShapeQueryParameters2D.new()
var load_fraction := 0.0

func setup(room: FixedWorldRoom, player: PlayerMotor, _controller: PlayerController, _data: Dictionary) -> void:
	name = "ClockVolley"
	z_index = 30
	process_physics_priority = 1100 # Read after damage resolution can cancel the attack.
	sentry = room.enemies.minute_wing
	var seed := CircleShape2D.new()
	seed.radius = 4
	sweep.shape = seed
	sweep.collision_mask = 1
	sweep.exclude = [sentry.motor.get_rid(),player.get_rid()]

func _physics_process(_delta: float) -> void:
	if not points.is_empty():
		points.clear()
		rays.clear()
		queue_redraw()
	if not is_instance_valid(sentry) or sentry.health.terminal: return
	var attack := sentry.attack_behavior
	if attack.state != &"telegraph": return
	var screen := get_canvas_transform().affine_inverse()*get_viewport_rect()
	var source := sentry.motor.global_position
	if screen.grow(22).has_point(source): return
	var spec := sentry.definition
	load_fraction = clampf(attack.state_time/spec.telegraph_duration,0,1)
	var pivot := spec.projectile_muzzle_pivot
	var muzzle := source + Vector2(pivot.x*sentry.brain.direction,pivot.y) + attack.locked_direction*spec.projectile_muzzle_reach
	if blocked(source,muzzle): return
	var box := AABB(Vector3(screen.position.x,screen.position.y,-1),Vector3(screen.size.x,screen.size.y,2))
	for angle: float in angles:
		var axis := attack.locked_direction.rotated(angle)
		var end := muzzle + axis*spec.projectile_speed*spec.projectile_lifetime
		var hit: Variant = box.intersects_segment(Vector3(muzzle.x,muzzle.y,0),Vector3(end.x,end.y,0))
		if hit == null: continue
		var edge := Vector2(hit.x,hit.y)
		if blocked(muzzle,edge): continue
		points.append(to_local(edge))
		rays.append(axis)
	if not points.is_empty(): queue_redraw()

func blocked(a: Vector2,b: Vector2) -> bool:
	sweep.transform = Transform2D(0,a)
	sweep.motion = b-a
	var space := get_world_2d().direct_space_state
	return not space.intersect_shape(sweep,1).is_empty() or space.cast_motion(sweep)[0] < 1.0

func _draw() -> void:
	for i in points.size():
		var axis := rays[i]
		var tip := points[i]+axis*(19.0+load_fraction*10.0)
		var wing := axis.orthogonal()*6
		var v := PackedVector2Array([tip-axis*7+wing,tip,tip-axis*7-wing])
		draw_polyline(v,Color("421d31"),4.0,true)
		draw_polyline(v,Color("ffda79"),2.0,true)
		draw_set_transform(tip-axis*10,axis.angle())
		draw_texture_rect_region(ProjectileArt.ATLAS,Rect2(-25.25,-16.5,32,32),Rect2(0,0,640,640))
		draw_set_transform(Vector2.ZERO)
