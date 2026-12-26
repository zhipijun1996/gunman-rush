extends RefCounted
## View slots take the same local geometry and observe the same actor signals.
## Replacing a view does not run a second room builder.
const Scenery = preload("scenery.gd")
const Geometry = preload("geometry.gd")
const Camera = preload("camera.gd")
const DETAILS := {"clockheart":preload("p12_warning.gd"), "canal":preload("waterside.gd"), "terraces":preload("plumes.gd"), "causeway":preload("causeway_veil.gd")}

# Room ID -> Node2D script. The data.view observers remain active in either mode.
static var ART := {
	"P01":preload("dawn/room.gd"),
	"P02":preload("dawn/room.gd"),
	"P03":preload("dawn/room.gd"),
	"P04":preload("causeway_dawn/room.gd"),
	"P05":preload("dawn/room.gd"),
	"P12":preload("clockheart/room.gd"),
	"P19":preload("dawn/room.gd"),
}

static func install_scenery(room: FixedWorldRoom, data: Dictionary, options: Dictionary) -> void:
	var backdrop: Node2D = ART.get(data.id,Scenery).new()
	var collision_view: Geometry
	match data.id:
		"P04": collision_view = preload("causeway.gd").new()
		"P12": collision_view = preload("p12.gd").new()
		_: collision_view = Geometry.new()
	for layer in [backdrop,collision_view]:
		layer.name = "PlayScenery" if layer == backdrop else "PlayGeometry"
		room.add_child(layer)
		if layer == backdrop and ART.has(data.id):
			# Keep art-side preparation separate from live placements and launch flags.
			layer.setup(data.duplicate(true),options.duplicate(true))
		else:
			layer.setup(data,options)
	select(room,options.get("view") == "geometry")

static func select(room: FixedWorldRoom, geometry: bool) -> void:
	room.get_node("PlayScenery").visible = not geometry
	room.get_node("PlayGeometry").visible = geometry

static func install_details(session: OrdinaryRoomSession, data: Dictionary, options: Dictionary) -> void:
	if DETAILS.has(data.view):
		var detail = DETAILS[data.view].new()
		session.room.add_child(detail)
		detail.setup(session.room,session.player,session.controller,data)
	if options.visible:
		var backdrop := session.room.get_node("PlayScenery")
		if backdrop.has_method("observe"):
			# Once per visit, after actors and mechanisms exist. Observe committed events only.
			backdrop.observe(session.room,session.player,session.controller,data.duplicate(true))
		if options.get("world", false):
			var rewards := preload("rewards.gd").new()
			session.room.add_child(rewards)
			rewards.setup_rewards(data)
			if data.has("gear"): session.state.committed.connect(rewards.refresh_gear)
			return
		var camera := Camera.new()
		session.room.add_child(camera)
		camera.setup(data,session.player,options)
