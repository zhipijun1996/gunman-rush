extends Node2D
## A gravity shutter rides in a timber lifting tower. Geometry and drawing
## share the same leaf edge and the same optional upper locking cable.
const TIMBER := preload("res://assets/scenery/plains_trail/mill_timber_bent.png")
const BOARD := preload("res://assets/underworld_plains/mechanisms/weigh_tray_board.png")
const ROPE := preload("res://assets/underworld_plains/mechanisms/rigging_hemp.png")
const FALL_SECONDS := 0.38
const HOIST_SECONDS := 0.62
const DUST_SECONDS := 0.32
var box: Rect2
var opening: float
var cable_length: float
var controller: PlayerController
var leaf: StaticBody2D
var cable: StaticBody2D
var travel := 0.0
var opening_requested := true
var warning := false
var warning_age := 0.0
var impact_age := DUST_SECONDS

func collider(label: String, rect: Rect2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name = label
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	body.add_child(shape)
	add_child(body)
	fit(body,rect)
	return body

func fit(body: StaticBody2D, rect: Rect2) -> void:
	body.collision_layer = 1 if rect.size.y > 0.0 else 0
	body.position = rect.get_center()
	var part := (body.get_child(0) as CollisionShape2D).shape as RectangleShape2D
	part.size = Vector2(rect.size.x,maxf(.1,rect.size.y))

func configure(bounds: Rect2, tether: float) -> void:
	box = bounds
	cable_length = tether
	opening = minf(208.0,box.size.y-16.0)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# The thick head is always solid. Passing the open gate is done underneath.
	var mouth := box.end.y-opening
	collider("Lintel",Rect2(box.position.x,mouth-15.0,box.size.x,15))
	if mouth-15>box.position.y:
		collider("Mast",Rect2(roundf(box.get_center().x)-4,box.position.y,8,mouth-15-box.position.y))
	leaf = collider("SlidingLeaf",leaf_rect())
	if cable_length>0.0: cable = collider("UpperCable",cable_rect())
	set_physics_process(false)

func leaf_rect() -> Rect2:
	return Rect2(box.position.x,box.end.y-opening,box.size.x,roundf(opening*travel))

func cable_rect() -> Rect2:
	var length := roundf(cable_length*travel)
	return Rect2(roundf(box.get_center().x)-2,box.position.y-length,4,length)

func arm() -> void:
	warning = true
	warning_age = 0.0
	set_physics_process(true)
	queue_redraw()

func request(open: bool) -> void:
	opening_requested = open
	warning = false
	set_physics_process(true)
	queue_redraw()

func seated() -> bool:
	return not opening_requested and travel>=1.0

func _physics_process(delta: float) -> void:
	if warning:
		warning_age += delta
		queue_redraw()
		return
	var target := 0.0 if opening_requested else 1.0
	if travel!=target:
		# Squaring a linear fall phase gives a visibly accelerating drop.
		var prior := travel
		travel = move_toward(travel,0.0,delta/HOIST_SECONDS) if opening_requested else pow(minf(1.0,sqrt(travel)+delta/FALL_SECONDS),2.0)
		if not opening_requested and is_instance_valid(controller):
			var player_shape := controller.motor.get_node("CollisionShape2D") as CollisionShape2D
			var occupied: Rect2 = (global_transform.affine_inverse()*player_shape.global_transform)*player_shape.shape.get_rect()
			if leaf_rect().intersects(occupied) or (cable and cable_rect().intersects(occupied)):
				travel = prior
				return
		fit(leaf,leaf_rect())
		if cable: fit(cable,cable_rect())
		if not opening_requested and travel==1.0: impact_age=0.0
	impact_age = minf(DUST_SECONDS,impact_age+delta)
	queue_redraw()
	if travel==target and impact_age>=DUST_SECONDS: set_physics_process(false)

func column(x:float,top:float,bottom:float,source:Rect2,tint:=Color.WHITE) -> void:
	var y:=top
	while y<bottom:
		var slice:=source
		slice.size.y=minf(bottom-y,source.size.y)
		draw_texture_rect_region(TIMBER,Rect2(Vector2(x,y),slice.size),slice,tint)
		y+=slice.size.y

func spar(from: Vector2, to: Vector2, width: float, tint: Color) -> void:
	var length:=from.distance_to(to)
	if length<1: return
	draw_set_transform(from.round(),(to-from).angle()-PI*.5)
	column(-width*.5,0,length,Rect2(16,57,width,59),tint)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	var left:=roundf(box.position.x)
	var head:=roundf(box.end.y-opening)
	var center:=roundf(box.get_center().x)
	var bottom:=roundf(box.end.y)
	# Grounded guides keep reading as the same frame while the aperture clears.
	for side: float in [left-7.0,box.end.x-1.0]:
		column(side,head-5,bottom-4,Rect2(15,60,8,56),Color("bcb3a2"))
		draw_texture_rect_region(TIMBER,Rect2(side-5,bottom-17,20,17),Rect2(11,195,20,17))
	# A solid, narrow central mast carries the upper locking line; the open
	# timber A-frame and opposed guy ropes reveal the sky between its limbs.
	var crown:=Vector2(center,box.position.y+3)
	var stock:=head-12.0
	if stock>crown.y:
		column(center-4,crown.y,stock,Rect2(15,60,8,56))
	if stock-crown.y>22.0:
		var span:=minf(34.0,box.size.x*.65+8)
		for side:float in [-1.0,1.0]:
			var toe:=Vector2(center+side*span,stock)
			var cap:=crown+Vector2(side*3.0,7)
			spar(cap,toe,5.0,Color("c1b8a8"))
			var levels:=maxi(1,roundi((stock-crown.y)/90))
			for level in levels:
				var a:=float(level)/levels
				var b:=float(level+1)/levels
				var joint:=cap.lerp(toe,b)
				var inner:=Vector2(center,lerpf(cap.y,toe.y,a))
				spar(inner,joint,2.0,Color("c5ae80"))
				if level<levels-1: spar(Vector2(center,joint.y),joint,3.0,Color("dcc7a5"))
			spar(crown+Vector2(0,12),Vector2(center+side*(box.size.x*.5+4),head+10),1.0,Color("c5ae80"))
		BellGateArt.stamp_scaled_wheel(self,crown+Vector2(0,3),Vector2(17,17))
	# The sill projects onto the adjacent bank to support a post at a drop.
	draw_texture_rect_region(TIMBER,Rect2(left-17,bottom-6,box.size.x+34,6),Rect2(37,30,box.size.x+34,6))
	if cable_length>0.0:
		var tie:=cable_rect()
		var y:=tie.position.y
		while y<box.position.y:
			var h:=minf(6.0,box.position.y-y)
			draw_texture_rect_region(ROPE,Rect2(tie.position.x,y,4,h),Rect2(0,0,3,h)); y+=h
	var leaf_box:=leaf_rect()
	# The same boards emerge bottom first, passing behind the fixed lintel.
	var y:=leaf_box.end.y
	while y>head:
		var h:=minf(13.0,y-head)
		var at:=left
		while at<box.end.x:
			var w:=minf(32.0,box.end.x-at)
			draw_texture_rect_region(BOARD,Rect2(at,y-h,w,h),Rect2(0,13-h,w,h))
			at+=w
		y-=h
	if leaf_box.size.y>2:
		draw_texture_rect_region(TIMBER,Rect2(left,leaf_box.end.y-3,box.size.x,3),Rect2(49,30,box.size.x,3))
	draw_texture_rect_region(TIMBER,Rect2(left-15,head-16,box.size.x+30,16),Rect2(42,23,box.size.x+30,16))
	var turn := travel*TAU + (0.10*sin(warning_age*43.0) if warning else 0.0)
	draw_set_transform(Vector2(center,head-11),turn)
	BellGateArt.stamp(self,BellGateArt.WHEEL,-BellGateArt.WHEEL.size*.5)
	draw_set_transform(Vector2.ZERO)
	if warning:
		var pulse:=0.5+0.5*sin(warning_age*23.0)
		draw_rect(Rect2(left-3,head-16,5,5),Color("bb702c").lerp(Color("ffd782"),pulse))
	if impact_age<DUST_SECONDS:
		var t:=impact_age/DUST_SECONDS
		for side:float in [-1.0,1.0]:
			for i:int in 6:
				var at:=Vector2(center+side*(box.size.x*.5+(6+i*3)*t),bottom-2-sin(t*PI)*(2+i))
				draw_rect(Rect2(at.round(),Vector2(3,2)),Color(.69,.53,.34,(1-t)*.8))
