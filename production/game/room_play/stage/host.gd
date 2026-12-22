extends WorldGameHost
## The ordinary game constructs each visit, including room art, events and HUD.
## No shell or profile. A null storage selects OrdinaryRoomSession.RoomMemory.
const Geometry = preload("geometry.gd")
const ENTRIES := {"P06":"d005","P07":"d006"}
signal boundary(edge: String)
var start_room: String
var start_edge: String
var geometry := false
var plane: Geometry
var scripted := false
var events := []
var tick := -1

func startup_destination() -> Dictionary:
	return {"ok":true,"room":start_room}

func enter_room(id: String, edge: String, prepared: Dictionary = {}, received := Vector2.INF, respawning := false) -> void:
	if not active: edge = start_edge
	super.enter_room(id,edge,prepared,received,respawning)
	if last_error: return
	plane = Geometry.new()
	plane.attach(active)
	select(geometry)
	if scripted:
		for adapter in ["KeyboardMouseAdapter","GamepadAdapter"]:
			active.player.get_node(adapter).process_mode = Node.PROCESS_MODE_DISABLED
		active.controller.jump_ability.jumped.connect(func(): events.append("jump"))
		active.controller.landed.connect(func(): events.append("land"))
		active.controller.shoot_ability.shot_fired.connect(func(_a,_b): events.append("shot"))
		active.controller.actor_resources.health.changed.connect(func(_a): events.append("hp"))

func select(value: bool) -> void:
	geometry = value
	plane.select(value)

func transfer(edge: String, destination: String) -> void:
	# Preserve the ordinary rollback, input lock and feedback at a refused
	# door. An allowed exit beyond the pair is the end of this preview.
	if not ENTRIES.has(destination):
		var state := active.state.value
		if catalog.passage_access(active.room.room_id,edge,state.flags,state.services.equipped).matches:
			boundary.emit(edge)
			return
	super.transfer(edge,destination)
