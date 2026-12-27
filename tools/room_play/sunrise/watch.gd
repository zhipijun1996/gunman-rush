extends Node
## The controller, WorldGameHost, HUD, camera and trace belong to the stock runner.
## This extra node only schedules draws and observes their rendered textures.
const TREASURE_VISTAS := {"P16":"basin", "P17":"hollow", "P20":"valley"}
var host
var plan: Dictionary
var folder: String
var panel: SubViewport
var backdrop_transform: Transform2D
var old_scale: Vector2i
var last := -1
var last_room := ""
var wide: Dictionary
var custom_view: Node2D
var follow_rect: Rect2

func attach(stage) -> void:
	host = stage
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 2000000
	folder = OS.get_environment("DAWN22_DIR")
	plan = JSON.parse_string(FileAccess.get_file_as_string(folder+"/schedule.json"))
	RenderingServer.frame_post_draw.connect(_save)

func _fail(message: String) -> void:
	push_error(message)
	get_tree().quit(1)

func _video(t: int) -> bool:
	if t % 2: return false
	for span in plan.clips:
		if span[0] <= t and t < span[1]: return true
	return false

func _process(_delta: float) -> void:
	var t: int = host.tick
	if t < 0 or last == t: return
	var room: String = host.active.room.room_id
	wide = plan.maps.get(str(t),{})
	# Render a warm-up at each room change to populate native scenery caches.
	RenderingServer.render_loop_enabled = room != last_room or not wide.is_empty() or _video(t) or plan.samples.has(str(t))
	last_room = room
	if wide.is_empty(): return
	if room != wide.room or host.crossing:
		return _fail("Unexpected map target at tick "+str(t))
	var bounds := FixedWorldProvider.rect(host.active.active_document.bounds)
	if not bounds.has_area(): return _fail("No room bounds")
	var window := get_tree().root
	backdrop_transform = window.canvas_transform
	old_scale = window.content_scale_size
	# Atlas-only draws may temporarily widen scenery culling. No such change
	# may be shared with a follow frame. Do not change any camera node.
	if wide.atlas:
		if _video(t) or plan.samples.has(str(t)): return _fail("Atlas overlaps follow frame")
		if wide.custom:
			# Opt-in rooms provide a pure redraw callback. Their camera, root
			# viewport and live canvas transform are never moved or resized.
			custom_view = host.active.room.get_node_or_null("PlayScenery") as Node2D
			if not custom_view or not custom_view.has_method("_update_layers"):
				return _fail(room+" requires PlayScenery._update_layers(Rect2) for --atlas")
			follow_rect = custom_view.get_global_transform_with_canvas().affine_inverse()*custom_view.get_viewport_rect()
			custom_view.call("_update_layers",bounds)
		else:
			_widen(room,bounds,window)
	panel = SubViewport.new()
	panel.disable_3d = true
	panel.world_2d = window.world_2d
	var dims: Vector2 = (bounds.size * (plan.long_edge/maxf(bounds.size.x,bounds.size.y))).round()
	var factors: Vector2 = dims/bounds.size
	panel.size = Vector2i(dims)
	panel.render_target_update_mode = SubViewport.UPDATE_ONCE
	window.add_child(panel)
	panel.canvas_transform = Transform2D(0,factors,0,-bounds.position*factors)
	print("MAP ",JSON.stringify({"tick":t,"room":room,"name":wide.name,"bounds":host.active.active_document.bounds,
		"width":panel.size.x,"height":panel.size.y,"atlas":wide.atlas}))

func _widen(room: String, bounds: Rect2, window: Window) -> void:
	# Treasure rooms draw the distant landscape and air under the session.
	# Their normal view rectangles would crop those layers to the player's camera.
	if TREASURE_VISTAS.has(room):
		var finished = host.active.get_node_or_null("TreasureView/Finished")
		if not finished or not finished.is_visible_in_tree():
			return _fail(room+" requires a visible TreasureView/Finished")
		var vista = finished.get(TREASURE_VISTAS[room])
		var air = finished.get("air")
		if not vista or not air:
			return _fail(room+" requires its landscape and air layers")
		vista.travel = Vector2.ZERO
		vista.view = bounds
		air.view = bounds
		vista.queue_redraw()
		air.queue_redraw()
		return
	if room == "P13": window.content_scale_size = Vector2i(2560,1440)
	var factor := window.get_visible_rect().size / bounds.size
	window.canvas_transform = Transform2D(0,factor,0,-bounds.position*factor)
	var scenery = host.active.room.get_node_or_null("PlayScenery")
	if scenery:
		if scenery.has_method("_update_layers"): scenery._update_layers(bounds)
		elif "vista" in scenery and "air" in scenery and "view" in scenery.vista:
			scenery.vista.travel = Vector2.ZERO
			scenery.vista.view = bounds
			scenery.air.view = bounds
			scenery.vista.queue_redraw()
			scenery.air.queue_redraw()
	if room == "P06":
		var art = host.active.get_node("Plains06/MorningTide")
		var state: Dictionary = art.vista.s
		state.atlas = true
		state.view = bounds
		art.vista.present(state)
		art.stage.queue_redraw()
		art.light.sample(art.stage.g,state)
		art.light.present(state)
		art.wind.present(state)
	if room == "P07":
		var sky = host.active.get_node("Slate7/Vista")
		sky.set_center(sky.time,sky.REFERENCE)

func _save() -> void:
	var t: int = host.tick
	if t < 0 or t == last: return
	last = t
	var window := get_tree().root
	if _video(t) or plan.samples.has(str(t)):
		var frame := window.get_texture().get_image()
		var path := folder+"/frames/%06d.jpg"%t
		if frame.save_jpg(path,.98) != OK: return _fail("Write failed "+path)
	if not panel: return
	var image := panel.get_texture().get_image()
	var path: String = folder+"/"+wide.name
	if image.get_size() != panel.size or image.save_png(path) != OK:
		return _fail("Write failed "+path)
	if custom_view:
		custom_view.call("_update_layers",follow_rect)
		custom_view = null
	elif wide.atlas:
		if old_scale != window.content_scale_size: window.content_scale_size = old_scale
		window.canvas_transform = backdrop_transform
	panel.queue_free()
	panel = null
