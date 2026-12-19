extends Node
## Review-only launch point. Production keeps its title scene and normal save.
var shell: WorldShell
var host: WorldGameHost

func _ready() -> void:
	if not OS.has_feature("web"): return
	var args := OS.get_cmdline_user_args()
	var id := "P07" if "P07" in args else "P06"
	if not await enter(id):
		push_error("Could not prepare the review room")
		return
	if OS.has_feature("mobile") or DisplayServer.is_touchscreen_available():
		host.active.touch_controls.set_enabled(true)

func enter(id: String, road := false) -> bool:
	shell = preload("res://game/application/world_shell.tscn").instantiate()
	shell.storage = PlayableWorldSave.new()
	shell.storage.configure_world("user://m5_preview_%s.json" % Time.get_ticks_usec(), false)
	add_child(shell)
	for i in 10: await get_tree().physics_frame
	shell.request_new_game()
	for i in 8: await get_tree().physics_frame
	host = shell.world
	if not host or not await preload("res://tests/plains_start_input.gd").take_ground_gun(host):
		return false
	host.enter_room(id,"d005" if id == "P06" and not road else "d006")
	for i in 12: await get_tree().physics_frame
	return host.active.room.room_id == id and host.last_error.is_empty()
