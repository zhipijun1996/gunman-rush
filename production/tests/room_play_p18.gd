extends "res://tests/plains_p18_delivery.gd"
## Supply GUNMAN_REVIEW_ARRIVAL_P18 from room_play_p21.gd as the first
## argument to also test blocked writes and readback from a real profile.
const Stage = preload("res://game/room_play/stage/host.gd")
var profile := ""
var native_notice: Rect2

func run() -> void:
	working_room = "P18"
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		var source := args[0]
		if DirAccess.copy_absolute(source,ProjectSettings.globalize_path(slot)) != OK:
			quit(1)
			return
		profile = JSON.parse_string(FileAccess.get_file_as_string(slot)).profile_id
	await boot()
	native_notice = host.notice.get_global_rect()
	var ok := trial_limits() and await workshop()
	proof(ok,"workbench route")
	await finish()

func trial_limits() -> bool:
	var stage := host as Stage
	var denied := "passage_requirements_unmet"
	var sample := host.active.state.candidate()
	sample.entry = "d011"
	if not proof(stage._check_saved_rooms(sample) == denied,"unearned roof entry refused"): return false
	var probe := Stage.new()
	probe.catalog = host.catalog
	var ok := true
	for room_id: String in ["P18","P21"]:
		probe.start_room = room_id
		probe.start_edge = "d011" if room_id == "P18" else "d401"
		probe.storage = null
		ok = ok and probe.startup_destination().get("error") == denied
		probe.start_edge = Stage.ENTRIES[room_id]
		probe.slot = "unused_%d" % OS.get_process_id()
		ok = ok and probe.startup_destination().get("error") == denied
		probe.slot = ""
	# This probe never enters the tree, so its UI has no parent yet.
	for control in [probe.notice,probe.room_title,probe.curtain]: control.free()
	probe.free()
	return proof(ok,"fresh slots and unearned reverse starts refused")

func boot(memory: Stage.Retry = null) -> void:
	var stage := Stage.new()
	stage.start_room = "P18"
	stage.start_edge = "d401"
	if profile:
		var store := Stage.Profile.new()
		store.configure_plains(profile)
		store.path = slot
		stage.storage = store
	else:
		stage.storage = memory
	host = stage
	stage.room_changed.connect(rebind)
	root.add_child(stage)
	await ticks(10)

func roof(locked: bool) -> bool:
	var stage := host as Stage
	if not await climb_gallery(): return false
	if locked:
		if await use_vertical_door("P09","d011"): return false
		var clear := host.notice.get_global_rect()
		var sill := host.active.room.get_global_transform_with_canvas() * Rect2(399,80,118,12)
		var remaining := host.issue_remaining
		stage.select(true)
		var restored := host.notice.get_global_rect() == native_notice and host.notice.is_visible_in_tree()
		stage.select(false)
		if not proof(restored and host.notice.get_global_rect() == clear and clear.position.y > sill.end.y
			and host.issue_remaining == remaining and host.notice.is_visible_in_tree()
			and root.get_visible_rect().encloses(clear),"native rejection stays clear of a second jump"): return false
		return proof(host.active.room.room_id=="P18" and host.last_error=="passage_requirements_unmet"
			and await stand(62) and host.active.controller.active and "工作台" in host.notice.text,"d011 rollback")
	if not proof(await use_vertical_door("P09","d011") and await stand(1444)
			and host.active.controller.active and host.active.state.has(PULSE),"d011 unpractised arrival"): return false
	if not proof(host.notice.get_global_rect() == native_notice and not stage.world_view is Stage.WorkshopView,
			"return the host notice to P09"): return false
	# Walk past the west end of the receiving board before dropping.
	return proof(await walk(325) and await cross("P18","d011") and await stand(62)
			and host.active.controller.active and host.active.state.has(PULSE)
			and stage.world_view is Stage.WorkshopView and stage.tide_view.claimed
			and not host.active.content_sites.pulse_diaphragm.visible,"d011 workshop return")

