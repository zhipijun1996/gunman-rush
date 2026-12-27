extends "res://rooms/plains/p06/visual/paint.gd"

const Strokes := preload("../causeway_dawn/strokes.gd")
const Plains := preload("res://rooms/plains/p06/visual/vista.gd")
const Breeze := preload("res://rooms/plains/p06/visual/wind.gd")
const SUN := Vector2(714,347)
const SKY_DRIFT := Vector2(.44,.26)
const VILLAGE_DRIFT := Vector2(.19,.09)
const CITY_DRIFT := Vector2(.24,.15)

var view: Rect2
var travel: Vector2
var time := 0.
var strokes := Strokes.new()

func sample(rect: Rect2, seconds: float, offset: Vector2) -> void:
	view = rect
	time = seconds
	travel = offset
	queue_redraw()

func gust(q: Vector2) -> float:
	# The same air follows the returning visitor in the opposite direction.
	return Breeze.field(-q.x,q.y,time)

func wash(area: Rect2, top: Color, bottom: Color) -> void:
	var a := area.position
	var b := area.end
	draw_polygon([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)],[top,top,bottom,bottom])

func shaft(a: Vector2, b: Vector2, size: float, c: Color, bend := 0.) -> void:
	var n := (a-b).normalized().orthogonal()
	var m := a.lerp(b,.45) + n*bend
	strokes.mark([a,m+n*size,b,m-n*size],c)

func haze(at: Vector2, extent: Vector2, tint: Color) -> void:
	draw_texture_rect(halo,Rect2(at-extent,extent*2),false,tint)
