extends "p14_ink.gd"
## Two rotors in the same wind. Only the scenery observes the player.
var horizon := preload("p14_horizon.gd").new()
var valley := preload("p14_valley.gd").new()
var ground := preload("p14_ground.gd").new()
var time := 0.0
var player: PlayerMotor

func attach(s: OrdinaryRoomSession) -> void:
	player = s.player
	for p: Array in s.active_document.entities.quay.properties.points:
		ground.quay.append(FixedWorldProvider.point(p))
	for layer in [horizon,valley]:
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
	if is_visible_in_tree():
		horizon.position.x = (clampf(player.position.x,400,1100)-750)*.19
		queue_redraw()

func _draw() -> void:
	for i in 5:
		var p := Vector2(316+47*i+fposmod(time*24,552),374-27*sin(i*.71)-19*i)
		var wing := Vector2(6,-4*cos(time*5+i))
		draw_polyline([p+Vector2(-wing.x,wing.y),p,p+wing],Color("668482ac"),1.5,true)
	_mill()
	_steam()
	_gear()
	_light()
	_gusts()

func _mill() -> void:
	for i in 4:
		draw_set_transform(MILL,time*.81+i*PI*.5+.36)
		draw_line(Vector2.ZERO,Vector2(46,0),Color("885441"),2,true)
		patch([12,1,45,1,45,10,10,7],Color("ffedb0"))
		draw_line(Vector2(10,7),Vector2(45,10),Color("a05e41"),1.4,true)
		for j in range(13,46,8):
			draw_line(Vector2(j,1),Vector2(j,6+j*.09),Color("ac7249"),1,true)
	draw_set_transform(Vector2.ZERO)
	bolt(MILL,6,Color("94523a"),HONEY)

func _steam() -> void:
	for origin: Vector2 in [Vector2(1149,295),Vector2(1268,208),Vector2(1307,238),Vector2(1430,153)]:
		for i in 19:
			var u := fposmod(time*.26+i/19.0,1)
			var p := origin+Vector2(145*u*u+5*sin(time*2+u*8),-88*(1-exp(-4*u)))
			draw_set_transform(p,-.17,Vector2(1+u*1.8,1))
			draw_circle(Vector2.ZERO,11+16*u,Color(Color("f7e3be"),.58*(1-u)),true,-1,true)
	draw_set_transform(Vector2.ZERO)

func _gear() -> void:
	var face := Color("385365")
	var edge := Color("b67c53")
	for x in [1088,1292]:
		draw_line(HUB,Vector2(x,552),INK,28,true)
	for i in 8:
		draw_set_transform(HUB,i*PI*.25+.28+time*.065)
		patch([32,-22,72,-8,138,-8,173,-24,173,23,138,10,64,11,32,23],INK)
		draw_line(Vector2(44,-4),Vector2(167,-4),face,7,true)
	draw_set_transform(Vector2.ZERO)
	for i in 32:
		draw_set_transform(HUB,i*TAU/32+.28+time*.065)
		draw_rect(Rect2(184,-11,26,22),INK)
		draw_rect(Rect2(190,-11,19,5),face)
	draw_set_transform(Vector2.ZERO)
	draw_arc(HUB,178,0,TAU,176,INK,34,true)
	draw_arc(HUB,179,0,TAU,176,face,21,true)
	draw_arc(HUB,164,0,TAU,176,edge,5,true)
	for i in 32:
		var at := HUB+Vector2.from_angle(i*TAU/32+.28+time*.065)*179
		bolt(at,4,INK,Color("5d7073"))
	bolt(HUB,51,INK,edge)
	draw_arc(HUB,42,0,TAU,84,face,6,true)
	bolt(HUB,25,face,INK)
	bolt(HUB,13,INK,Color("ad7953"))

func _light() -> void:
	draw_polygon([Vector2(635,136),Vector2(813,146),Vector2(1459,535),Vector2(1183,540)],
		[Color("fff6b200"),Color("fff6b200"),Color("ffce7672"),Color("fff9c042")])
	draw_polygon([Vector2(692,193),Vector2(717,198),Vector2(1203,508),Vector2(1130,505)],
		[Color("fff6b200"),Color("fff6b200"),Color("ffdf9040"),Color("fff9c033")])
	for i in 40:
		var u := fposmod(i*.131+time*.163,1)
		var p := Vector2(506+889*u,467+39*sin(i*51)+13*sin(i+4*time)-81*u)
		var dir := Vector2.from_angle(.65*sin(time*5+i))
		draw_line(p,p+dir*(3+i%6),Color(MILK,.87*sin(u*PI)),1.9,true)


# The far rows crest in sequence. Same wind travels into the mill.
func _gusts() -> void:
	for i in 85:
		var x := 501+6*i
		var pulse := .5+.5*sin(x*.024-time*3.1)
		var h := (2+6*pulse)*(1+.48*cos(i*12.31))
		var base := Vector2(x,533-79*smoothstep(486,961,x)+4*sin(i*2.47))
		var tip := base+Vector2(h*1.3,-h)
		draw_line(base,tip,Color("bdbe59"),1.8,true)
		draw_line(tip,tip+Vector2(5,-1),Color(HONEY,.32+pulse*.68),2,true)
	for i in range(0,8,2):
		var a := ground.quay[i]
		var b := ground.quay[i+1]
		for x in range(int(a.x)+3,int(b.x)-6,5):
			var sway := .5+.5*sin(x*.037-time*4)
			var tuft := .5+.5*sin(x*.051+sin(x*.09))
			var h := (8+25*tuft)*(.64+.35*cos(x*1.77))
			h *= smoothstep(0,40,minf(b.x-x,x-a.x))
			if i%4: h *= .39
			var p := Vector2(x,a.y)
			h *= .35+.65*smoothstep(14,51,p.distance_to(player.position))
			if h<1: continue
			var tip := p+Vector2(h*(.38+sway*.64),-h)
			var tint := Color("668d47").lerp(Color("d5cd50"),sway*.6+tuft*.4)
			draw_colored_polygon([p-Vector2(3,0),tip,p+Vector2(3,0)],tint)
			if h>14: draw_line(tip,tip+Vector2(5,-3),HONEY,3,true)
