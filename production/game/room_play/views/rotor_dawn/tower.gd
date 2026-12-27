extends "res://rooms/plains/p06/visual/paint.gd"
## White lime, apricot tile and a timber gallery, set into the far field.
const CLAY := Color("b46a5b")
const FRAME := Color("876266")
const SHADE := Color("76616a")
const OCHRE := Color("c7926d")
const MILK := Color("ffebb5")
const TRIM := Color("eda877")

func _draw() -> void:
	var waist := Vector2(15,5)
	var base := Vector2(24,83)
	draw_polygon([Vector2(-15,5),waist,base,Vector2(-24,83)],
		[Color("fff1bc"),Color("caa07a"),Color("98817d"),Color("ffc994")])
	draw_polygon([Vector2(3,5),waist,base,Vector2(6,83)],
		[OCHRE,SHADE,SHADE,Color("b18a78")])
	line([Vector2(-15,6),Vector2(-24,83)],MILK,1.45)
	l(Vector2(14,6),Vector2(23,80),SHADE,1.5)
	p([Vector2(-15,7),Vector2(15,7),Vector2(16,15),Vector2(-15,10)],Color("8f545960"))
	for i in [15,26,51,58,65]:
		var x: float = -12.+3.8*cos(i)
		l(Vector2(x-2,i),Vector2(x+2,i),Color("ba826470"),1.)
		l(Vector2(x+1,i+1.6),Vector2(x+3,i+1.6),Color("ba826470"),1.)
	for pos in [Vector2(-4,19),Vector2(10,20),Vector2(-13,50),Vector2(11,50)]:
		_arch(pos,2.2,8)
	_arch(Vector2(-3,59),5.5,18)
	box(-22,76,45,5,FRAME)
	box(-22,75,45,1.4,OCHRE)
	_gallery()
	_roof()

func _arch(q: Vector2,w: float,h: float) -> void:
	dot(q,w,SHADE)
	box(q.x-w,q.y,w*2,h,SHADE)
	draw_arc(q,w+.9,-PI,0,10,OCHRE,1.35,true)
	l(q+Vector2(w-.4,-.22),q+Vector2(w-.4,h),OCHRE,1.)
	l(q+Vector2(-w-1,h),q+Vector2(w+1,h),FRAME,1.25)
	l(q+Vector2(0,1),q+Vector2(0,h-1),TRIM if h<10 else FRAME,1.02)

func _gallery() -> void:
	p([Vector2(-19,39),Vector2(19,39),Vector2(19,48),Vector2(-19,44)],Color("83545c7a"))
	for side in [-1,1]:
		l(Vector2(25*side,37),Vector2(18*side,48),FRAME,1.8)
		l(Vector2(25*side,37),Vector2(18*side,46),OCHRE,.88)
	for x in range(-23,24,6):
		l(Vector2(x,29),Vector2(x,37),FRAME,1.1)
	box(-25,28,50,1.6,FRAME)
	box(-26,35,52,4,SHADE)
	box(-26,35,52,1.73,TRIM)
	l(Vector2(-25,28),Vector2(3,28),MILK,.85)

func _roof() -> void:
	var peak := Vector2(0,-22)
	p([Vector2(-21,6),Vector2(-14,-1),Vector2(-8,-12),peak,
		Vector2(10,-11),Vector2(15,-1),Vector2(22,6)],CLAY)
	p([peak,Vector2(10,-10),Vector2(15,-1),Vector2(21,6),Vector2(8,6)],FRAME)
	p([Vector2(-21,6),Vector2(-14,-1),Vector2(-8,-12),peak,Vector2(-7,6)],TRIM)
	line([Vector2(-21,6),Vector2(-14,-1),Vector2(-8,-12),peak],MILK,1.38)
	for y: int in [-11,-6,0]:
		var w := 8.5+.57*(y+11)
		l(Vector2(-w,y),Vector2(w,y),Color("8e565756"),1.)
	box(-21,5,42,3.5,FRAME)
	box(-21,5,31,1.3,TRIM)
	dot(peak,2.2,FRAME)
	dot(peak-Vector2(.65,.85),1.4,MILK)
