extends "paint.gd"
## One continuous braided line links the two forks. Both drums turn by the
## measured travel of the carriers, so a blocked lift or a jump stops the rope.
const WEST := Vector2(283,1980)
const EAST := Vector2(608,1980)
const RAD := 32.0
const FORK := 63.0
enum Part { WEST_STAY, EAST_STAY, CORD, WEST_DRUM, EAST_DRUM, WEST_PAN, EAST_PAN }
var part: Part
var pose := Vector4.INF

func _process(_delta: float) -> void:
	if part == Part.WEST_STAY or part == Part.EAST_STAY or not is_visible_in_tree(): return
	var rig: Node = mill.rig
	var next := Vector4(rig.d,0,0,0)
	if part == Part.WEST_PAN or part == Part.EAST_PAN:
		next.y = rig.rider
		next.z = minf(rig.pressed,Plan.LOAD_DELAY)
		next.w = mill.session.player.position.x if rig.rider else 0
	if next != pose:
		pose = next
		queue_redraw()

func _draw() -> void:
	var rig: Node = mill.rig
	var left: Vector2 = rig.drive.carriers[1].position-Vector2(0,1)
	var right: Vector2 = rig.drive.carriers[0].position-Vector2(0,1)
	var press := smoothstep(0,Plan.LOAD_DELAY,rig.pressed)
	match part:
		Part.WEST_STAY: _stay(Vector2(320,1493),WEST)
		Part.EAST_STAY: _stay(Vector2(481,1488),EAST)
		Part.CORD: _braid(left-Vector2(0,FORK),right-Vector2(0,FORK))
		Part.WEST_DRUM: _drum(WEST,rig.d/RAD)
		Part.EAST_DRUM: _drum(EAST,rig.d/RAD)
		Part.WEST_PAN: _pan(left,rig.rider == -1,press)
		Part.EAST_PAN: _pan(right,rig.rider == 1,press)

func _stay(socket: Vector2, drum: Vector2) -> void:
	var axis := socket.direction_to(drum)
	var normal := axis.orthogonal()
	for side: int in [-1,1]:
		var offset := normal*side
		l(socket+offset*5,drum+offset*8,Color("46535d"),2.3)
		l(socket+offset*4,drum+offset*7,Color("c09b72"),.8)
	l(socket-axis*10,socket+axis*17,IRON,18)
	l(socket-axis*7,socket+axis*14,VERDIGRIS,13)
	l(socket+axis*9-normal*9,socket+axis*9+normal*9,COPPER,3)
	bolt(socket,4)
	l(drum-axis*46,drum,IRON,24)
	l(drum-axis*42,drum,VERDIGRIS,19)
	l(drum-axis*42-normal*10,drum-axis*42+normal*10,COPPER,3)
	bolt(drum-axis*36,2.4)

func _braid(start: Vector2, end: Vector2) -> void:
	var path := PackedVector2Array([start])
	for center: Vector2 in [WEST,EAST]:
		if center == EAST:
			# Let the rope's own weight bow the span slightly between drums.
			for j in range(1,16):
				var t := j/16.0
				path.append(WEST.lerp(EAST,t)+Vector2(0,-RAD+26*t*(1-t)))
		var a := PI if center==WEST else PI*1.5
		for i in 13: path.append(center+Vector2.from_angle(a+i*PI/24)*RAD)
	path.append(end)
	line(path,IRON,5.8)
	line(path,OXIDE,3.9)
	line(path,Color("dca064"),2.2)
	var distance := 0.0
	for i in path.size()-1:
		var a := path[i]
		var b := path[i+1]
		var u := a.direction_to(b)
		var size := a.distance_to(b)
		# Index collars from the moving west fork, including the quadrants.
		while distance < size:
			var eye := a+u*distance
			var n := u.orthogonal()*1.75
			l(eye-n,eye+n+u*1.7,OXIDE,2.6)
			l(eye-n+u*2.4,eye+n+u*4.1,CREAM,1.4)
			distance += 17.5
		distance -= size

func _drum(center: Vector2, phase: float) -> void:
	ring(center,24,INK,11)
	ring(center,25,COPPER,5)
	rim(center,27,3,5.3,CREAM,1.7)
	rim(center,24,.23,2.73,OXIDE,2)
	for i in 7:
		var angle := phase+i*TAU/7
		var dir := Vector2.from_angle(angle)
		var n := dir.orthogonal()
		var hub := center+dir*8
		var tip := center+dir*24
		l(hub,tip,INK,6)
		l(hub+n,tip+n,COPPER,2)
		l(hub+n,tip+n-dir*4,HONEY,1)
		if i==0: bolt(center+dir*25,4.1)
		else: dot(center+dir*25,1.4,INK)
	dot(center,11,INK)
	ring(center,8.4,COPPER,2)
	bolt(center,5.5)

func _pan(at: Vector2, loaded: bool, press: float) -> void:
	draw_set_transform(at)
	var joint := Vector2(0,-FORK)
	var force := press if loaded else 0.0
	for s: int in [-1,1]:
		var edge := Vector2(s*87,4)
		var v := edge.direction_to(joint)
		# A fine, dark sling leaves the mask and boots legible in front.
		l(edge,joint,IRON,5)
		l(edge+Vector2.UP,joint+Vector2.UP,Color("d1925e"),1.5)
		for end: Vector2 in [edge,joint]:
			var sign_v := v if end==edge else -v
			var a := end+sign_v*9
			var b := end+sign_v*21
			l(a,b,INK,8)
			l(a,b,COPPER,5)
			l(a,b-sign_v*4,HONEY,1.6)
	plate([-6,-FORK-9,6,-FORK-9,10,-FORK+1,0,-FORK+13,-10,-FORK+1],INK)
	plate([-4,-FORK-7,4,-FORK-7,7,-FORK+1,0,-FORK+10,-7,-FORK+1],
		VERDIGRIS.lerp(HONEY,force),IRON.lerp(OXIDE,force))
	bolt(joint,4)
	plate([-100,0,100,0,100,11,88,21,48,21,25,26,-25,26,-48,21,-88,21,-100,11],INK)
	plate([-97,4,97,4,97,10,86,18,-86,18,-97,10],COPPER,OXIDE)
	plate([-76,11,76,11,72,17,-72,17],IRON)
	box(-72,12,144,1,VERDIGRIS)
	box(-98,.8,196,6,HONEY)
	box(-98,1,196,1.7,CREAM)
	box(-83,6,166,2,COPPER)
	for i in range(-3,4):
		var x := i*24
		plate([x-10,2,x+11,2,x+8,5,x-12,5],Color("ffefaf"),Color("d6824c"))
		box(x+11,2,1.3,5,OXIDE)
	for s: int in [-1,1]:
		var x := 87*s
		plate([x-7,0,x+7,0,x+8,12,x,20,x-8,12],INK)
		box(x-5,1,10,2,HONEY)
		bolt(Vector2(x,10),4.8)
		var rise := 3*force
		plate([0,7+rise,54*s,15,36*s,16,13*s,23,0,24],INK)
		plate([s*6,11+rise,49*s,15,s*14,18+rise],COPPER,HONEY)
		stripe([s*9,19+rise,s*28,18,s*16,22],VERDIGRIS,1.5)
	bolt(Vector2(0,16+3*force),5)
	if loaded:
		box(-77,1,154,3,CREAM)
		var x := clampf(mill.session.player.position.x-at.x,-95,95)
		oval(Vector2(x,1),15,2.4,Color("21182fb5"))
		glow(joint,23,HONEY,force*.46)
		dot(joint,3.2,CREAM)
	reset()
