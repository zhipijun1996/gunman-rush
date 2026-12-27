extends "brush.gd"
## The rearmost half of the freight deck is built into the old culvert.
## The tension members land in the same saddles as the cover-plate joints.
const INK := Color("0d132b")
const RIB := Color("233851")
const FACE := Color("396077")
const COPPER := Color("ae5c43")
const CATCH := Color("ffc37d")
var width: float

func _draw() -> void:
	rng.seed = 157
	_vaults()
	_main()
	_girder()
	_sill()

func _vaults() -> void:
	box(0,0,width,478,"131c32")
	for j in 17:
		var y := j*23.+100.
		for i in 8:
			var x := 79.*i+(40 if j%2 else 1)
			box(x,y,77,21,pick(["1b253a","172137","14203a","1d283b"]))
			beam(Vector2(x,y+1),Vector2(x+r(8,58),y+2),1.5,"293b50")
	for x in [222,515]:
		var center := Vector2(x,303)
		dot(center,122,INK)
		box(x-122,303,244,230,INK)
		for i in range(-110,116,15):
			var y := center.y-sqrt(122.*122.-i*i)
			box(x+i,y,9,500-y,"141c34")
			box(x+i,y,3,500-y,"1d2840")
		for radius in [126,137]:
			draw_arc(center,radius,PI,TAU,60,RIB,7,true)
			draw_arc(center,radius+3,PI,TAU,60,"334358",1.4,true)
		for k in 17:
			var at := center+Vector2.from_angle(PI+PI*k/16.)*130.
			dot(at,3,INK)
			dot(at+Vector2(-.6,-.6),1.8,"43506a")
		for side in [-1,1]:
			var foot := center+Vector2(side*130,0)
			box(foot.x-11,303,22,219,RIB)
			box(foot.x-11,303,6,219,"334358")
			box(foot.x-14,298,32,10,"35455d")
	for x: float in [58.,367.]:
		box(x-23,132,46,336,INK)
		box(x-18,132,36,336,"21314b")
		box(x-14,132,4,336,"32506a")
		box(x+7,132,5,336,"142438")
		for h in [166,249,332,415]:
			box(x-24,h,48,9,INK)
			box(x-24,h,48,3,"395069")
			_rivet(Vector2(x-15,h+4),2.7)
			_rivet(Vector2(x+15,h+4),2.7)
	wash(Rect2(0,105,width,113),Color("090e23e1"),Color("090e2300"))
	wash(Rect2(0,204,width,306),Color("060d2400"),Color("060d24c8"))

func _main() -> void:
	# A buried header rises from the basalt in a continuous return bend.
	var turn := Vector2(47,198)
	var end := Vector2(112,493)
	var inlet := Vector2(-72,174)
	var path := PackedVector2Array([Vector2(-113,219)])
	for j in 33: path.append(inlet+Vector2.from_angle(PI+j*PI/64.)*41.)
	for j in 41: path.append(turn+Vector2.from_angle(-PI*.5+j*PI/80.)*65.)
	path.append(end)
	for layer in [[INK,32.,Vector2(3,5)],["22314b",28.,Vector2.ZERO],["6d3c42",21.,Vector2.ZERO],
			["a85842",14.,Vector2(-2,-2)],["d88854",3.,Vector2(-5,-5)],["814049",2.,Vector2(5,5)]]:
		draw_set_transform(layer[2])
		line(path,layer[0],layer[1])
	reset()
	for y in [213,278,363,440]:
		box(91,y-10,42,20,INK)
		box(94,y-9,36,15,RIB)
		box(94,y-9,36,3,FACE)
		box(98,y-7,4,10,"326982")
		for x in [97,126]: _rivet(Vector2(x,y-1),2.)
	var socket := Vector2(-113,218)
	dot(socket,29,"090f23")
	ring(socket,24,"293852",6.)
	ring(socket,21.5,"37536a",1.7)
	ring(socket,16.5,"442936",6.)
	dot(socket,14.5,"171c31")
	for i in 6:
		_rivet(socket+Vector2.from_angle(.23+TAU*i/6.)*24.,2.6)
	for i in 54:
		var q: Vector2 = socket+Vector2.from_angle(r(1.,3.54))*r(18,35)
		beam(q,q+Vector2(r(-12,8),r(6,31)),r(.83,3.35),pick(["12514f","164453","0e303f"]))

	for x in [-47,8,24]:
		box(x,114,11,39,INK)
		box(x+1,116,7,34,RIB)
		box(x+1,116,7,4,FACE)
		_rivet(Vector2(x+4,122),2.1)
	wash(Rect2(0,142,143,349),Color("0b142400"),Color("0b1424b3"))

