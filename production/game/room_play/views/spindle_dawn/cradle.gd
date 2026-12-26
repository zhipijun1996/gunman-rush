extends "framed.gd"
## Open trusses behind the two bridge halves. The load travels down
## the oblique chain, through the quay and out of the grating below.
var center: Vector2

func _draw() -> void:
	_track()
	_support()
	_sluice()

func _support() -> void:
	for s: int in [-1,1]:
		var root := center+Vector2(0,76)
		var toe := Vector2(644 if s<0 else 1165,597)
		var last := root
		for j in 5:
			var k := (j+1)/5.
			var knot := root.lerp(toe,k)
			var cap := Vector2(knot.x,597)
			if j>0:
				l(cap,last,"3b5764",5.)
				l(cap,last,"728785",1.8)
			if j<4: metal(knot,cap,7.)
			last = knot
		metal(root,toe,12.)
		for j in range(1,6):
			var knot := root.lerp(toe,j*.2)
			pin(knot,6.)
	# The rotating inner race remains visible around the stationary face plate.
	for angle in [1.04,PI-1.04]:
		var v := Vector2.from_angle(angle)
		metal(center+v*28,center+v*70,19)
		pin(center+v*67,8.)
	var a := center
	dot(a,40,INK)
	dot(a,37,JADE)
	ring(a,35,STEEL,4.)
	ring(a,37,COPPER,2.7)
	arc(a,38,-3.,-1.,SUN,1.35)
	dot(a,28,STEEL)
	ring(a,28,INK,3.)
	for i in 8:
		var r := Vector2.from_angle(TAU*i/8.)
		pin(a+r*32,3.3)
		slash(a+r*13,a+r*26,4.,BRASS,3.)
		beam(a+r*22,a+r*15,1.9,SUN)
	pin(a,15.)
	# The lower journal drives the tilting fork above the tread.
	metal(a-Vector2(0,35),Vector2(892,506),13)
	for y in [522,562]:
		box(882,y,21,9,INK)
		box(884,y+2,17,4,COPPER)
		box(884,y+2,13,1.7,SUN)

func _track() -> void:
	var path := PackedVector2Array()
	for q in Feed.STOPS.slice(0,4): path.append(q+Vector2(0,27))
	for j in range(1,3):
		var a := path[j-1]
		var b := path[j]
		var n := (a-b).normalized().orthogonal()
		l(a,b,"40536b",12.)
		l(a,b,"587580",9.)
		l(a+n*4,b+n*4,"e2a771",1.6)
		l(a-n*4,b-n*4,"af805c",1.6)
		for k in 12:
			var at := a.lerp(b,k/12.)
			l(at+n*5,at-n*5,"3a4359",5.8)
			dot(at,2.4,"c69665")
			dot(at-Vector2(0,.8),1.2,"f6c885")
	for j in [1,2]:
		var at := path[j]
		dot(at,14,"4c4756")
		dot(at,11,"af7358")
		dot(at,9,"556574")
		pin(at,5.5)
	# The vertical chute is behind the pier. It shares the same waterline.
	wash(1481,771,69,206,"344c62","547280",true)
	for x in [1483,1506,1532]:
		wash(x,769,11,203,"273856","80958c",true)
		box(x+2,769,2,204,"aa7959")
	for j in 6:
		var y := 794+j*29
		l(Vector2(1486,y),Vector2(1550,y+14),"36465a",7)
		l(Vector2(1486,y-2),Vector2(1550,y+12),"be905e",1.6)

func _sluice() -> void:
	box(1472,937,84,98,INK)
	wash(1477,941,73,91,"293047","344e58")
	for x in range(1480,1550,12):
		box(x,944,8,85,INK)
		box(x+2,944,1.7,85,"6a5651")
	for y in [934,1023]:
		box(1469,y,85,17,INK)
		wash(1472,y+2,82,11,JADE,STEEL)
		box(1472,y+2,77,2.5,COPPER)
		box(1474,y+2,51,1.2,SUN)
		for x in [1478,1538]: pin(Vector2(x,y+8),4.)
	for y in [957,1014]:
		dot(Vector2(1477,y),14,INK)
		dot(Vector2(1477,y),11.5,JADE)
		ring(Vector2(1477,y),10.6,COPPER,2.3)
		pin(Vector2(1477,y),5.)
