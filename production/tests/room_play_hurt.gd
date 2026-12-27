extends "res://tests/room_play_world_parts.gd"
## Live stage, real damage policy and visual consumers. Run at 60 Hz.
## Controlled proposals isolate the presentation from the encounter's AI.

func _request(id: StringName, amount := 1.0, terrain := false) -> DamageRequest:
	var hit := DamageRequest.new()
	hit.token = s.lifetime.token()
	hit.actor_epoch = s.lifetime.actor_epoch
	hit.health_epoch = s.controller.actor_resources.health.epoch
	hit.event_id = id
	hit.target_id = &"player"
	hit.source_id = &"test"
	hit.amount = amount
	hit.hit_direction = Vector2.RIGHT
	if terrain: hit.kind = DamageRequest.Kind.ENVIRONMENT
	return hit

func _sounds(cue: StringName) -> int:
	var played := s.audio_service.played
	return int(played.get(cue,0)) + int(played.get(StringName("director_" + cue),0))

func run() -> void:
	await open("P02","left")
	var body := PlayerPresentationRuntime.current_body(s.player)
	var hp := s.controller.actor_resources.health
	var initial := hp.current
	var tuning := s.player.damage_feedback
	var initial_scale := Engine.time_scale
	check(body is PlayerMotionCandidateVisual and body.is_visible_in_tree() and not s.player.get_node("CourierVisual").visible,"live body")
	s.policy.protect_player()
	check(not s.policy.submit(_request(&"protected")),"spawn protection")
	s.controller.router.request_action(&"shoot_release",Vector2.LEFT)
	await frames(43)
	check(host.events.count("shot")==1 and body._damage_flash_remaining==0 and _sounds(&"hurt")==0,"fire alone cannot light the split heart")
	var guard := s.policy.transient_protection
	s.policy.transient_protection = func(_q): return true
	check(not s.policy.submit(_request(&"blocked")) and body._accepted_hurt_count==0,"blocked contact")
	s.policy.transient_protection = guard
	var hit := _request(&"loss")
	check(s.policy.submit(hit) and body._damage_flash_remaining==0 and hp.current==initial,"no cue before commit")
	check(s.policy.resolve_batch().size()==1 and hp.current==initial-1 and body._accepted_hurt_count==1,"one committed loss")
	check(body._damage_flash_remaining==tuning.flash_seconds and body.animation_state=="hurt" and not body._fatal_impact,"immediate hurt")
	check(s.player.damage_velocity==tuning.player_knockback and s.player.damage_remaining==tuning.player_knockback_seconds,"knockback intact")
	check(not s.policy.submit(hit) and not s.policy.submit(_request(&"iframe")),"duplicate and invulnerability")
	await frames(6)
	var remaining := body._damage_flash_remaining
	check(remaining>0 and remaining<tuning.flash_seconds and _sounds(&"hurt")==1,"one sound, one tail")
	check(host.game_hud.hearts.current==hp.current and Engine.time_scale==initial_scale,"HUD and clock")
	var replay := hp.apply_damage(ActorResourceRequest.new(hit.event_id,hp.epoch,1.0,hp.get_instance_id()))
	check(replay.status==ActorResourceResult.Status.REPLAY and body._damage_flash_remaining==remaining,"receipt replay cannot restart tail")
	paused = true
	await frames(3)
	check(body._damage_flash_remaining==0 and not body._fatal_impact,"pause clears impact")
	paused = false
	await frames(41)
	check(body._accepted_hurt_count==1 and body._damage_flash_remaining==0 and body.modulate==Color.WHITE,"no replay after resume")
	s.camera.reduced_effects = true
	check(s.policy.submit(_request(&"quiet",.5)),"fractional proposal")
	await frames(3)
	check(body._impact.quiet and body._accepted_hurt_count==2 and hp.current==initial-1.5,"quiet cue on actual fractional loss")
	var anchor := s.room.start_point
	check(s.controller.return_to_segment(anchor) and body._damage_flash_remaining==0,"segment return clears cue")
	await frames(50)
	check(s.controller.return_to_segment(anchor) and body._damage_flash_remaining==0 and body._accepted_hurt_count==2,"safe relocation cannot fake loss")
	s.camera.reduced_effects = false
	check(s.policy.submit(_request(&"third")),"fresh loss")
	await frames(2)
	check(body._damage_flash_remaining>0 and not body._impact.quiet,"new receipt reselects full effect")
	var prior: WeakRef = weakref(body)
	await open("P03","p02")
	body = PlayerPresentationRuntime.current_body(s.player)
	check(prior.get_ref()==null and body._damage_flash_remaining==0,"room replacement releases old effect")
	await frames(45)
	var terrain := _request(&"spikes",1,true)
	terrain.return_to_safety = true
	check(s.policy.submit(terrain),"terrain proposal")
	await frames(3)
	check(host.crossing and paused and body._damage_flash_remaining>0,"terrain sequence shows impact before concealment")
	await frames(90)
	check(not paused and not host.crossing and body._damage_flash_remaining==0 and body._accepted_hurt_count==1,
		"safe reveal cannot play the same impact again")
	var hurt_cues := _sounds(&"hurt")
	check(s.policy.submit(_request(&"fatal",100)),"last heart")
	await frames(2)
	check(body._dead and body._fatal_impact and body._damage_flash_remaining==0 and body.animation_state=="death","single terminal branch")
	check(_sounds(&"death")==1 and _sounds(&"hurt")==hurt_cues,"no second hurt cue on death")
	prior = weakref(body)
	await frames(50)
	check(is_instance_valid(body) and body._dead and not body._fatal_impact,"last facets are gone before respawn")
	await frames(130)
	s = host.active
	body = PlayerPresentationRuntime.current_body(s.player)
	check(prior.get_ref()==null and not body._dead and not body._fatal_impact and body._damage_flash_remaining==0,"respawn starts clean")
	print("ROOM HURT checks=",checks," failures=",failures)
	await finish()