func _girder() -> void:
	var step := width/7.
	box(0,15,width,95,INK)
	for col in 7:
		var a := Vector2(step*col,0)
		var b := a+Vector2(step,0)
		box(a.x+4,26,step-7,76,"15243d")
		for k in 5:
			var x := a.x+12.+k*13
			box(x-4,32,7,52,"1a2b45")
			box(x-3,33,1.6,55,"223550")
		var head := (a if col%2 else b)+Vector2(0,25)
		var foot := (b if col%2 else a)+Vector2(0,94)
		if col==0: foot.x += 6.
		l(head,foot,INK,18)
		l(head,foot,RIB,10)
		l(head-Vector2(0,5),foot-Vector2(0,5),FACE,2.9)
		l(head+Vector2(0,6),foot+Vector2(0,6),"142038",3.)
		var joint := head.lerp(foot,.5)
		_rivet(joint,2.8)
		box(a.x,27,8,75,INK)
		box(a.x,29,3,73,RIB)
	box(0,19,width,10,INK)
	box(0,21,width,2,RIB)
	box(0,96,width,11,"22384d")
	box(0,96,width,2,FACE)
	box(0,102,width,1,"8c574a")
	for i in 7:
		var x := i*step
		var q := Vector2(x,100)
		p([q+Vector2(-minf(x,17),-7),q+Vector2(0,-22),q+Vector2(18,-7),
			q+Vector2(18,8),q+Vector2(-minf(x,17),8)],INK)
		p([q+Vector2(-minf(x,13),-6),q+Vector2(2,-15),q+Vector2(15,-6),
			q+Vector2(15,6),q+Vector2(-minf(x,13),6)],RIB)
		_rivet(q+Vector2(9,0),3.)
		if i: _rivet(q-Vector2(6,0),3.)
	# Large gussets transfer the weight onto the piers of the two arches.
	for x: float in [58.,367.]:
		p([Vector2(maxf(x-62,0),109),Vector2(x+56,109),Vector2(x+16,154),Vector2(x-22,154)],INK)
		p([Vector2(x-49,109),Vector2(x+43,109),Vector2(x+11,146),Vector2(x-16,146)],RIB)
		l(Vector2(x-46,111),Vector2(x-16,145),FACE,2.2)
		l(Vector2(x+40,111),Vector2(x+13,143),"364f69",1.2)
		box(x-27,143,54,9,"263f56")
		box(x-26,143,52,2,"467183")
		_rivet(Vector2(x,125),5.2)
	box(0,0,9,110,INK)
	box(1,0,6,108,"965445")
	box(1,0,1.5,108,"f8a866")

func _sill() -> void:
	var step := width/7.
	for i in 7:
		var x := i*step
		box(x,0,step,20,INK)
		box(x+.7,0,step-1.4,17,"6d3840")
		box(x+1.7,1,step-3.,13,COPPER)
		box(x+2.,2,step-3.,6,"d57a48")
		box(x+2.,2,step-3.,2,"ffa869")
		beam(Vector2(x+1.4,9),Vector2(x+step*.76,6),1.9,"d87a50")
		for j in 8:
			var q := Vector2(x+r(8,step-21),r(2,14))
			beam(q,q+Vector2(r(4,13),r(-1,.5)),r(.35,.91),pick(["97464672","ffd17a95","f0936187"]))
		l(Vector2(x+.8,.85),Vector2(x+step-.6,.85),"fff5bb",1.85)
		_rivet(Vector2(x+8,9),3.5)
		_rivet(Vector2(x+step-8,9),3.5)
		var clasp := Vector2(x+step*.5,12.)
		if i%2: slash(clasp-Vector2(12,0),clasp+Vector2(10,-.5),1.1,"ffae653d")

func _rivet(q: Vector2,d: float) -> void:
	dot(q+Vector2(.6,.6),d+.7,INK)
	dot(q,d*.79,"8a4f49")
	dot(q-Vector2(.13,.13)*d,d*.49,"da845a")
	dot(q-Vector2(.19,.19)*d,d*.27,CATCH)
