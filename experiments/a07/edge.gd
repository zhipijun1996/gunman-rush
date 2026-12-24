extends "res://arena7/base_flock.gd"
## Keep the arena7 choreography inside its old attack envelope. The newly
## exposed ends are 34 units wider. Only commit to them at the telegraph.

func _land(x: float) -> Vector2:
	if absf(x-MID) > 318.0:
		return Vector2(clampf(x,798,1502),606)
	return super._land(x)

func _place_wave() -> void:
	super._place_wave()
	var x := session.player.position.x
	if arrival.is_finite() and site.arena.remaining > .54 and absf(x-MID) > 318:
		arrival = _land(x)

func _flight(m: Move, dt: float) -> void:
	var body := m.actor.motor
	# The original center-deck interrupt remains in charge up to the far
	# bank. Only carry the committed rush through its extra final 34 units.
	if m.phase == "rush" and absf(m.attack_goal.x-MID) > 317 and (body.position.x-MID)*signf(m.attack_goal.x-MID) > 277:
		var step := m.attack_goal-body.position
		if not body.move_attack(step.limit_length(680*dt),false,dt) or absf(step.x)<2 or m.state_time >= m.duration:
			body.velocity = Vector2.ZERO
			m.begin("rest",&"recovery",.78)
		return
	var tracking := m.phase == "line"
	super._flight(m,dt)
	if not tracking or m.phase not in ["line","rush"]: return
	var end := m.attack_goal.x-MID
	if absf(end) != 317 or (session.player.position.x-MID)*signf(end) <= 317: return
	m.attack_goal.x += 34 * signf(end)
	if m.phase == "rush": m.duration += 34.0/680.0
