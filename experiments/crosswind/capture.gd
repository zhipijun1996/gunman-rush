extends SceneTree
## Capture original gameplay after physics. Never modify motion, damage, or room state.
var folder := OS.get_environment("CW_OUT")
var mode := OS.get_environment("CW_MODE")
var sample_keys := OS.get_environment("CW_KEYS").split(",",false)
var room
var pending := -1
var done := false
var last := -1
var trace: FileAccess
var frames: FileAccess
var start := 0

func _initialize() -> void:
	call_deferred("start_scene")

func start_scene() -> void:
	trace = FileAccess.open(folder.path_join("trace.csv"),FileAccess.WRITE)
	trace.store_line("tick,x,y,cx,cy,vx,vy,grounded,cleared,exit")
	frames = FileAccess.open(folder.path_join("frames.ndjson"),FileAccess.WRITE)
	room = load("res://crosswind/main.tscn").instantiate()
	root.add_child(room)
	current_scene = room
	RenderingServer.render_loop_enabled = false
	process_frame.connect(sample)
	RenderingServer.frame_post_draw.connect(capture)

func sample() -> void:
	if done: return
	var t: int = room.tick - 1
	if t < 0 or last == t: return
	last = t
	var p: Vector2 = room.player.position
	var v: Vector2 = room.player.velocity
	var c: Vector2 = room.camera.position
	trace.store_line("%d,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%d,%d,%d" % [t,p.x,p.y,c.x,c.y,v.x,v.y,int(room.player.is_on_floor()),int(room.mechanics!=null and room.mechanics.cleared),room.exit_id])
	var draw := (mode=="atlas" and t==4) or (mode=="film" and t%2==0) or (mode=="keys" and str(t) in sample_keys) or (mode=="bench" and t>=180 and t<300)
	if mode=="session":
		draw = t%6==0 or room.pilot.index==room.pilot.steps.size()
	if t%60==0: trace.flush()
	RenderingServer.render_loop_enabled = draw
	pending = t if draw else -1
	start = Time.get_ticks_usec()
	done = (mode=="atlas" and t==4) or (room.pilot!=null and room.pilot.done) or (mode=="bench" and t==299) or t>=5998
	if done and not draw: finish()

func capture() -> void:
	if pending<0: return
	var t := pending
	pending = -1
	var span := Time.get_ticks_usec()-start
	var rec: Dictionary = room.player_view.evidence()
	frames.store_line(JSON.stringify({"tick":t,"actor":rec,"post_us":span,"texture_bytes":Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED),"draws":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)}))
	if mode!="bench":
		var im := root.get_texture().get_image()
		if mode=="session":
			if im.save_jpg(folder.path_join("%04d.jpg"%t),.94)!=OK: quit(2)
		elif mode=="film":
			if im.save_jpg(folder.path_join("clip/%04d.jpg"%t),.965)!=OK: quit(2)
		elif im.save_png(folder.path_join("atlas.png" if mode=="atlas" else "%04d.png"%t))!=OK: quit(2)
	if t%60==0: frames.flush()
	if done: finish()

func finish() -> void:
	if room.mechanics:
		FileAccess.open(folder.path_join("events.json"),FileAccess.WRITE).store_string(JSON.stringify(room.mechanics.events))
	trace.flush()
	frames.flush()
	print("end mode=",mode," tick=",last," exit=",room.exit_id," at=",room.player.position)
	for audio_node in root.find_children("*","AudioStreamPlayer*",true,false):
		if audio_node.has_method("stop"): audio_node.stop()
	OS.delay_msec(100)
	quit(3 if last>=5998 else 0)
