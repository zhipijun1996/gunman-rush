extends Node2D

## Presentation only. Keep the native actors, animated warnings, device states,
## cooldowns and feedback. Static surfaces follow the actual collision geometry.
const ROCK := Color("344451")
const EDGE := Color("7290a1")
const TOP := Color("bfebda")
const DROP := Color("74d5ee")
const DEVICE := Color("ffcd72")
const DANGER := Color("fa675a")
var room: FixedWorldRoom
var doc: Dictionary
var terrain: TerrainComposer

class SiteMark extends Node2D:
	var transit := false

	func _draw() -> void:
		var p := Vector2(0,-32)
		if transit:
			draw_circle(p, 12, DEVICE, false, 3)
			draw_circle(p, 5, DEVICE)
		else:
			var diamond := PackedVector2Array([p + Vector2.UP*13, p + Vector2.RIGHT*10, p + Vector2.DOWN*13, p + Vector2.LEFT*10])
			draw_colored_polygon(diamond, DEVICE)
			draw_circle(p, 4, ROCK)

static func mount(session: OrdinaryRoomSession) -> void:
	var layer := preload("res://m7/gray.gd").new()
	layer.name = "Gray"
	layer.room = session.room
	layer.doc = session.active_document
	layer.terrain = session.room.get_node("TerrainComposer")
	layer.terrain.hide()
	layer.z_index = -8
	# Suppress the room's static timber textures, never hide child actors.
	session.room.self_modulate.a = 0.0
	for child: Node in session.room.get_children():
		if child is WorldSpikeArt: child.hide()
	session.room.add_child(layer)
	for item: Node in session.room.element_runtime.nodes.values():
		if item is WorldCarrierSurface:
			var strip := Line2D.new()
			strip.width = 3
			strip.default_color = DEVICE
			var left: Vector2 = -item.platform_size / 2 + Vector2.DOWN * 1.5
			strip.points = PackedVector2Array([left, left + Vector2.RIGHT * item.platform_size.x])
			item.add_child(strip)
	# Marker visibility and eligibility tint follow WorldContentSites.refresh.
	var sites := session.content_sites
	if sites:
		for id: String in sites.markers:
			var kind: String = sites.rows[id].kind
			if kind in ["stations","rewards"]:
				var mark := SiteMark.new()
				mark.transit = kind == "stations"
				sites.markers[id].add_child(mark)
	var path := "res://m7/%s_scene.gd" % session.room.room_id
	if FileAccess.file_exists(path):
		var extension: Node2D = load(path).new()
		extension.name = session.room.room_id
		session.room.add_child(extension)
		extension.install(session)

func _draw() -> void:
	var bounds := FixedWorldProvider.rect(doc.bounds)
	draw_rect(bounds.grow(WorldRoomSpace.EXTERIOR_DEPTH), Color("182330"))
	for channel: Rect2 in room.contract.world_geometry.door_channels:
		draw_rect(channel, Color("24404a"))
	for shape: PackedVector2Array in terrain.geometry.shapes:
		draw_colored_polygon(shape, ROCK)
	for edge: Vector4 in terrain.geometry.edges:
		var a := Vector2(edge.x,edge.y)
		var b := Vector2(edge.z,edge.w)
		var n := (b-a).normalized().orthogonal()
		var floor_face := n.y < -0.71
		var half := 2.0 if floor_face else 1.0
		draw_line(a-n*half,b-n*half,TOP if floor_face else EDGE,half*2)
	for i: int in room.platforms.size():
		var r := room.platforms[i]
		if i in room.one_way_indices:
			draw_rect(Rect2(r.position,Vector2(r.size.x,4)), DROP)
			draw_dashed_line(r.position+Vector2.DOWN*7, Vector2(r.end.x,r.position.y+7), DROP,2,8)
		elif i in room.illustrated_platform_indices:
			draw_rect(r,ROCK)
			draw_rect(r,EDGE,false,2)
			draw_rect(Rect2(r.position,Vector2(r.size.x,4)),TOP)
	for body: Node in room.find_children("*","StaticBody2D",true,false):
		if body.has_meta(&"stair_flight"):
			var shape := body.get_child(0) as CollisionShape2D
			draw_rect(shape.global_transform * shape.shape.get_rect(), DROP)
	for strip: Dictionary in room.spike_strips:
		_teeth(FixedWorldProvider.rect(strip.bounds), strip.get("facing","up"))
	for rect: Rect2 in room.hazards:
		draw_rect(rect,Color(DANGER,.28))
		draw_rect(rect,DANGER,false,2)
	if room.station_animation:
		draw_rect(Rect2(room.rest_point + Vector2(-38,0), Vector2(76,18)), Color("584a3d"))
		draw_rect(Rect2(room.rest_point + Vector2(-38,12), Vector2(76,2)), DEVICE)
	for gate: Dictionary in doc.exits.values():
		if gate.has("interaction"): _door(FixedWorldProvider.point(gate.interaction.at))
	for building: Dictionary in doc.get("buildings",{}).values():
		_door(FixedWorldProvider.point(building.at))

func _door(p: Vector2) -> void:
	var frame := Rect2(p-Vector2(21,52), Vector2(42,70))
	draw_rect(frame,Color("493e35"))
	draw_rect(frame,DEVICE,false,3)
	draw_circle(p+Vector2(13,-12),3,DEVICE)

func _teeth(r: Rect2, facing: String) -> void:
	var normal: Vector2 = {"left": Vector2.LEFT, "right": Vector2.RIGHT, "up": Vector2.UP, "down": Vector2.DOWN}[facing]
	var axis := normal.orthogonal()
	var width := absf(axis.dot(r.size))
	var count := maxi(1,roundi(width / 16))
	var step := axis * (width/count)
	var rise := normal * absf(normal.dot(r.size))
	var root := r.get_center() - (axis * width + rise) / 2
	draw_rect(r,Color(DANGER,.23))
	draw_line(root - normal*2, root + axis*width - normal*2, DANGER, 4)
	for i in count:
		var p := root + step*i
		draw_colored_polygon(PackedVector2Array([p, p + step/2 + rise, p+step]), DANGER)
