extends "mason.gd"
## The basket lever sends the car. The rope bells only summon it to an empty dock.
var lift: WorldMovingPlatform
var release := 0.0
var last_pose := Vector3.INF

func _ready() -> void:
	lift = session.room.element_runtime.nodes.observation_lift
	for child in lift.get_children():
		if child is Node2D and child.top_level: child.hide()
	if lift.motion_running: release = 1

func _process(delta: float) -> void:
	release = move_toward(release,float(lift.motion_running),delta*1.8)
	var pose := Vector3(lift.dock_progress,lift.target_dock,release)
	if is_visible_in_tree() and pose!=last_pose:
		last_pose = pose
		queue_redraw()

func _draw() -> void:
	var deck := Rect2(lift.position-lift.platform_size*.5,lift.platform_size)
	var y := deck.position.y
	var x := deck.get_center().x
	var beam := y-76
	var left := deck.position.x
	var right := deck.end.x
	var idle := lift.motion_running and is_equal_approx(lift.dock_progress,float(lift.target_dock))
	for u in [left,right]:
		stroke(u,10,u,beam,4,INDIGO)
		stroke(u+1,10,u+1,beam,1,COPPER)
		for j in range(0,int(beam-11),69):
			box(u-3,j,6,8,LOG)
			box(u-3,j,6,2,GOLD)
			box(u-3,j+5,6,1,COPPER)
		post(u,beam,y,6)
		stroke(u,beam+28,lerpf(u,x,.51),beam+3,3,INDIGO)
		stroke(u+1,beam+28,lerpf(u,x,.51),beam+3,1,COPPER)
		spoke(u,beam,13,(y-800)*.041)
	_canopy(x,beam)
	if release<1:
		var stop := Vector2(958,724).lerp(Vector2(839,810),release)
		stroke(839,810,stop.x,stop.y,6,INK)
		stroke(839,810,stop.x,stop.y,3,GOLD)
		rivet(stop.x,stop.y,5)
		var h := 24*(1-release)
		wash(x-21,beam+15,42,h,BERRY,RED)
		box(x-22,beam+15+h,44,3,GOLD)
		if release<.2:
			rim(x,beam+25,5,2,GOLD)
			box(x-7,beam+25,14,10,INDIGO)
			rivet(x,beam+30)
	_basket(deck,idle)
	for i in lift.call_points.size():
		var p := lift.origin+lift.call_points[i]
		_summon(p.x,868 if p.y>650 else 72,idle and i!=lift.target_dock)

func _canopy(x: float,y: float) -> void:
	patch([x-61,y+11,x-44,y-10,x,y-24,x+44,y-10,x+61,y+11],INK)
	for j in range(-3,3):
		var a := x+j*19
		var b := x+j*14
		var v := y-21+absf(j)*4
		var k := y-21+absf(j+1)*4
		patch([a,y+10,b,v,b+14,k,a+19,y+10],RED if j<0 else ROSE,BERRY)
		patch([a+2,y+9,b+2,v+1,b+8,v+2,a+14,y+9],ROSE if j>=0 else RED,Color("cf3944"))
		patch([a+6,y+9,b+8,v+2,a+8,y+9],Color("ffc38350"))
		stroke(a,y+9,b,v,1.2,OAK)
		oval(a+9.5,y+10,10,7,BERRY)
		oval(a+10,y+10,9,5,RED)
		line([a+1,y+11,a+5,y+15,a+13,y+16,a+18,y+11],1.4,GOLD)
	line([x-58,y+10,x-42,y-10,x,y-22,x+42,y-10,x+58,y+10],1.5,GOLD)
	box(x-59,y+8,118,3,COPPER)
	box(x-59,y+8,118,1,MILK)
	rivet(x,y-21,4)
	for s in [-1,1]:
		var u: float = x+s*55
		stroke(u,y+10,u,y+20,2,INDIGO)
		rivet(u,y+21,2)

func _basket(r: Rect2,idle: bool) -> void:
	var x := r.get_center().x
	var y := r.position.y
	var l := r.position.x
	var w := r.size.x
	box(l,y-14,w,15,INK)
	for i in 3:
		for j in 8:
			var u := l+w*j/8
			wash(u+1,y-13+i*4,w/8-2,4,GOLD if (j+i)%2 else OAK,LOG)
	board(l,y-15,w,3)
	draw_rect(r,INDIGO)
	patch([l+2,y+4,r.end.x-2,y+4,r.end.x-6,y+15,l+6,y+15],LEAF,GREEN)
	box(l,y,w,3,GOLD if not idle else MINT)
	box(l,y,w,1,MILK)
	for j in 6:
		var u := l+6+j*14
		line([u,y+4,u+7,y+14,u+14,y+4],2,OAK)
		rivet(u+7,y+12,1.6)
	for u in [l,r.end.x]:
		rivet(u,y-6,4)
	var a := x+28
	var direction := -1 if lift.target_dock else 1
	var grip := a+direction*7
	box(a-8,y-14,16,14,INDIGO)
	stroke(a,y-8,grip,y-31,6,INK)
	stroke(a+1,y-8,grip+1,y-31,2,GOLD)
	rivet(a,y-7,3)
	dot(grip,y-31,8,INK)
	dot(grip,y-31,6,RED if idle else LOG)
	rim(grip,y-31,6,1.4,GOLD,3.7,6)
	dot(grip+2,y-34,1.9,MILK)
	if idle:
		halo(grip,y-31,17,Color("ff8d5555"))

func _summon(x: float,y: float,lit: bool) -> void:
	post(x,y-38,y,8)
	board(x-9,y-6,18,5)
	stroke(x-2,y-38,x+14,y-38,4,INK)
	stroke(x-2,y-39,x+14,y-39,1.5,GOLD)
	bell(x+10,y-30,7)
	rim(x+10,y-17,5,3,INK)
	rim(x+10,y-17,5,1.5,MINT if lit else COPPER)
	if lit: halo(x+10,y-23,24,Color("8af6c695"))
