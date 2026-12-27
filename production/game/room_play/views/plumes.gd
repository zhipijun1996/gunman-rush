extends Node2D
const Dawn = preload("dawn/room.gd")
const Reeds = preload("dawn/terrace_reeds.gd")
const Finch = preload("../library/finch.gd")
var dawn := false
var hero: Node2D
var bounds: Rect2
var ledges=[]
var room:Node2D
var t:float
func setup(lab,player,_controller,data):
	room=lab
	z_index=-4
	ledges=data.ledges
	set_process(lab.get_meta("capture"))
	var backdrop := room.get_node_or_null("PlayScenery") as Dawn
	if backdrop and data.id == "P03":
		hero = player
		bounds = FixedWorldProvider.rect(data.bounds)
		backdrop.visibility_changed.connect(_select_brush.bind(backdrop))
		_select_brush(backdrop)

func _select_brush(backdrop: Dawn) -> void:
	# F6 also works while paused. Refresh all three canvases on this draw.
	dawn = backdrop.visible
	queue_redraw()
	for node in room.get_children():
		if node is Finch:
			node.dawn = dawn
			node.queue_redraw()

func _process(_dt):
	t=float(room.get_meta("tick"))/60
	queue_redraw()

func bell(p:Vector2,l,scale_factor):
	draw_set_transform(p,0,Vector2.ONE*scale_factor)
	var tip=Vector2(sin(t*3+p.x)*5,l)
	draw_line(Vector2.ZERO,tip,Color("2e4853"),2)
	draw_circle(tip+Vector2(0,11),4,Color("ef903f"))
	draw_circle(tip+Vector2(0,11),2,Color("fff193"))
	draw_set_transform(p+tip*scale_factor,-tip.x*.05,Vector2.ONE*scale_factor)
	var shape=PackedVector2Array([Vector2(-9,8),Vector2(-6,-3),Vector2(-3,-7),Vector2(3,-7),Vector2(6,-3),Vector2(9,8),Vector2(-9,8)])
	draw_colored_polygon(shape,Color("2281a1"))
	draw_polyline(shape,Color("183a54"),2,true)
	draw_line(Vector2(-2,-4),Vector2(-4,3),Color("9bffff"),3,true)
	draw_line(Vector2(-7,6),Vector2(7,6),Color("75f8ff"),2,true)
	draw_set_transform(Vector2.ZERO)

func plume(p:Vector2,side,f):
	var tip=p+Vector2(side*8+3*sin(t*4+p.x),-13)*f
	draw_line(p,tip,Color("6a8245"),1.6,true)
	draw_line(p.lerp(tip,.48),tip,Color("8f774c"),4*f,true)
	draw_line(p.lerp(tip,.56),tip,Color("ffffdb"),3*f,true)

func _draw():
	var field=get_canvas_transform().affine_inverse()*get_viewport_rect()
	if dawn:
		# Before the first tick the canvas may still frame the previous room.
		Reeds.paint(self,t,ledges,bounds if t <= 0 else field,hero)
		return
	for a in ledges:
		if a[1]<field.position.y-40 or a[1]>field.end.y+50:continue
		var side=-1 if int(a[1]) in [2158,2038,1560,1000,808,445,330] else 1
		for i in range(7,int(a[2])-6,12):
			plume(Vector2(a[0]+i,a[1]),side,.52+.35*absf(sin(i*37)))
	for p in [Vector2(272,1440),Vector2(266,808),Vector2(340,1000),Vector2(273,565)]:
		for j in [-1,1]:plume(p+Vector2(j*4,0),j*.45,1.6)
	for p in [Vector2(696,2328),Vector2(948,1467)]:
		var side=1 if p.y==2328 else -1
		for j in 3:bell(p+Vector2(j*21,0),side*[20,38,25][j],1 if j==1 else .76)
