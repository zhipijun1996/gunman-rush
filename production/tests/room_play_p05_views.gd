extends "res://tests/room_play_host.gd"
## Take the east gust and the tall shaft on the original controller.
const Updraft = preload("res://game/room_play/views/updraft.gd")

func fields() -> Array:
	var fixtures: Dictionary = stage.active.parts.parts.devices
	return [fixtures.east_wind,fixtures.shaft_wind]

func verify(formal: bool) -> void:
	var s := stage.active
	check(s.room.get_node("PlayScenery").visible == formal and s.room.get_node("PlayGeometry").visible != formal,
		"scenery follows the selected view")
	check(s.room.get_children().filter(func(n): return n is WorldEnvironmentZone) == fields(),"only two fields")
	for zone: Updraft.Field in fields():
		check(zone.dawn == formal and zone.is_physics_processing() and zone.process_physics_priority == -150,
			"one brush on the live field")
		check(zone.get_child_count() == 1 and zone.get_child(0) is Updraft and zone.get_child(0).zone == zone
			and zone.get_child(0).show_behind_parent,"same ribbon layer behind each brush")

func snapshot() -> Array:
	var s := stage.active
	var pair := fields()
	return [s,s.player,s.player.position,s.player.wind_velocity,s.camera,s.camera.get_screen_center_position(),
		s.room.get_meta("tick"),s.state.revision,s.enemy_snapshot(),pair,pair[0].field_time,pair[1].field_time]

func swap_paused(formal: bool) -> void:
	paused = true
	await frames(2)
	var before := snapshot()
	var painted := {}
	for zone: Updraft.Field in fields():
		zone.draw.connect(func(): painted[zone] = zone.dawn, CONNECT_ONE_SHOT)
	press(KEY_F6,true)
	await process_frame
	verify(formal)
	press(KEY_F6,false)
	await process_frame
	check(painted.size() == 2 and painted.values().all(func(v): return v == formal),"both fields redraw on paused F6")
	check(before == snapshot(),"same player, camera, actors and field phase")
	paused = false

func _start() -> void:
	_prepare(["P05","d004"])
	verify(true)
	var winds := fields()
	var player := stage.active.player
	var input := Replay.new()
	input.commands = [[21,""],[85,"L"],[35,"LF"],[15,"LF",1,.72],[29,""],[38,"LJ"],[30,"L"],[20,""]]
	var reached := 0
	while input.segment < input.commands.size()-1 or input.remaining:
		var controller := stage.active.controller
		input.drive(controller.router,controller.active)
		await process_frame
		if player.wind_velocity.y != [-590.,-1060.][reached]: continue
		var zone: Updraft.Field = winds[reached]
		check(zone.bounds.has_point(player.position) and zone.wind_at(player.position) == Vector2.UP*[2200.,2450.][reached],
			"real lift and speed cap in field %d" % reached)
		var held := zone.field_time
		await swap_paused(reached == 1)
		check(zone.field_time == held,"F6 does not restart the wind")
		reached += 1
		if reached == 2: break
	check(reached == 2,"both fields carry the player")
	var at_cap := snapshot()
	_toggle()
	verify(false)
	check(snapshot() == at_cap,"live F6 changes only paint")
	await process_frame
	check(winds == fields() and winds[0].field_time == winds[1].field_time and winds[0].field_time > at_cap[-1]
		and player.wind_velocity.y == -1060.,"lift continues on the next tick")
	if not _launch("P05","d005"): return
	verify(false)
	await frames(3)
	check(not is_instance_valid(winds[0]) and not is_instance_valid(winds[1]),"retired both fields on re-entry")
	_toggle()
	verify(true)
	print("room_play_p05_views: %d checks, %d failures" % [checks,failures])
	quit(int(failures > 0))
