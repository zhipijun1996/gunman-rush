extends Node
## Diagnostic arrival only. Record actual crossings separately.
var shell: WorldShell
var host: WorldGameHost

func enter(id: String, door: String) -> bool:
	shell = preload("res://game/application/world_shell.tscn").instantiate()
	shell.storage = PlayableWorldSave.new()
	shell.storage.configure_world("user://m7_preview_%s.json" % Time.get_ticks_usec(), false)
	add_child(shell)
	for i in 10: await get_tree().physics_frame
	shell.request_new_game()
	for i in 8: await get_tree().physics_frame
	host = shell.world
	if not host or not await preload("res://tests/plains_start_input.gd").take_ground_gun(host):
		return false
	host.enter_room(id, door)
	for i in 12: await get_tree().physics_frame
	print("M7 enter ",id," ",door," error=",host.last_error," actual=",host.active.room.room_id)
	return host.last_error.is_empty() and host.active.room.room_id == id
