extends "res://tests/room_play_host.gd"
## Real F6 edges during an accepted jump. Never replace the camera, active
## actors, reward, solids or the Meadow physics callback when changing paint.
const Pose = Stage.Herd.Hopper.Pose

func toggle() -> void:
	press(KEY_F6,true)
	await frames(3)
	press(KEY_F6,false)
	await frames(2)

func poses(room: FixedWorldRoom) -> Array[Pose]:
	var result: Array[Pose] = []
	for actor: EnemyActor in room.enemies.values():
		result.append(actor.motor.get_node("Presentation") as Pose)
	return result

func verify(study: bool) -> void:
	var s := stage.active
	var view := stage.world_view
	check(stage.geometry == study and not stage.plane,"one native selector")
	check(s.get_node("Meadow") == view.study and view.study.is_visible_in_tree() == study
		and view.study.is_physics_processing(),"keep the live Meadow framing")
	check(s.room.get_node("PlayScenery") == view.finished and view.finished.is_visible_in_tree() != study
		and view.finished.get_script() == Stage.WorldView.FINISHED.P11,"finished landscape")
	for layer: CanvasItem in [s.get_node_or_null("PassageScenery"),s.room.get_node_or_null("TerrainComposer")]:
		if layer: check(not layer.is_visible_in_tree(),"no second landscape")
	for marker: RoomWaymarker in s.room.recovery_markers.values():
		check(marker.is_visible_in_tree() and marker.self_modulate.a == float(study),"only the active marker skin")
	var spikes := s.room.get_children().filter(func(node): return node is WorldSpikeArt)
	check(spikes.size() == 1 and spikes[0].is_visible_in_tree() and s.room.spike_strips.size() == 2
		and s.room.get_node("Coin11").is_visible_in_tree(),"native spikes and coin")
	var herd := poses(s.room)
	check(herd.size() == 9 and herd.all(func(p: Pose):
		return p.dawn != study and p.is_visible_in_tree() and p.art and p.art.is_visible_in_tree() != study),
		"same mode on all nine hoppers")

func _start() -> void:
	_prepare(["P11","d013"])
	await frames(6)
	verify(false)
	var s := stage.active
	var camera := s.camera
	var player := s.player
	var coin := s.room.get_node("Coin11")
	var herd := poses(s.room)
	var solids := s.room.find_children("*","StaticBody2D",true,false)
	var study := stage.world_view.study
	var landscape := stage.world_view.finished
	check(landscape.has_method("_update_layers") and
		landscape.find_children("*","CollisionObject2D",true,false).is_empty(),"atlas observer only")
	var follow := landscape.get_global_transform_with_canvas().affine_inverse()*landscape.get_viewport_rect()
	var center := camera.get_screen_center_position()
	var zoom := camera.zoom
	landscape.call("_update_layers",FixedWorldProvider.rect(s.active_document.bounds))
	landscape.call("_update_layers",follow)
	check(camera.get_screen_center_position() == center and camera.zoom == zoom
		and s.camera == camera and camera.is_current(),"atlas redraw preserves the follow camera")
	press(KEY_A,true)
	await frames(65)
	press(KEY_SPACE,true)
	await frames(9)
	press(KEY_SPACE,false)
	press(KEY_A,false)
	var east: EnemyActor = s.room.enemies.hopper_east
	var pose := east.motor.get_node("Presentation") as Pose
	var art := pose.art
	var wind := art.clock
	var revision := s.state.revision
	var y := east.motor.position.y
	check(east.attack_behavior.state == &"attack" and not player.is_on_floor(),"east hopper answered the jump")
	for mode in [true,false]:
		await toggle()
		verify(mode)
		check(stage.active == s and s.lifetime.active and s.player == player and s.camera == camera
			and camera.is_current() and s.state.revision == revision,"F6 kept the visit and ledger")
		check(stage.world_view.study == study and stage.world_view.finished == landscape
			and s.room.get_node("Coin11") == coin and poses(s.room) == herd
			and s.room.find_children("*","StaticBody2D",true,false) == solids,"same visuals, actors and surfaces")
		check(east.attack_behavior.state == &"attack" and east.motor.position.y < y,"flight continued across F6")
		check(pose.art == art and art.clock > wind,"hidden art kept its animation phase")
		wind = art.clock
		y = east.motor.position.y
	await defeat(east)
	options.view = "geometry"
	if not _launch("P11","d012"): return
	await frames(6)
	verify(true)
	check(not is_instance_valid(landscape) and not is_instance_valid(study),"old visit released")
	var west := poses(stage.active.room)[0]
	var prepared := west.art
	await toggle()
	verify(false)
	check(prepared != null and west.art == prepared,"first F6 from study reuses prepared artwork")
	if not _launch("P18","d401"): return
	await frames(6)
	var workshop := workshop_pose()
	var skin := workshop.art
	check(stage.world_view is Stage.WorkshopView and workshop.dawn and skin and skin.is_visible_in_tree(),
		"workshop opens with its own opted-in hopper")
	await toggle()
	check(not workshop.dawn and workshop == workshop_pose() and workshop.art == skin
		and not skin.is_visible_in_tree(),"workshop returns to the original pose")
	await toggle()
	check(workshop.dawn and workshop == workshop_pose() and workshop.art == skin
		and skin.is_visible_in_tree(),"workshop reuses the same actor and artwork")
	print("room_play_p11_views: %d checks, %d failures" % [checks,failures])
	quit(int(failures > 0))

func defeat(east: EnemyActor) -> void:
	# Cast a real round from beside the airborne insect to isolate the hit.
	var s := stage.active
	var pose := east.motor.get_node("Presentation") as Pose
	var shot := PlayerProjectile.new()
	shot.owner_body = s.player
	shot.owner_controller = s.controller
	shot.owner_id = s.player.get_instance_id()
	shot.session_id = s.controller.session_id
	shot.direction = Vector2.RIGHT
	shot.damage = s.player.tuning.projectile_damage
	shot.shot_id = 101
	shot.position = east.motor.position-Vector2(36,0)
	s.add_child(shot)
	shot.advance(.04)
	await frames(4)
	check(east.health.terminal and not pose.visible,"real air hit removed the hopper")
	var revision := s.state.revision
	for mode in [true,false]:
		await toggle()
		check(stage.geometry == mode and not pose.visible and s.state.revision == revision
			and s.state.value.enemies.get("hopper_east",{}).get("health",-1) == 0,"F6 cannot revive a defeated hopper")

func workshop_pose() -> Pose:
	var actor: EnemyActor = stage.active.room.enemies.hopper_workshop
	return actor.motor.get_node("Presentation") as Pose
