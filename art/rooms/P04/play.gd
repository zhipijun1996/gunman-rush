extends "res://tests/plains_ravine.gd"
## Reuse the same verified touch route for a direct P04 capture.
func _initialize() -> void:
	var mode := "hidden" if "hidden" in OS.get_cmdline_user_args() else "P04"
	run_mode.call_deferred(mode)
