extends "rewards.gd"
## The live 800x450 view follows the motor. Optional offline framing affects only rendering.
const HALF := Vector2(400,225)
var actor: PlayerMotor
var health: HealthState
var focus: Vector2
var bounds: Rect2
var west: bool
var tall: bool
var previous_hp := 0
var flash := -100
var hud: Node2D
var curve: Array
var folder := ""
var take := -1
var step := 1
var offset := 0
var last_written := -1

func setup(data: Dictionary, player: PlayerMotor, options: Dictionary) -> void:
	actor = player
	focus = actor.position
	health = actor.get_node("Controller").actor_resources.health
	previous_hp = health.current
	process_priority = -1000
	setup_rewards(data)
	bounds = FixedWorldProvider.rect(data.bounds)
	west = data.has("shortcut")
	tall = data.view == "terraces"
	curve = options.get("curve",[])
	folder = options.get("frames","")
	offset = options.offset
	step = maxi(1,int(options.get("step",2)))
	take = int(options.get("map",-1))
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	if take < 0:
		var layer := CanvasLayer.new()
		add_child(layer)
		hud = Node2D.new()
		layer.add_child(hud)
		hud.draw.connect(draw_hud)
	else:
		get_viewport().canvas_transform = Transform2D.IDENTITY
	if folder:
		RenderingServer.render_loop_enabled = false
		RenderingServer.frame_post_draw.connect(record)
	else:
		RenderingServer.render_loop_enabled = true

func _process(delta: float) -> void:
	tick = int(get_parent().get_meta("tick"))
	if tick < 0: return
	var frame := tick + offset
	if folder:
		RenderingServer.render_loop_enabled = frame == take if take >= 0 else frame % step == 0
	if take < 0:
		focus = focus.lerp(actor.position,1.0-pow(0.88,delta*60.0))
		var center := actor.position if west else focus
		if frame < curve.size(): center = FixedWorldProvider.point(curve[frame])
		center = center.clamp(bounds.position+HALF,bounds.end-HALF)
		if west:
			if get_parent().get_meta("entry") == "left":
				if actor.position.x < 400: center.x = clampf(actor.position.x,-240,400)
			elif get_parent().get_meta("left_open") and actor.position.x < 0:
				center.x = maxf(-240,400+actor.position.x*1.55)
		var size := Vector2(get_window().size)
		var zoom := maxf(size.x/800.0,size.y/450.0)
		var origin := size/2-center*zoom
		get_viewport().canvas_transform = Transform2D(0, Vector2.ONE*zoom, 0, origin.round() if west else origin)
		if health.current < previous_hp: flash = tick
		previous_hp = health.current
		hud.queue_redraw()
	super(delta)

func record() -> void:
	var frame := tick + offset
	if tick < 0 or last_written == frame: return
	if (frame != take if take >= 0 else frame % step != 0): return
	var image := get_viewport().get_texture().get_image()
	var result := image.save_png(folder+"/map.png") if take >= 0 else image.save_jpg(folder+"/%05d.jpg"%(frame/step),0.985)
	if result != OK:
		push_error("Cannot save frame "+str(frame))
		get_tree().quit(1)
	last_written = frame

func draw_hud():
	var pulse=clampf(1.0-(tick-flash)/23.0,0,1)
	var count=int(health.capacity)
	hud.draw_set_transform((Vector2(22,22)*get_window().size.x/1280.0 if tall else Vector2(22,22)),0,Vector2.ONE*get_window().size.x/1280.0)
	for i in range(count):
		var p=Vector2(i*22+9,9)
		var a=PackedVector2Array([Vector2(-9,-3),Vector2(0,-10),Vector2(9,-3),Vector2(7,6),Vector2(0,11),Vector2(-7,6)])
		for j in range(a.size()): a[j]+=p
		hud.draw_colored_polygon(a,Color("#193847"))
		if i<health.current:
			for j in range(a.size()): a[j]=p+(a[j]-p)*0.72
			hud.draw_colored_polygon(a,Color("#ffebaf").lerp(Color.ORANGE_RED,pulse))
			hud.draw_circle(p+Vector2(-2,-3),2,Color.WHITE)
	if pulse>0:
		hud.draw_set_transform(Vector2.ZERO)
		hud.draw_rect(Rect2(Vector2.ZERO,get_window().size),Color(1,0.25,0.1,pulse*0.65),false,14*get_window().size.x/1280.0 if tall else 14)
