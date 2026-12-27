extends "res://rooms/plains/p06/visual/paint.gd"
## A single casting seen from the side. Keep the scarred drum, dovetailed
## arms and their teeth together. The fixed bearing and sunlight live outside.
const PITCH := TAU/32.
const BLUE := Color("344960")
const DARK := Color("2d4056")
const GREEN := Color("4c6f79")
const PATINA := Color("688789")
const TIN := Color("97a495")
const RUSSET := Color("915b54")
const COPPER := Color("bf805e")
const BEVEL := Color("edb47b")
const BATCH = preload("../causeway_dawn/strokes.gd")
var strokes := BATCH.new()

func _draw() -> void:
	rng.seed = 1476
	for i in 8:
		place(0,0,i*PI*.25)
		_arm(i)
	for i in 32:
		place(0,0,i*PITCH)
		_tooth()
	reset()
	_tire()
	_boss()

func _band(radius: float,width: float,tint: Color) -> void:
	draw_arc(Vector2.ZERO,radius,0,TAU,193,tint,width,true)

func _wear(length: float,left: float,span: float,n: int) -> void:
	for i in n:
		var a := Vector2(left+r(0,length),r(-span,span))
		var b := a+Vector2(r(2,8),r(-1.7,1.7))
		var color := Color(TIN if i%3 else DARK,r(.09,.38))
		strokes.mark([a,a+Vector2(r(-2,2),r(.27,1.1)),b],color)
	strokes.finish(self)

func _arm(index: int) -> void:
	# Recessed web. Deep shoulders flare into two fillets at each end.
	var rim := [Vector2(30,-16),Vector2(49,-19),Vector2(70,-11),Vector2(128,-10),
		Vector2(141,-13),Vector2(166,-32),Vector2(174,29),Vector2(150,16),
		Vector2(136,11),Vector2(78,11),Vector2(62,13),Vector2(33,23)]
	p(rim,DARK)
	line(rim,DARK,.82)
	draw_polygon([Vector2(46,-14),Vector2(75,-9),Vector2(136,-9),
		Vector2(161,-22),Vector2(163,18),Vector2(131,7),
		Vector2(73,7),Vector2(46,14)],[BLUE,GREEN,BLUE,GREEN,BLUE,DARK,GREEN,BLUE])
	line([Vector2(47,-16),Vector2(71,-10),Vector2(134,-9),Vector2(146,-13),
		Vector2(164,-26)],PATINA,2.)
	line([Vector2(47,16),Vector2(70,10),Vector2(133,9),Vector2(154,17)],GREEN,2.)
	# A raised rib breaks short at the bolted joint. No painted daylight
	# between the rib and the inner radius of the tire.
	p([Vector2(52,-6),Vector2(69,-2),Vector2(125,-2),Vector2(146,-5),
		Vector2(157,0),Vector2(132,2),Vector2(70,2),Vector2(56,6)],GREEN)
	l(Vector2(65,-2),Vector2(128,-2),PATINA,1.2)
	slash(Vector2(57,-12),Vector2(r(81,118),-9),.81,TIN)
	_wear(82,57,8,14)
	draw_polygon([Vector2(129,-10),Vector2(138,-11.6),Vector2(138,11.6),Vector2(129,10)],
		[COPPER,BEVEL,RUSSET,COPPER] if index%2==0 else [TIN,PATINA,BLUE,GREEN])
	l(Vector2(137,-11),Vector2(137,11),DARK,1.9)
	_pin(Vector2(148,0),3.7)

func _tooth() -> void:
	var edge := [Vector2(188,-14),Vector2(194,-11),Vector2(209,-9),Vector2(213,-5.8),
		Vector2(213,6.6),Vector2(209,9),Vector2(195,11),Vector2(190,14)]
	p(edge,DARK)
	line(edge,DARK,.82)
	draw_polygon([Vector2(192,-10),Vector2(209,-8),Vector2(211,-5),
		Vector2(211,5),Vector2(208,7),Vector2(192,9)],
		[GREEN,PATINA,PATINA,GREEN,BLUE,BLUE])
	p([Vector2(193,-10.5),Vector2(209,-8.7),Vector2(211,-5.7),Vector2(196,-7)],TIN)
	beam(Vector2(211,5),Vector2(210,-6),1.1,PATINA)
	_wear(8,195,6,4)

func _tire() -> void:
	_band(176,36,DARK)
	# Paired rolled flanges with a blued middle track.
	_band(176,30,BLUE)
	_band(190,4,GREEN)
	_band(191,1.25,TIN)
	_band(186,1.6,DARK)
	_band(176,15,GREEN)
	_band(171,3,BLUE)
	_band(165,7,RUSSET)
	_band(166,4,COPPER)
	_band(167,1.2,BEVEL)
	_band(160,1,GREEN)
	for i in 32:
		var ang := i*PITCH
		var highlight := Color(TIN,r(.14,.4))
		var sweep: float = r(.032,.11)
		draw_arc(Vector2.ZERO,182,ang,ang+sweep,9,highlight,1.65,true)
		draw_arc(Vector2.ZERO,166,ang-sweep,ang+.04,10,Color(BEVEL,r(.14,.8)),1.4,true)
		place(0,0,ang+PITCH*.5)
		if i%4==1:
			box(160,-3,31,6,DARK)
			box(162,-1.8,26,3.6,RUSSET)
			box(164,-1.8,22,1.12,BEVEL)
		else:
			l(Vector2(169,0),Vector2(186,0),BLUE,1.15)
			l(Vector2(172,1.3),Vector2(185,1.3),PATINA,1.)
		# Longitudinal scoring belongs to each segment; it rotates with it.
		draw_set_transform(Vector2.from_angle(ang)*177,ang+PI*.5)
		_wear(19,-13,6,7)
		reset()
		var at := Vector2.from_angle(ang)*177
		_pin(at,4.4 if i%4 else 6.1)
		if i%4==0:
			for side in [-1,1]:
				_pin(Vector2.from_angle(ang+.064*side)*177,2.4)

func _pin(at: Vector2,d: float) -> void:
	dot(at,d,DARK)
	dot(at,d*.71,COPPER)
	dot(at,d*.54,BEVEL)
	dot(at,d*.32,BLUE)

func _boss() -> void:
	dot(Vector2.ZERO,54,DARK)
	_band(50,5,GREEN)
	_band(51,2,PATINA)
	_band(40,13,BLUE)
	_band(46,2,COPPER)
	_band(35,3,RUSSET)
	_band(34,1,BEVEL)
	for i in 8:
		var a := (i+.5)*PI*.25
		_pin(Vector2.from_angle(a)*40,3.75)
		draw_arc(Vector2.ZERO,41,a+.12,a+.43,9,GREEN,3.2,true)
		draw_arc(Vector2.ZERO,49.2,a+.12,a+.43,9,BLUE,1.6,true)
