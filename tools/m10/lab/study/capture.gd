extends Node2D
# Presentation only. Camera read from a prior trace or, for diagnostics, the player.
var actor: PlayerMotor
var folder: String
var full := false
var peek := false
var focus: Vector2
var coin := Vector2.ZERO
var curve := []
var arrived := -1
var tick := -1
var health
var last_written := -1
var step := 2
var take := 116
var previous_hp := 0
var flash := -100
var hud: Node2D

func setup(data,player):
	actor = player
	focus=player.position
	health = actor.get_node("Controller").actor_resources.health
	previous_hp = health.current
	# Update the transform before the scenery reads it for parallax.
	process_priority = -1000
	z_index = 500
	for raw in OS.get_cmdline_user_args():
		if raw.begins_with("frames="): folder = raw.trim_prefix("frames=")
		if raw.begins_with("camera="): curve = JSON.parse_string(FileAccess.get_file_as_string(raw.trim_prefix("camera=")))
		if raw.begins_with("step="): step = int(raw.trim_prefix("step="))
		if raw.begins_with("map="):
			take = int(raw.trim_prefix("map="))
			full = true
	if get_parent().get_meta("coins")==0 and data.get("coins",[]).size(): coin = Vector2(data.coins[0],data.coins[1])
	var win=get_window()
	win.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	if not full:
		var layer=CanvasLayer.new()
		add_child(layer)
		hud=Node2D.new()
		layer.add_child(hud)
		hud.draw.connect(draw_hud)
	RenderingServer.render_loop_enabled = false
	RenderingServer.frame_post_draw.connect(record)

func _process(_delta):
	tick = int(get_parent().get_meta("tick"))
	if tick < 0: return
	RenderingServer.render_loop_enabled = (tick == take) if full else (tick % step == 0)
	peek=get_parent().has_meta("preview")
	if peek: RenderingServer.render_loop_enabled=get_parent().get_meta("preview")
	if not full:
		focus=focus.lerp(actor.position,0.12)
		var center:Vector2=focus
		if curve.size()>tick:
			center = Vector2(curve[tick][0],curve[tick][1])
		center = Vector2(400,225) if curve.is_empty() else center
		var scale_px = get_window().size.x / 800.0
		get_viewport().canvas_transform = Transform2D(0,Vector2.ONE*scale_px,0,(Vector2(400,225)-center)*scale_px)
		if health.current < previous_hp: flash = tick
		previous_hp = health.current
		hud.queue_redraw()
	if get_parent().get_meta("coins") > 0 and arrived < 0: arrived=tick
	queue_redraw()

func record():
	if folder.is_empty() or tick<0 or last_written==tick: return
	if peek:
		if not get_parent().get_meta("preview",false): return
	elif full and tick!=take or not full and tick%step!=0: return
	var img = get_viewport().get_texture().get_image()
	if peek:
		if img.save_jpg(folder+"/.view.jpg",0.985)!=OK or DirAccess.rename_absolute(folder+"/.view.jpg",folder+"/view.jpg")!=OK:
			push_error("Saving observation failed")
	elif full:
		if img.save_png(folder+"/map.png") != OK:
			push_error("Saving room image failed")
	else:
		if img.save_jpg(folder+"/%05d.jpg"%(tick/step),0.985) != OK:
			push_error("Saving video frame failed")
	last_written=tick

func draw_hud():
	var pulse=clampf(1.0-(tick-flash)/23.0,0,1)
	var count=int(health.capacity)
	hud.draw_set_transform(Vector2(22,22),0,Vector2.ONE*get_window().size.x/1280.0)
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
		hud.draw_rect(Rect2(Vector2.ZERO,get_window().size),Color(1,0.25,0.1,pulse*0.65),false,14)

func _draw():
	if tick<0 or coin==Vector2.ZERO: return
	var age=float(tick-arrived)
	if arrived<0:
		draw_circle(coin+Vector2(0,-14),32,Color(1,0.78,0.22,0.10))
		var i=0
		for n in [3,2,1]:
			for j in range(n):
				var c=coin+Vector2((j-(n-1)*0.5)*15,-9-(3-n)*14)
				c.y+=1.1*sin(tick*0.09+i)
				draw_circle(c,8.6,Color("#763720"))
				draw_circle(c,6.9,Color("#ff9f1c"))
				draw_arc(c,5.0,0,TAU,16,Color("#ffed83"),2.0,true)
				draw_circle(c+Vector2(-2.5,-3),1.8,Color.WHITE)
				i+=1
		var q=coin+Vector2(-21,-33)
		var r=6+cos(tick*0.14)*3
		draw_line(q-Vector2(0,r),q+Vector2(0,r),Color.WHITE,2)
		draw_line(q-Vector2(r,0),q+Vector2(r,0),Color.WHITE,2)
	elif age<31:
		for i in range(13):
			var v=Vector2.from_angle(i*TAU/13.0)
			var dist=(age+1)*(1.3+float(i%4)*0.26)
			draw_line(coin+Vector2(0,-22)+v*dist,coin+Vector2(0,-22)+v*(dist+9),Color(1,0.79,0.15,1-age/31),3,true)