func workshop() -> bool:
	var s := host.active
	var wallet: int = s.services.ledger().gold
	if not proof(await stand(437) and not s.state.has(PULSE) and not s.controller.shoot_ability.behavior().intro_pulse_owned,"unclaimed d401"): return false
	if not profile and not proof(wallet==0 and not s.state.value.receipts.has("income:enc_P21"),"no trial purse"): return false
	if profile and not proof(s.state.value.receipts.has("income:enc_P21"),"earned purse"): return false
	if not await walk(425) or not await stand(544) or not await roof(true): return false
	if not await return_to_bench(): return false
	if profile:
		var old := FileAccess.get_file_as_bytes(slot)
		host.storage.blocked = true
		var used := await use_site(PULSE)
		host.storage.blocked = false
		if not proof(used and s.state.error=="write_blocked" and not s.acquisition.active and not s.state.has(PULSE) and not s.state.value.receipts.has("wr_P18_intro_skill") and FileAccess.get_file_as_bytes(slot)==old,"failed claim is atomic"): return false
		if not proof(s.content_sites.menu.message.text == "未能完成这次交互。" and not (host as Stage).world_view.review.visible,
				"failed claim keeps the failure and pickup prompt"): return false
	if not await use_site(PULSE): return false
	if not proof(s.acquisition.active and s.state.has(PULSE) and s.state.value.receipts.has("wr_P18_intro_skill") and s.state.value.receipts.has(PULSE),"deliberate claim"): return false
	if not proof(s.acquisition.presentation.caption.text.ends_with("瞄准练习铃，轻触「脉冲」。"),
			"pickup keeps the touch action"): return false
	await s.acquisition.finished
	if not proof(s.controller.active and s.controller.shoot_ability.behavior().intro_pulse_owned,"controls restored"): return false
	var revision := int(s.state.value.receipts[PULSE].revision)
	if not await roof(false): return false # No practice requirement.
	var retry := (host as Stage).retry_memory()
	await stop_host()
	await boot(retry)
	s = host.active
	if not proof(int(s.state.value.receipts[PULSE].revision)==revision and s.controller.shoot_ability.behavior().intro_pulse_owned and not s.acquisition.active,"reopen without award"): return false
	if not await return_to_bench() or not await use_site(PULSE): return false
	if not proof(not s.acquisition.active and int(s.state.value.receipts[PULSE].revision)==revision,"read again"): return false
	if not proof(s.content_sites.menu.message.text.begins_with("瞄准练习铃，轻触「脉冲」。")
			and (host as Stage).world_view.review.is_visible_in_tree(),"touch review survives return and reload"): return false
	var lift := s.room.element_runtime.nodes.tuning_hoist as WorldMovingPlatform
	var bell: EnemyActor = s.room.enemies.test_bell
	var hp := s.controller.actor_resources.health.current
	var hopper: EnemyActor = s.room.enemies.hopper_workshop
	var guard := hopper.attack_behavior as Stage.Workshop.Sparring
	var contacts := []
	hopper.damageable.damaged.connect(func(hit: Dictionary): contacts.append(["hopper",hit.shot_id]))
	bell.damageable.damaged.connect(func(hit: Dictionary): contacts.append(["bell",hit.shot_id]))
	if not proof(guard.state == &"idle" and absf(hopper.motor.position.y-546)<1,"shell is back on the bank after climbing"): return false
	touch.fire(Vector2.RIGHT)
	var jumped := false
	for frame in 90:
		await physics_frame
		if guard.state == &"attack" and hopper.motor.position.y < 470: jumped = true
	if not proof(jumped and guard.blocked_hits.size()==1 and contacts.is_empty() and hopper.health.current==5 and not lift.motion_running,"one deflection and no damage or hoist"): return false
	if not await walk(425) or not await stand(544) or not await pulse(Vector2.UP): return false
	if not proof(contacts.is_empty() and not lift.motion_running,"miss leaves hoist idle"): return false
	await ticks(150)
	# Approach from the west, then tap with the right stick at rest.
	if not await walk(382) or not await walk(425) or not await stand(544): return false
	if not proof(guard.state == &"idle" and absf(hopper.motor.position.y-546)<1,"pulse faces grounded shell"): return false
	touch.tap(touch.controls.skill_center)
	var width := 0.0
	var hit := false
	for frame in 58:
		await physics_frame
		for shot in s.controller.shoot_ability.get_projectiles():
			if shot.tide_wave == null or shot.tide_wave.front.is_empty(): continue
			var front := shot.tide_wave.front
			width = maxf(width,front[0].distance_to(front[-1]))
		hit = hit or bell.health.current < bell.health.capacity
	print("P18 wave ",width," hit ",hit," lift ",lift.motion_running)
	if not proof(width>60 and hit and lift.motion_running,"forward wave starts hoist"): return false
	if not proof(contacts.size()==2 and contacts[0][0]=="hopper" and contacts[1][0]=="bell" and contacts[0][1]==contacts[1][1] and hopper.health.terminal,"one wave through hopper and bell"): return false
	await ticks(150)
	if not proof(not bell.health.terminal and s.services.ledger().gold==wallet and s.controller.actor_resources.health.current==hp,"harmless practice and reform"): return false
	var restart := (host as Stage).retry_memory()
	await stop_host()
	await boot(restart)
	s = host.active
	hopper = s.room.enemies.hopper_workshop
	return proof(hopper.health.terminal and s.state.has(PULSE) and s.services.ledger().gold==wallet,"defeat persists without repeat income")

func return_to_bench() -> bool:
	if not await walk(425): return false
	for step in 4:
		await descend()
		await ticks(22)
		if absf(host.active.player.position.y-544)<2: break
	return proof(await stand(544),"back at workbench")
