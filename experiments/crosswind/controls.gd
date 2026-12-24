extends Node
## Live play uses the KeyboardMouseAdapter and GamepadAdapter in player.tscn.
## Reserve R and the numbered ports here, before _unhandled_input.
var room

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or event.echo or not event.pressed:
		return
	var code: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	if code == KEY_R:
		room.restart(1, false, true)
	elif code == KEY_1 or (code == KEY_2 and room.mechanics and room.mechanics.cleared):
		room.restart(1 if code == KEY_1 else 2, false)
	else:
		return
	get_viewport().set_input_as_handled()
