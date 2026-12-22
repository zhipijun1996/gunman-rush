extends RefCounted
## View slots take the same local geometry and observe the same actor signals.
## Replacing a view does not run a second room builder.
const Scenery = preload("scenery.gd")
const Geometry = preload("geometry.gd")
const Camera = preload("camera.gd")
const DETAILS := {"canal":preload("waterside.gd"), "terraces":preload("plumes.gd")}

static func install_scenery(room: FixedWorldRoom, data: Dictionary, options: Dictionary) -> void:
	var scenery = Geometry.new() if options.get("view") == "geometry" else Scenery.new()
	room.add_child(scenery)
	scenery.setup(data,options)

static func install_details(session: OrdinaryRoomSession, data: Dictionary, options: Dictionary) -> void:
	if DETAILS.has(data.view):
		var detail = DETAILS[data.view].new()
		session.room.add_child(detail)
		detail.setup(session.room,session.player,session.controller,data)
	if options.visible:
		var camera := Camera.new()
		session.room.add_child(camera)
		camera.setup(data,session.player,options)
