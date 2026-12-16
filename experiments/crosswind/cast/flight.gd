extends EnemyAttackBehavior
## Two pursuit axes. Use the actual swept motor both to preview the impact
## surface during wind-up and to decide whether the teeth caught a live rush.
var awake := false
var embedded := false
var aligned := false
var armor_left := 0.0
var shell: Rect2
var _rules
var _index: int
var _slot: Rect2
var _half: Vector2
var _touch: DemoContactEmitter
var _sink: Callable
var _waypoints: Array[Vector2] = []
var _edges: Array = []

func prepare(rules, index: int, touch: DemoContactEmitter) -> void:
	_rules = rules
	_index = index
	_slot = rules.slots[index]
	_half = actor.definition.collision_size * .5
	_touch = touch
	_touch.enabled = false
	_sink = actor.damageable.damage_sink
	actor.damageable.damage_sink = _filter_hit
	locked_direction = Vector2.RIGHT if index == 0 else Vector2.DOWN
	# Corners of the two pairs of islands, including both lower corridors.
	if index == 0:
		_waypoints.assign([Vector2(244,370),Vector2(244,518),Vector2(469,370),
			Vector2(469,518),Vector2(545,533),Vector2(552,416),Vector2(735,416),Vector2(735,533)])
	else:
		_waypoints.assign([Vector2(1166,408),Vector2(1166,520),Vector2(1436,408),
			Vector2(1436,520),Vector2(1622,427),Vector2(1622,558),Vector2(1807,427),Vector2(1807,558)])

func _event(kind: String) -> void:
	var at := actor.motor.global_position
	_rules.events.append({"tick":_rules.room.tick,"kind":kind,"id":String(source_id),
		"x":at.x,"y":at.y,"aligned":aligned,"goal":[attack_goal.x,attack_goal.y]})

func _filter_hit(context: Dictionary) -> bool:
	var direction: Vector2 = context.get("hit_direction",Vector2.ZERO)
	# A trapped diver exposes the top of its abdomen as well as its flanks.
	var side_hit := absf(direction.normalized().x) >= .23
	var from_above := _index == 1 and direction.y > 0
	if embedded and (side_hit or from_above):
		return _sink.call(context)
	armor_left = .17
	_event("armor")
	GameAudio.cue(self,&"denied")
	return false

func cancel() -> void:
	if not is_instance_valid(_touch): return
	_touch.enabled = false
	if embedded: return
	aligned = false
	cooldown = .3
	_set_state(&"idle")

func advance(delta: float) -> bool:
	if not _active(): return true
	armor_left = maxf(0,armor_left-delta)
	state_time += delta
	if embedded: return true
	var player := controller.motor.global_position
	if not awake:
		if player.x < (190 if _index == 0 else 1000) or (_index == 1 and _rules.remaining(1)>0):
			return true
		awake = true
		_event("wake")
	if state == &"idle":
		cooldown = maxf(0,cooldown-delta)
		_follow(player,delta)
	elif state == &"telegraph":
		if state_time >= actor.definition.telegraph_duration:
			_touch.enabled = true
			_set_state(&"attack")
			_event("rush")
	elif state == &"attack":
		var motion := locked_direction * actor.definition.attack_speed * delta
		actor.motor.velocity = motion/delta
		var hit := actor.motor.move_and_collide(motion)
		if hit:
			actor.motor.stop()
			_touch.enabled = false
			attack_goal = _impact(hit)
			embedded = _catches(attack_goal,hit.get_normal())
			aligned = embedded
			_set_state(&"recovery")
			_event("embed" if embedded else "bounce")
			GameAudio.cue(self,&"impact")
	elif state == &"recovery":
		if state_time < .18:
			actor.motor.move_attack(-locked_direction * 220 * delta,false,delta)
		elif state_time >= actor.definition.recovery_duration:
			_set_state(&"idle")
			cooldown = .12
	return true

