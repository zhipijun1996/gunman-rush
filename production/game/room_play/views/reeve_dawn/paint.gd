extends "res://rooms/plains/p06/visual/paint.gd"
## Morning light reaches the left face first. Read wind at the mooring,
## even for the village sliding behind the footpath.
var time := 0.
var view := Rect2()

func gust(at: Vector2,lag := 0.) -> float:
	var t := time-lag
	return .55+.28*sin(2.5*t-.008*at.x+.003*at.y)+.17*sin(4.2*t-.012*at.x+.006*at.y)

func wash(points: Array,colors: Array) -> void:
	var tint := PackedColorArray()
	for ink in colors:
		tint.append(co(ink))
	draw_polygon(PackedVector2Array(points),tint)

func patch(xy: Array,c) -> void:
	var corners := PackedVector2Array()
	for j in range(0,xy.size(),2):
		corners.append(Vector2(xy[j],xy[j+1]))
	draw_colored_polygon(corners,co(c))

func stroke(a: Vector2,b: Vector2,wa: float,wb: float,c) -> void:
	var n := (b-a).normalized().orthogonal()
	p([a+n*wa,a-n*wa,b-n*wb,b+n*wb],c)

func ear(at: Vector2,size: float,angle: float,dye: Color) -> void:
	var v := Vector2.from_angle(angle)
	for i in 3:
		var q := at+v*(i-1)*.25*size
		for side in [-1.,1.]:
			slash(q,q+(v*.39+v.orthogonal()*.31*side)*size,.094*size,dye,.011*size)
	slash(at+v*.39*size,at+v*.87*size,.092*size,dye)
