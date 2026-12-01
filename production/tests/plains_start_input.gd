extends RefCounted
## A fresh-save prelude for downstream field regression and camera takes. Move to
## the P01 ground weapon and use the same interaction as an ordinary player.
static func take_ground_gun(pilot: WorldGameHost) -> bool:
	if not is_instance_valid(pilot.active) or pilot.active.room.room_id!="P01": return false
	var room:=pilot.active
	for i: int in 180:
		await pilot.get_tree().physics_frame
		if room.controller.active and room.player.is_on_floor(): break
	if not room.controller.active or room.state.has("gun"): return false
	var target:=room.opening.position.x
	var direction:=signf(target-room.player.position.x)
	room.controller.router.set_move_axis(direction)
	for i: int in 180:
		await pilot.get_tree().physics_frame
		if (target-room.player.position.x)*direction<=2: break
	room.controller.router.set_move_axis(0)
	if not room.opening.can_reach(): return false
	room.controller.router.request_action(&"interact")
	for i: int in 20:
		await pilot.get_tree().physics_frame
		if room.state.has("gun") and room.controller.shoot_ability.enabled:
			if room.acquisition.active: await room.acquisition.finished
			return room.controller.active and not room.get_tree().paused
	return false

## Follow the ordinary ground route to the far crown, jumping when the real
## contact motor reaches the riser. Room-dependent support is measured at rest.
static func follow_steps(room: OrdinaryRoomSession, x: float, limit := 700) -> bool:
	var axis:=signf(x-room.player.position.x)
	room.controller.router.set_move_axis(axis)
	for frame in limit:
		await room.get_tree().physics_frame
		if (x-room.player.position.x)*axis<=2:
			room.controller.router.set_move_axis(0)
			room.controller.router.request_action(&"jump_release")
			return true
		if room.player.is_on_floor() and room.player.is_on_wall():
			room.controller.router.request_action(&"jump_release")
			room.controller.router.request_action(&"jump")
	room.controller.router.set_move_axis(0)
	room.controller.router.request_action(&"jump_release")
	return false

static func climb_east_bank(pilot: WorldGameHost) -> bool:
	if not is_instance_valid(pilot.active) or pilot.active.room.room_id!="P01": return false
	var room:=pilot.active
	var crown:=FixedWorldProvider.rect(pilot.active_doc.entities.east_crest.properties.rect)
	if not await follow_steps(room,crown.get_center().x): return false
	for frame in 100:
		await room.get_tree().physics_frame
		if room.player.is_on_floor(): return absf(room.player.position.y+18-crown.position.y)<2
	return false
