extends Node2D
## The live 800x450 view follows the motor. Optional offline framing affects only rendering.
const HALF := Vector2(400,225)
var actor: PlayerMotor
var health: HealthState
var focus: Vector2
var bounds: Rect2
var west: bool
var tall: bool
var coin := Vector2.ZERO
var coin_amount := 0
var gear := Vector2.ZERO
var gear_taken := -1
var arrived := -1
var tick := -1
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
	z_index = 500
	bounds = FixedWorldProvider.rect(data.bounds)
	west = data.has("shortcut")
	tall = data.view == "terraces"
	curve = options.get("curve",[])
	folder = options.get("frames","")
	offset = options.offset
	step = maxi(1,int(options.get("step",2)))
	take = int(options.get("map",-1))
	if get_parent().get_meta("coins") == 0 and data.has("coins"):
		coin = FixedWorldProvider.point(data.coins)
		coin_amount = data.coin_amount
	if get_parent().get_meta("gear") == 0 and data.has("gear"): gear = FixedWorldProvider.point(data.gear)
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
	if get_parent().get_meta("gear") > 0 and gear_taken < 0: gear_taken = tick
	if get_parent().get_meta("coins") > 0 and arrived < 0: arrived = tick
	queue_redraw()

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

func _draw():
	if tick<0: return
	if gear!=Vector2.ZERO: draw_gear()
	if coin==Vector2.ZERO: return
	var age=float(tick-arrived)
	if arrived<0:
		draw_circle(coin+Vector2(0,-14),32,Color(1,0.78,0.22,0.10))
		var i=0
		for n in ([3,2,1] if coin_amount == 6 else [3,2]):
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

func draw_gear():
	var p:=gear+Vector2(0,-23)
	if gear_taken>=0:
		var age:=float(tick-gear_taken)
		if age>=37: return
		for i in 12:
			var u:=Vector2.from_angle(i*TAU/12.0)
			draw_line(p+u*age*1.8,p+u*(age*1.8+9),Color(.96,1,.8,1-age/37.0),3,true)
		return
	if not get_parent().get_meta("W"):
		var teeth:=PackedVector2Array()
		for i in 32:
			teeth.append(p+Vector2.from_angle(i*TAU/32)*(13.5 if i%4<2 else 10.0))
		draw_colored_polygon(teeth,Color("b79252"))
		teeth.append(teeth[0])
		draw_polyline(teeth,Color("674e35"),1.8,true)
		draw_arc(p,7,0,TAU,24,Color("d7b475"),1.5,true)
		draw_circle(p,5,Color("485656"))
		return
	p.y+=2.3*sin(tick*.063)
	var pulse:=pow(.5+.5*cos(tick*.088),4)
	for i in 5:
		draw_circle(p,(i+1)*7.0,Color(1,.89,.5,.056+.024*pulse))
	var rim:=PackedVector2Array()
	for i in range(32):
		rim.append(p+Vector2.from_angle(i*TAU/32+tick*.009)*(18 if i%4<2 else 13))
	draw_colored_polygon(rim,Color("f1ad44"))
	rim.append(rim[0])
	draw_polyline(rim,Color("653b29"),2.2,true)
	draw_arc(p,10.5,0,TAU,32,Color("fff49a"),3,true)
	draw_circle(p,7,Color("284d5a"))
	draw_circle(p,4,Color("aef9e9"))
	p+=Vector2(10,-10)
	var l:=9.0+pulse*13
	var gleam:=PackedVector2Array()
	for i in 8:
		gleam.append(p+Vector2.from_angle(i*TAU/8)*(l if i%2==0 else 3.0)*Vector2(.69,1))
	draw_colored_polygon(gleam,Color("ffffec"))
