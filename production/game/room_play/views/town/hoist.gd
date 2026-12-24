extends "brush.gd"
## The car's origin follows its real surface, including after a save or reset.
var lift: WorldMovingPlatform
var release := 0.0

func _ready() -> void:
	lift = session.room.element_runtime.nodes.observation_lift
	# The native rail is top level and ignores its parent's opacity.
	for child in lift.get_children():
		if child is Node2D and child.top_level: child.hide()
	if lift.motion_running: release = 1

func _process(delta: float) -> void:
	release = move_toward(release,float(lift.motion_running),delta*1.8)
	if is_visible_in_tree(): queue_redraw()

func _draw() -> void:
	var deck := Rect2(lift.position-lift.platform_size*.5,lift.platform_size)
	var y := deck.position.y
	var x := deck.get_center().x
	var beam := y-76
	var spoke := (y-800)*.041
	var left := deck.position.x
	var right := deck.end.x
	for u in [left,right]:
		rod(u,10,u,beam,4,DARK)
		rod(u+1,10,u+1,beam,1,HONEY)
		for i in range(100,int(beam),88):
			box(u-3,i,6,7,BEAM)
			box(u-3,i,6,2,HONEY)
		rod(u+1,beam,u+1,y,6,INK)
		rod(u+1,beam,u+1,y,2,HONEY)
		disc(u,y,5,BEAM)
		wheel(u,beam,13,spoke)
	cut([left-14,beam+12,left+5,beam-10,x,beam-23,right-5,beam-10,right+14,beam+12],INK)
	cut([left-10,beam+10,left+6,beam-8,x,beam-20,right-7,beam-9,right+10,beam+10],RED)
	for i in range(-2,3):
		var f := x+i*21
		cut([x+i*10,beam-13,f+9,beam+10,f,beam+10],WINE)
		oval(f,beam+11,11,6,RED)
		rod(f-6,beam+15,f+6,beam+15,2,HONEY)
	rod(left-11,beam+10,right+11,beam+10,3,HONEY)
	disc(x,beam-18,4,HONEY)
	# Shallow sides and a low weave leave the mask visible on the ride.
	for i in 8:
		box(left+i*12,y-13,10,13,Color("b56a44"))
		box(left+i*12,y-10,10,3,HONEY)
	box(left,y-15,deck.size.x,4,DARK)
	draw_rect(deck,INK)
	box(left,y,deck.size.x,4,MINT if lift.motion_running else HONEY)
	box(left,y+6,deck.size.x,8,OAK)
	for i in 8: disc(left+5+i*12,y+10,2,HONEY)
	_lever(x+28,y)
	for call_point in lift.call_points:
		var p := lift.origin+call_point
		_lever(p.x,868 if p.y>650 else 72)
	if release<1:
		var stop := Vector2(958,724).lerp(Vector2(839,810),release)
		rod(839,810,stop.x,stop.y,6,DARK)
		rod(839,810,stop.x,stop.y,3,HONEY)
		disc(stop.x,stop.y,6,BEAM)
		disc(stop.x,stop.y,4,HONEY)
		var h := 23*(1-release)
		box(x-21,beam+15,42,h,WINE)
		box(x-22,beam+15+h,44,4,HONEY)

func _lever(x: float,y: float) -> void:
	var d := -7 if lift.motion_running else 7
	box(x-7,y-14,14,14,INK)
	rod(x,y-8,x+d,y-31,5,DARK)
	rod(x,y-9,x+d,y-31,2,HONEY)
	disc(x+d,y-31,7,INK)
	disc(x+d,y-31,5,MINT if lift.motion_running else RED)
	disc(x+d-1,y-33,2,CREAM)
