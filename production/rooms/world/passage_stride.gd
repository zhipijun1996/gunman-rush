extends RefCounted
## Only continuous locomotion survives. A released finger cannot be resurrected
## by another press with the same OS index during validation.
var contact := {}
var keys: Array[int] = []

func begin(session: OrdinaryRoomSession) -> void:
	clear()
	contact = session.touch_controls.walking_contact()
	var keyboard := session.player.get_node("KeyboardMouseAdapter") as KeyboardMouseAdapter
	keys = keyboard.walking_keys()

func clear() -> void:
	contact = {}
	keys = []

func observe(event: InputEvent) -> void:
	if event is InputEventKey and not event.echo and not event.pressed:
		keys.erase(int(event.physical_keycode if event.physical_keycode else event.keycode))
	if contact.is_empty(): return
	if event is InputEventScreenTouch and (event.canceled or event.index == contact.finger):
		contact = {}
	elif event is InputEventScreenDrag and event.index == contact.finger:
		contact.position = event.position

func restore(session: OrdinaryRoomSession) -> void:
	if not contact.is_empty(): session.touch_controls.resume_walk(contact)
	if not keys.is_empty():
		var keyboard := session.player.get_node("KeyboardMouseAdapter") as KeyboardMouseAdapter
		keyboard.resume_walk(keys)
	clear()
