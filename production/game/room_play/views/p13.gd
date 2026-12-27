extends "p14_ink.gd"
## Warm light above the break, cool water and exposed roots below.
const PULLEY := Vector2(708,604)
var ground := preload("p13_ground.gd").new()
var farm := preload("p13_farm.gd").new()
var horizon := preload("p13_horizon.gd").new()
var ravine := preload("p13_ravine.gd").new()
var player: PlayerMotor
var time := 0.0

func attach(s: OrdinaryRoomSession) -> void:
	player = s.player
	farm.spindle = Vector2(710,404)
	ground.read(s)
	for layer in [horizon,farm,ravine]:
		layer.show_behind_parent = true
		add_child(layer)
	add_child(ground)
	visibility_changed.connect(_refresh)
	_refresh()

func select(geometry: bool) -> void:
	visible = not geometry

func _process(delta: float) -> void:
	time += delta
	_refresh()

func _refresh() -> void:
	if not is_visible_in_tree(): return
	horizon.position.x = (clampf(player.position.x,400,1350)-875)*.16
	farm.time = time
	if player.position.y<1090: farm.queue_redraw()
	queue_redraw()

func _draw() -> void:
	_rigging()
	_grass()
	_spray()

func _rigging() -> void:
	for side in [-1,1]:
		var foot := PULLEY+Vector2(side*90,159)
		var cord := PackedVector2Array([PULLEY+Vector2(side*90,0),foot,Vector2(708+side*90,894)])
		var guy := PackedVector2Array([foot,Vector2(708+side*201,897)])
		for run in [cord,guy]:
			draw_polyline(run,Color("78563e"),9,true)
			draw_polyline(run,Color("f2c576"),5,true)
	for j in 8:
		draw_set_transform(PULLEY,j*PI*.25+.31)
		patch([9,-8,32,-4,69,-4,85,-13,85,13,69,5,32,5,9,8],Color("997048"))
		draw_line(Vector2(15,-2),Vector2(82,-2),HONEY,4,true)
	draw_set_transform(Vector2.ZERO)
	draw_arc(PULLEY,84,0,TAU,96,Color("93603e"),21,true)
	draw_arc(PULLEY,83,0,TAU,96,Color("e5aa57"),12,true)
	draw_arc(PULLEY,91,PI,TAU,64,Color("ffe391"),6,true)
	bolt(PULLEY,23,Color("685344"),Color("d49857"))
	bolt(PULLEY,9,Color("866143"),MILK)

func _grass() -> void:
	for cap: Rect2 in ground.caps:
		var y := cap.position.y
		if absf(y-player.position.y)>460 and get_viewport_rect().size.y<1200: continue
		var depth := smoothstep(830,2000,y)
		for x in range(int(cap.position.x)+4,int(cap.end.x)-4,6):
			var sway := .5+.5*sin(x*.052-time*(4-depth*3))
			var h := (19+12*sin(x*.051+y))*(.66+.33*cos(x*.79))*(1-.42*depth)
			var p := Vector2(x,y)
			h *= smoothstep(0,36,minf(x-cap.position.x,cap.end.x-x))
			h *= .28+.72*smoothstep(8,52,p.distance_to(player.position))
			if h<1: continue
			var tip := p+Vector2(h*(.35+sway*.65)*(1-depth),-h)
			var tint := Color("79a551").lerp(Color("dfc350"),sway*.75).lerp(Color("7bb59e"),depth)
			draw_colored_polygon([p-Vector2(4,0),tip,p+Vector2(3,0)],tint)
			if h>14: draw_line(tip,tip+Vector2(5,-3),HONEY.lerp(Color("a7ceba"),depth),3,true)

func _spray() -> void:
	for i in 38:
		var f := fposmod(i*.37+time*.13,1)
		var p := Vector2(264+1423*f,775-343*f+41*sin(i*51)+21*sin(i+time*3))
		draw_line(p,p+Vector2(6,3*sin(i+time*7)),Color(MILK,.79*sin(f*PI)),2,true)
	for i in 52:
		var f := fposmod(i*.42+time*.19,1)
		var p := Vector2(774+346*sin(i*3.27)+8*sin(time+2*i),954+1100*absf(cos(i))+115*f)
		draw_line(p,p+Vector2(0,6*f),Color(Color("bde6d8"),.45*sin(f*PI)),1.5,true)
