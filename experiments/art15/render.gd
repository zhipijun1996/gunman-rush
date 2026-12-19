extends SceneTree
## Feed a view-only interpretation of the current simulation to a single candidate.
const KEYS := [80,225,547,680,940,1208,1440,1620,1748,1840,1930]
const PROOF := [80,547,1620,1930]
var atlas := OS.get_cmdline_user_args().has("--atlas")
var mode := OS.get_environment("PASS_KIND")
var proof := mode == "proof"
var film := mode == "film"
var bake := mode == "bake"
var ground: Sprite2D
var done := false
var shots := PROOF if proof else KEYS
var folder := OS.get_environment("SPACE_OUT")
var room
var layer
var stamp := -1
var face := 1
var pending := false

func _initialize() -> void:
	call_deferred("start")

func start() -> void:
	room = load("res://space2/main.tscn").instantiate()
	root.add_child(room)
	current_scene = room
	room.hide()
	var id := OS.get_environment("PALETTE")
	var script = load("res://art1/a/look.gd" if id == "v1" else "res://art15/%s/look.gd" % id)
	if film or mode == "review" or proof and not atlas:
		var base := Image.load_from_file(folder.path_join("ground.png"))
		if base == null or base.is_empty():
			quit(2)
			return
		ground = Sprite2D.new()
		ground.centered = false
		ground.texture = ImageTexture.create_from_image(base)
		ground.scale = Vector2.ONE / 1.6
		root.add_child(ground)
	if not script or not script.can_instantiate():
		quit(2)
		return
	layer = script.new()
	RenderingServer.render_loop_enabled = false
	process_frame.connect(sample)
	RenderingServer.frame_post_draw.connect(emit_frame)

func bell(side: String) -> Dictionary:
	var item: Dictionary = room.mechanism.bells[side]
	return {"state":item.state, "age":item.age, "wave":item.wave,
		"hoist":clampf(item.hoist / room.mechanism.HOIST,0,1)}

func sample() -> void:
	var t: int = room.tick - 1
	var v: Vector2 = room.player.velocity
	if absf(v.x)>1: face = signi(roundi(v.x))
	pending = not done and ((atlas and t == 4) or (film and t >= 0 and t % 2 == 0) or (not atlas and not film and t in shots))
	RenderingServer.render_loop_enabled = pending
	if not pending: return
	stamp = t
	var ferry = room.ferry
	var state := {
		"tick":t, "time":t/60.0, "center":room.camera.position, "atlas":atlas,
		"hero":room.player.position, "velocity":v, "floor":room.player.is_on_floor(), "face":face,
		"bug":room.hazard.position, "bug_state":room.hazard.phase,
		"L":bell("L"), "R":bell("R"), "bridge":room.mechanism.bridge_state,
		"shortcut":room.mechanism.shortcut_open, "latch":room.latch_open,
		"phase":ferry.phase, "age":ferry.age, "deck":ferry.deck, "nest":ferry.nest, "saved":ferry.saved
	}
	if not layer.is_inside_tree(): root.add_child(layer)
	layer.present(room.layout.duplicate(true), state)
	if bake:
		layer.scenery.reparent(root, false)
		layer.hide()
	elif ground:
		layer.scenery.hide()
	print("SHOT ", t, " ", state.center, " ", state.hero, " ", state.phase)

func emit_frame() -> void:
	if not pending: return
	pending = false
	var path := folder.path_join("atlas.png" if atlas else "%04d.png" % stamp)
	var shot := root.get_texture().get_image()
	if film:
		if shot.save_jpg(folder.path_join("clip/%04d.jpg" % stamp), 0.96) != OK:
			quit(2)
			return
		if stamp not in shots: return
	if bake: path = folder.path_join("ground.png")
	if shot.save_png(path) != OK:
		quit(2)
	elif atlas or (proof and stamp == shots.back()):
		done = true
		quit()
