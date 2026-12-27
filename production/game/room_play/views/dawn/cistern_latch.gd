extends "res://rooms/plains/p06/visual/paint.gd"
## P19. A treadle trips two sliding shutters and unfolds a chain of short
## boards below them. The live gate and the deck own their separate end stops.
const Latch = preload("../../library/latch_step.gd")
const MINT = "9bffdc"
const BRASS = "eeaa64"
var latch: Latch
var last_pose: Vector4
var loaded := false
var locked := false

func setup(mechanism: Latch, light: Texture2D) -> void:
	latch = mechanism
	halo = light

func _process(_delta: float) -> void:
	if not is_visible_in_tree(): return
	var plate := latch.plate
	var pose := Vector4(latch.lid.winding_pose,latch.travel,plate.remaining,float(latch.lid.active))
	var supported := latch.step.collision_layer == 1
	if pose == last_pose and loaded == plate.sent_occupied and locked == supported: return
	last_pose = pose
	loaded = plate.sent_occupied
	locked = supported
	queue_redraw()

func _draw() -> void:
	var gate := latch.lid.bounds
	var step := latch.bounds
	var foot := Rect2(latch.plate.position-latch.plate.plate_size*.5,latch.plate.plate_size)
	var left := Vector2(gate.position.x-17,gate.get_center().y)
	var right := Vector2(gate.end.x+17,gate.get_center().y)
	var drum := step.position+Vector2(-13,8)
	var pin := foot.position+Vector2(8,5)
	var u := latch.travel
	# The return line hangs from the other bank. Its eye meets the moving
	# end only when the last fold lies flat.
	_tackle(pin,drum,left,u)
	var eye := Vector2(step.end.x-5,step.get_center().y)
	var end := right.lerp(eye,.19+.81*u)
	l(right,end,"293347",2.6)
	l(right+Vector2.RIGHT,end+Vector2.RIGHT,"ba8864",.8)
	if not locked:
		ring(end,3,DEEP,2.8)
		ring(end,3,BRASS,1)
	_gate(gate,left,right)
	_deck(step,drum,u)
	_plate(foot,pin)

func _tackle(pin: Vector2,drum: Vector2,axle: Vector2,u: float) -> void:
	# The pair of stays carry the reel. The thinner lanyard runs along
	# their inner edge, taking a glint from the shoe up to the capstan.
	var base := Vector2(drum.x-23,axle.y+15)
	var tip := drum+Vector2(-5,0)
	l(base,tip,"3b4350",2)
	l(base+Vector2(0,3),base+Vector2(20,0),DEEP,6)
	dot(base,4,DEEP)
	dot(base,2,BRASS)
	l(drum,axle,DEEP,6.5)
	l(drum,axle,"276267",3.8)
	l(drum+Vector2(2,0),axle+Vector2(2,0),BRASS,1)
	var hook := drum+Vector2(-8,-3)
	for pair in [[pin,hook],[hook,axle-Vector2(10,4)]]:
		var a: Vector2 = pair[0]
		var b: Vector2 = pair[1]
		l(a,b,"322f40",2.8)
		l(a,b,"ad7b62",1)
		for i in 9:
			var q := a.lerp(b,(i+u)/9.)
			l(q,q+a.direction_to(b)*3.2,"d89f69",1.8)
	if u>0 and u<1:
		var ray := pin.lerp(hook,2*u) if u<.5 else hook.lerp(axle,(u-.5)*2)
		glow(ray,26,MINT,.55)
		slash(ray-Vector2(3,-11),ray+Vector2(3,-11),2,MINT)

func _gate(gate: Rect2,left: Vector2,right: Vector2) -> void:
	var open := latch.lid.active
	var turn := latch.lid.winding_pose
	var reach := gate.size.x*.5
	# Unlocking clears the centre immediately. The two shoes wind into
	# their banks without a casing, sill or tread line left across the gap.
	var w := reach if not open else (reach-24)*(1-turn)
	for side in [1,-1]:
		var axle := left if side==1 else right
		draw_set_transform(Vector2(axle.x+side*17,gate.position.y),0,Vector2(side,1))
		if w>.5:
			box(0,0,w,gate.size.y,DEEP)
			# Feed the engraved brass and timber behind the casting. Crop
			# the moving end of the same panel so its grain stays rigid.
			var crop := 340*w/reach
			var tint := Color("87afb8") if open else Color.WHITE
			sprite("crest",Rect2(680-crop,573,crop,162),Rect2(0,0,w,gate.size.y),tint)
			p([Vector2(w-16,21),Vector2(w-1,3),Vector2(w-1,38)],DEEP)
			line([Vector2(w-2,8),Vector2(w-13,21),Vector2(w-2,34)],BRASS,1.8)
			slash(Vector2(w-4,14),Vector2(w-4,28),3,MINT if open else EDGE)
			if open:
				box(0,0,w,6,TIDE)
			else:
				box(0,0,w,1.5,LIGHT)
		# A cast cheek keyed into the rock is the stop for each shutter.
		p([Vector2(-44,3),Vector2(0,0),Vector2(0,38),Vector2(-26,38),Vector2(-44,21)],DEEP)
		box(-40,1,40,3,BRASS)
		box(-40,0,40,1.5,EDGE)
		box(-6,5,6,32,TIDE)
		box(-2,8,2,22,GOLD)
		for y in [7,32]:
			dot(Vector2(-4,y),2.7,DEEP)
			dot(Vector2(-4,y),1.3,BRASS)
		slash(Vector2(-39,7),Vector2(-24,8),1.5,WET)
		slash(Vector2(-40,11),Vector2(-27,12),.8,BRASS)
		reset()
		_winch(axle,15,turn*PI*side,open)
	if open and turn>0 and turn<1:
		for i in 6:
			var drop := Vector2(gate.get_center().x+(i-2.5)*(7+turn*17),gate.end.y+turn*turn*(12+i%3*11))
			slash(drop,drop-Vector2(signf(i-2.5)*3,6),1.3,fade("cefff3",1-turn))

