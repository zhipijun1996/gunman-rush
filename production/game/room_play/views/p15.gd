extends "p15_bloom.gd"
## The wind stops at the first wet seam. Below it the warm chaff gives way
## to cool spores rising into the underside of the canopy.
var horizon := preload("p15_hollow.gd").new()
var ground := preload("p15_ground.gd").new()
var player: PlayerMotor
var time := 0.0

func attach(s: OrdinaryRoomSession) -> void:
	player = s.player
	ground.read(s)
	horizon.show_behind_parent = true
	add_child(horizon)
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
	horizon.position = Vector2((player.position.x-950)*.047,(player.position.y-500)*.054)
	queue_redraw()

func _draw() -> void:
	_wind()
	_spores()

func _wind() -> void:
	var breeze := 14*sin(time*.71)
	draw_polygon([Vector2(634,-9),Vector2(717,-6),Vector2(1150+breeze,340),Vector2(808+breeze,306)],
		[Color("ffe69d7a"),Color("fff5c383"),Color("fff9da00"),Color("fff3b500")])
	for i in 32:
		var u := fposmod(i*.71+time*.18,1)
		var at := Vector2(685+542*u+29*cos(i),268-96*sin(u*PI)+37*cos(i*1.36)+8*cos(time*4+i))
		draw_line(at,at+Vector2(5+2*sin(i),3*sin(i+time*4)),Color(MILK,.84*sin(u*PI)),2,true)
	for edge: Rect2 in ground.turf:
		for x in range(int(edge.position.x)+4,int(edge.end.x)-4,5):
			var p := Vector2(x,edge.position.y)
			var wave := .5+.5*sin(x*.037-time*3.6)
			var h := (19+12*sin(x*.065)+6*sin(x*.12))*(.64+.32*cos(x*1.77))
			h *= smoothstep(0,35,minf(x-edge.position.x,edge.end.x-x))
			h *= .35+.65*smoothstep(13,45,p.distance_to(player.position))
			if h<1: continue
			var tip := p+Vector2(h*(.31+wave*.77),-h)
			draw_colored_polygon([p-Vector2(4,0),tip,p+Vector2(3,0)],Color("60945d").lerp(Color("c6ca62"),wave))
			if h>14: draw_line(tip,tip+Vector2(6,-3),HONEY,3,true)

func _spores() -> void:
	for origin: Vector2 in ground.lights:
		var phase := time*1.31+origin.x
		var tint := MINT.lerp(VIOLET,.4+.36*cos(phase))
		var gain := .5+.5*sin(phase)
		for j in 5:
			draw_circle(origin,28+18*j,Color(tint,.031*gain))
		for i in 19:
			var f := fposmod(i*.37+time*.23,1)
			var p := origin+Vector2(89*sin(i*1.74)+9*sin(time+i),143*(1-f))
			var light := sin(f*PI)
			draw_circle(p,(1.2+sin(i*7.36)*.7),Color(tint,light*.9),true,-1,true)
			if i%4==0: draw_circle(p,5,Color(tint,light*.11),true,-1,true)
