extends RefCounted

static func descend(host: WorldGameHost) -> void:
	var first := host.active
	var tree := host.get_tree()
	# Step off the solid receiving cap onto the pass-through grate.
	var router := first.controller.router
	router.set_move_axis(-1)
	for tick in 60:
		await tree.physics_frame
		if first.player.position.x <= 845: break
	router.set_move_axis(0)
	router.set_look_axis(&"keyboard_mouse",1)
	router.request_action(&"jump")
	await tree.physics_frame
	router.request_action(&"jump_release")
	router.set_look_axis(&"keyboard_mouse",0)
	for tick in 200:
		await tree.physics_frame
		if host.active!=first and not host.crossing: break
