extends "res://tests/room_play_host.gd"
## The five compact landscapes share a camera-driven backdrop in both hosts.
const Dawn = preload("res://game/room_play/views/dawn/room.gd")

func _start() -> void:
	_prepare(["P01","","legacy","view=geometry","nocache"])
	for id in Dawn.Landscapes:
		if visit.data.id != id and not _arrive(id,""): return
		await frames(5)
		var scene := visit.room.get_node("PlayScenery") as Dawn
		var t := visit.tick/60.
		var view := scene.get_canvas_transform().affine_inverse()*scene.get_viewport_rect()
		check(not scene.visible and t > 0 and scene.vista.clock == 0,"hidden landscape waits "+id)
		_toggle()
		check(scene.vista.clock == 0,"unpaused reveal leaves sampling to the process frame "+id)
		_toggle()
		paused = true
		_toggle()
		check(scene.visible and scene.vista.view == view and scene.air.view == view
			and scene.vista.travel == view.get_center()-scene.center,"paused camera restored "+id)
		check(scene.vista.clock == t and scene.air.clock == t,"paused room clock restored "+id)
		paused = false
		_toggle()

	options.map = "0"
	if not _arrive("P03","p02"): return
	var atlas := visit.room.get_node("PlayScenery") as Dawn
	paused = true
	_toggle()
	check(atlas.atlas and atlas.vista.view == atlas.shore.bounds and atlas.air.view == atlas.shore.bounds
		and atlas.vista.travel == Vector2.ZERO,"first atlas draw keeps the whole room")
	paused = false
	print("room_play_dawn_reveal: %d checks, %d failures" % [checks,failures])
	quit(int(failures > 0))