func _winch(a: Vector2,radius: float,angle: float,live: bool) -> void:
	place(a.x,a.y,angle)
	dot(Vector2.ZERO,radius+1,DEEP)
	wheel(Vector2.ZERO,radius)
	reset()
	if live:
		glow(a,radius*1.65,MINT,.27)
		dot(a,radius*.24,DEEP)
		dot(a,radius*.16,MINT)
		dot(a-Vector2(.7,.7),1,LIGHT)
		draw_arc(a,radius-.7,-1.42,.67,12,Color(MINT),1.4,true)

func _deck(step: Rect2,drum: Vector2,u: float) -> void:
	var a := step.position
	var w := step.size.x
	var h := step.size.y
	var width := w/10
	var pitch := width*u
	var drop := width*sqrt(1-u*u)
	var joint := a+Vector2(0,h*.5)
	l(drum,joint,DEEP,7)
	l(drum,joint,BRASS,2)
	if locked:
		box(a.x,a.y,w,h,DEEP)
		sprite("crest",Rect2(92,881,1280,52),step)
		box(a.x,a.y,w,1.5,LIGHT)
		for x: float in [a.x+5,step.end.x-5]:
			var q := Vector2(x,step.get_center().y)
			dot(q,4,DEEP)
			dot(q,2.4,MINT)
			glow(q,14,MINT,.36)
	else:
		# Equal rigid slats fold up behind the reel. Leave the warm,
		# unbroken walking edge off until the last hinge locks.
		var pins: Array[Vector2] = [joint]
		for i in (10 if u>0 else 1):
			var next := joint+Vector2(pitch,drop if i%2==0 else -drop)
			place(joint.x,joint.y,joint.angle_to_point(next))
			box(0,-h*.5,width,h,DEEP)
			sprite("crest",Rect2(92+128*i,881,128,52),Rect2(0,-h*.4,width,h*.8),Color("adbac4"))
			reset()
			joint = next
			pins.append(joint)
		for q in pins:
			dot(q,h*.48,DEEP)
			dot(q,3,TIDE)
			dot(q,1.65,BRASS)
		if u>0:
			glow(joint,21,MINT,.5)
			dot(joint,2.8,MINT)
	_winch(drum,14,-u*PI*1.35,u>.33)

func _plate(foot: Rect2,pin: Vector2) -> void:
	place(foot.position.x,foot.position.y)
	var w := foot.size.x
	var h := foot.size.y
	var center := Vector2(w*.5,h*.5)
	var lamp := MINT if loaded else BRASS
	var inset := 3 if loaded else 0
	box(0,0,w,h,DEEP)
	box(4,1,w-8,4-inset,WET if loaded else GOLD)
	box(1,0,w-2,1.7,MINT if loaded else EDGE)
	for x: float in [8,w-8]:
		box(x-5,1,10,h-1,ROCK)
		dot(Vector2(x,5),3.5,DEEP)
		dot(Vector2(x,5),1.8,lamp)
	for side in [1,-1]:
		var p0 := center+Vector2(side*10,2)
		var p1 := center+Vector2(side*33,2)
		l(p0,p1,TIDE,3)
		l(p0,p1,lamp,1.2)
	p([center+Vector2(-12,0),center+Vector2(0,-5),center+Vector2(12,0),center+Vector2(0,8)],DEEP)
	slash(center+Vector2(-9,0),center+Vector2(9,0),4,lamp)
	dot(center,1.3,LIGHT)
	reset()
	if loaded or latch.plate.sent_active:
		var hold := latch.plate.remaining/maxf(.01,latch.plate.release_hold_s)
		glow(pin,26,MINT,.55*hold)
		glow(foot.get_center(),39,MINT,.52*hold)
