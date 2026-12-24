extends SceneTree
## Exercise the same host selector as F6. The per-room suites separately
## drive the physical crossings, pickups and save/reload paths.
const Stage = preload("res://game/room_play/stage/host.gd")
const APPROACH := {"P16":"P02","P17":"P04","P20":"P19"}
var host := Stage.new()
var failures := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label," ",host.active.room.room_id," ",host.last_error)

func verify(id: String, geometry: bool) -> void:
	var s := host.active
	var view := host.treasure_view
	var finished := Stage.TreasureView.FINISHED.has(id)
	check(s.room.room_id == id and host.geometry == geometry and host.plane == null,"selector")
	check(view.study.get_script() == Stage.TreasureView.STUDIES[id],"study")
	check(view.study.is_visible_in_tree() == (geometry or not finished),"study visibility")
	check(view.get_child_count() == (2 if finished else 1),"one set of layers")
	if finished:
		check(view.finished.get_script() == Stage.TreasureView.FINISHED[id],"art")
		check(view.finished.is_visible_in_tree() != geometry,"art visibility")
		check(view.finished.z_index == -11,"art below actors")
	for layer: CanvasItem in [s.get_node_or_null("PassageScenery"),s.room.get_node_or_null("TerrainComposer")]:
		if layer: check(not layer.is_visible_in_tree(),"no second background")
	match id:
		"P16":
			var drive: WorldOrbitDrive = s.room.element_runtime.nodes["wheel/drive"]
			check(drive.self_modulate.a == 0,"native wheel hidden")
			for board in drive.carriers: check(board.self_modulate.a == 0,"native deck hidden")
		"P20":
			check(not s.room.element_runtime.nodes.basket.visible,"native basket hidden")
			check(s.room_dressing.objects["wr_TG03"].is_visible_in_tree(),"gear")
		"P17":
			check(s.content_sites.markers["wr_P17_primary"].is_visible_in_tree(),"equipment")

func run() -> void:
	host.start_room = "P16"
	host.scripted = true
	root.add_child(host)
	for id: String in APPROACH:
		var edge: String = Stage.ENTRIES[id]
		if host.active.room.room_id != id: host.enter_room(id,edge)
		await physics_frame
		verify(id,false)
		var view := host.treasure_view
		var layers := view.get_children()
		for geometry in [true,false,true]:
			var state := host.active.state.value.duplicate(true)
			host.select(geometry)
			check(host.active.state.value == state,"no world writes")
			await physics_frame
			check(host.treasure_view == view and view.get_children() == layers,"no remount")
			verify(id,geometry)
		host.enter_room(APPROACH[id],edge)
		await process_frame
		check(host.treasure_view == null and host.active.room.room_id == APPROACH[id],"leave")
		var room := host.active.room
		check(room.get_node("PlayGeometry").is_visible_in_tree() and
			not room.get_node("PlayScenery").is_visible_in_tree(),"approach inherits F6 mode")
		for geometry in [false,true]:
			host.select(geometry)
			check(room.get_node("PlayGeometry").is_visible_in_tree() == geometry and
				room.get_node("PlayScenery").is_visible_in_tree() != geometry,"approach selector")
		host.enter_room(id,edge)
		await process_frame
		check(not is_instance_valid(view),"previous view freed")
		verify(id,true)
		host.select(false)
		verify(id,false)
	await host.active.audio_service.shutdown()
	host.free()
	print("TREASURE VIEWS checks=",checks," failures=",failures)
	quit(1 if failures else 0)
