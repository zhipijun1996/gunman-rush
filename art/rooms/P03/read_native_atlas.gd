extends SceneTree
## Read the original runtime pixels including its authored import's alpha bleed.
func _initialize() -> void:
	var texture := preload("res://terrain47/textures/windchime_plains.png")
	var output := OS.get_cmdline_user_args()[0]
	quit(0 if texture.get_image().save_png(output) == OK else 1)
