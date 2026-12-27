extends "res://rooms/plains/p06/visual/paint.gd"
## The same brush, wind and camera displacement for the wash yard and the spring.
const Marks := preload("../causeway_dawn/strokes.gd")
const VILLAGE := Vector2(.085,.064)
const SUN := Vector2(1025,309)
const SKY := Vector2(.46,.22)
var marks := Marks.new()
var time := 0.
var travel := Vector2.ZERO
var view := Rect2()
var region := Rect2(-60,-60,1870,2270)

func sample(rect: Rect2, seconds: float, offset: Vector2) -> void:
	visible = rect.intersects(region)
	if not visible: return
	time = seconds
	travel = offset
	view = rect
	queue_redraw()

func gust(q: Vector2) -> float:
	return .55+.28*sin(2.5*time-q.x*.008+q.y*.003)+.17*sin(4.2*time-q.x*.012+q.y*.006)

func wash(area: Rect2, c: Color, d: Color) -> void:
	var a := area.position
	var b := area.end
	draw_polygon([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)],[c,c,d,d])

func flare(center: Vector2, radii: Vector2, tint: Color) -> void:
	draw_texture_rect(halo,Rect2(center-radii,2*radii),false,tint)

func flick(a: Vector2, b: Vector2, w: float, ink: Color, bend := 0.) -> void:
	var n := (a-b).normalized().orthogonal()
	var q := a.lerp(b,.43)+n*bend
	marks.mark([a,q+w*n,b,q-w*n],ink)

func ribbon(path: PackedVector2Array, width: float, tip: float, lit: Color, shade: Color, steps := 18) -> void:
	var a := path[0]
	var v := (path[0]-path[1]).normalized().orthogonal()*width
	for j in range(1,steps+1):
		var t := j/float(steps)
		var b := path[0].bezier_interpolate(path[1],path[2],path[3],t)
		var u := (a-b).normalized().orthogonal()*lerpf(width,tip,t)
		marks.face([a-v,a+v,b+u,b-u],[lit,shade,shade,lit])
		a = b
		v = u