# Long test_move sweeps can stop several units shy of the hit surface.
# Read the rectangle's true leading face for preview and contact alike.
func _impact(hit: KinematicCollision2D) -> Vector2:
	var holder := hit.get_collider_shape() as CollisionShape2D
	var shape := holder.shape as RectangleShape2D if holder else null
	var body := hit.get_collider() as StaticBody2D
	var point := actor.motor.global_position
	if shape and body:
		var corner := body.global_position - shape.size * .5
		return Vector2(corner.x,point.y) if _index == 0 else Vector2(point.x,corner.y)
	return point + hit.get_travel() + locked_direction * _half

func _catches(point: Vector2, normal: Vector2) -> bool:
	if normal.dot(locked_direction) > -.95: return false
	if _index == 0:
		return absf(point.x - _slot.position.x) < 1 and point.y >= _slot.position.y + _half.y and point.y <= _slot.end.y - _half.y
	return absf(point.y - _slot.position.y) < 1 and point.x >= _slot.position.x + _half.x and point.x <= _slot.end.x - _half.x

func _follow(player: Vector2, delta: float) -> void:
	var body := actor.motor
	var target := player
	# The descending insect is a little taller than the hero.
	if _index == 1: target.y -= 3
	var back := -locked_direction * (145 if _index == 0 else 155)
	var obstruction := KinematicCollision2D.new()
	if body.test_move(Transform2D(0,target),back,obstruction):
		back = obstruction.get_travel().limit_length(maxf(0,obstruction.get_travel().length()-2))
	var wanted := target + back
	wanted.x = clampf(wanted.x,75,878) if _index == 0 else clampf(wanted.x,977,1930)
	var step := _route(body.global_position,wanted) - body.global_position
	body.move_attack(step.limit_length(actor.definition.patrol_speed*delta),false,delta)
	var gap := player - body.global_position
	var ahead := gap.dot(locked_direction)
	if cooldown > 0 or ahead < 27 or ahead > 225 or absf(gap.cross(locked_direction)) > 14: return
	if not _free(body.global_position,player-locked_direction*16): return
	var camera: Vector2 = _rules.room.camera.position
	var offset := (camera-body.global_position).abs()
	if not _rules.room.atlas and (offset.x > 379 or offset.y > 209): return
	var preview := KinematicCollision2D.new()
	if not body.test_move(body.global_transform,locked_direction*1800,preview): return
	attack_origin = body.global_position
	attack_goal = _impact(preview)
	if _index == 0 and not _rules.room.atlas and absf(attack_goal.x - camera.x) > 380: return
	aligned = _catches(attack_goal,preview.get_normal())
	body.stop()
	_set_state(&"telegraph")
	_event("lock")

func _free(start: Vector2, finish: Vector2) -> bool:
	return not actor.motor.test_move(Transform2D(0,start),finish-start)

# The convex corners form a small visibility graph. Recompute start/end
# edges as the player dives through a gap. Never move through a rock.
func _route(at: Vector2, wanted: Vector2) -> Vector2:
	if _free(at,wanted): return wanted
	var n := _waypoints.size()
	if _edges.is_empty():
		for a in _waypoints:
			var edges := {}
			for j in n:
				if a != _waypoints[j] and _free(a,_waypoints[j]):
					edges[j] = a.distance_to(_waypoints[j])
			_edges.append(edges)
	var distance := {}
	var first := {}
	for i in n:
		if _free(at,_waypoints[i]):
			distance[i] = at.distance_to(_waypoints[i])
			first[i] = i
	var best := INF
	var next := at
	var seen := {}
	while not distance.is_empty():
		var i: int = distance.find_key(distance.values().min())
		var cost: float = distance[i]
		distance.erase(i)
		seen[i] = true
		var end := cost + _waypoints[i].distance_to(wanted)
		if end < best and _free(_waypoints[i],wanted):
			best = end
			next = _waypoints[first[i]]
		for j: int in _edges[i]:
			var via: float = cost + _edges[i][j]
			if not seen.has(j) and via < distance.get(j,INF):
				distance[j] = via
				first[j] = first[i]
	return next

func _exit_tree() -> void:
	super._exit_tree()
	if is_instance_valid(actor) and is_instance_valid(actor.damageable):
		actor.damageable.damage_sink = Callable()
	_sink = Callable()
