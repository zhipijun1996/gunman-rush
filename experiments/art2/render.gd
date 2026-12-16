extends SceneTree
## Visual-only scene assembly. Motion, contacts, switches and follow camera stay in Space2.
const KEYS := [80, 170, 225, 380, 547, 556, 564, 680, 940, 1202, 1208, 1440, 1620, 1748, 1840, 1930, 2160]
const SMALL := [80, 547, 564, 940, 1620, 1930]
var mode := OS.get_environment("TIDE_MODE")
var atlas := mode == "atlas"
var live := mode == "play"
var folder := OS.get_environment("SPACE_OUT")
var room
var player_view
var layers := {}
var pending := false
var stop := false
var fired := false
var jumped := false
var face := 1
var last_floor := true
var prior_velocity := Vector2.ZERO
var current := {}
var started: int
var log_file: FileAccess
var flags := OS.get_environment("TIDE_OFF").split(",",false)
var last_tick := -1

func _initialize() -> void:
	call_deferred("start")

func mount(key: String, z: int):
	var script = load("res://art2/%s.gd" % key)
	if not script or not script.can_instantiate():
		quit(2)
		return null
	var node = script.new()
	node.z_index = z
	root.add_child(node)
	return node

func start() -> void:
	room = load("res://space2/main.tscn").instantiate()
	root.add_child(room)
	current_scene = room
	player_view = mount("actor",15)
	player_view.install(room)
	if mode != "actor":
		for key in ["vista", "stage", "light", "wind"]:
			layers[key] = mount(key, {"vista":0,"stage":5,"light":11,"wind":18}[key])
	room.actor.shoot_ability.shot_fired.connect(func(_dir, _id): fired=true)
	room.actor.jump_ability.accepted_jump.connect(func(_kind, _id, _pos): jumped=true)
	if not live:
		log_file = FileAccess.open(folder.path_join("frames.ndjson"),FileAccess.WRITE)
		RenderingServer.render_loop_enabled = false
	process_frame.connect(sample)
	RenderingServer.frame_post_draw.connect(emit_frame)

func bell(side: String) -> Dictionary:
	var item: Dictionary = room.mechanism.bells[side]
	return {"state":item.state, "age":item.age, "wave":item.wave,
		"hoist":clampf(item.hoist / room.mechanism.HOIST,0,1)}

func capture(tick: int) -> bool:
	match mode:
		"atlas": return tick == 4
		"actor", "proof": return tick in SMALL
		"review": return tick in KEYS
		"film": return tick%2 == 0 or tick in KEYS
		"bench": return tick >= 485 and tick <= 604
		"switch": return tick in [225,547,564,1620,1840,1930]
		"play": return true
	return false

func sample() -> void:
	if stop: return
	var t: int = room.tick - 1
	if t < 0 or t == last_tick: return
	last_tick = t
	var v: Vector2 = room.player.velocity
	if absf(v.x)>1: face = signi(roundi(v.x))
	var ferry = room.ferry
	var grounded: bool = room.player.is_on_floor()
	var s := {
		"tick":t, "time":t/60.0, "center":room.camera.position, "atlas":atlas,
		"hero":room.player.position, "velocity":v, "floor":grounded, "face":face,
		"bug":room.hazard.position, "bug_state":room.hazard.phase,
		"L":bell("L"), "R":bell("R"), "bridge":room.mechanism.bridge_state,
		"shortcut":room.mechanism.shortcut_open, "latch":room.latch_open,
		"phase":ferry.phase, "age":ferry.age, "deck":ferry.deck, "nest":ferry.nest, "saved":ferry.saved,
		"fired":fired,"jump":jumped,"recoil":room.player.recoil_burst_remaining>0,
		"landed":grounded and not last_floor,"prev_v":prior_velocity,
		"wind":0.0,"hero_light":Color.WHITE,"freeze_view":"depth" in flags,
		"lit":not "light" in flags,"fx":not "wind" in flags
	}
	prior_velocity = v
	last_floor = grounded
	fired = false
	jumped = false
	started = Time.get_ticks_usec()
	if layers:
		s.wind = layers.wind.field(s.hero.x,s.hero.y,s.time) if s.fx else 0.0
		if s.lit: s.hero_light = layers.light.sample(room.layout,s)
		if s.fx: layers.wind.advance(room.layout,s)
	player_view.present(room.layout,s)
	pending = capture(t)
	if not live: RenderingServer.render_loop_enabled = pending
	if not pending: return
	current = s
	if layers:
		layers.vista.present(room.layout,s)
		layers.stage.present(room.layout,s)
		if s.lit: layers.light.present(room.layout,s)
		if s.fx: layers.wind.present(room.layout,s)

func emit_frame() -> void:
	if live or not pending: return
	pending = false
	var t: int = current.tick
	var span := Time.get_ticks_usec() - started
	var actor: Dictionary = player_view.evidence()
	var record := {"tick":t, "actor":actor, "center":[current.center.x,current.center.y],
		"hero":[current.hero.x,current.hero.y],"phase":current.phase,"fired":current.fired,
		"jump":current.jump,"landed":current.landed,"render_us":span,
		"texture_bytes":Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED),
		"draws":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"static_bytes":Performance.get_monitor(Performance.MEMORY_STATIC)}
	log_file.store_line(JSON.stringify(record))
	if t%60==0 or t in KEYS: log_file.flush()
	if mode != "bench":
		var shot := root.get_texture().get_image()
		if mode=="film" and t%2==0:
			if shot.save_jpg(folder.path_join("clip/%04d.jpg" % t),.96) != OK: quit(2)
		if mode!="film" or t in KEYS:
			var path := folder.path_join("atlas.png" if atlas else "%04d.png" % t)
			if shot.save_png(path) != OK: quit(2)
	if atlas or (mode=="bench" and t==604) or (mode=="proof" and t==SMALL.back()):
		stop = true
		log_file.flush()
		quit()
