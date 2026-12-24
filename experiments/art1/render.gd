extends SceneTree
## Feed a view-only interpretation of the current simulation to a single candidate.
const KEYS := [80,225,547,680,940,1208,1440,1620,1748,1840,1930]
const PROOF := [80,547,1620,1930]
var atlas := OS.get_cmdline_user_args().has("--atlas")
var proof := OS.get_environment("ART1_MODE") == "proof"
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
	var script = load("res://art1/%s/look.gd" % OS.get_environment("ART1_ID"))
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
	pending = (atlas and t >= 3) or (not atlas and t in shots)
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
	print("SHOT ", t, " ", state.center, " ", state.hero, " ", state.phase)

func emit_frame() -> void:
	if not pending: return
	pending = false
	var path := folder.path_join("atlas.png" if atlas else "%04d.png" % stamp)
	var shot := root.get_texture().get_image()
	if shot.save_png(path) != OK:
		quit(2)
	elif atlas or (proof and stamp == shots.back()):
		quit()
