extends "res://rooms/plains/p06/visual/paint.gd"
## Paint in world units. Layer the cut faces and dry brushwork in the same
## vertex batch, keeping the ever-changing light in a separate canvas item.
var marks := preload("../causeway_dawn/strokes.gd").new()
var view: Rect2
var time: float

func sample(rect: Rect2, seconds: float) -> void:
	view = rect
	time = seconds
	queue_redraw()

func light(at: Vector2, radius: Vector2, tint: Color) -> void:
	draw_texture_rect(halo,Rect2(at-radius,radius*2.),false,tint)

func flick(a: Vector2, b: Vector2, width: float, tint: Color, bend := 0.) -> void:
	var n := (a-b).normalized().orthogonal()
	var m := a.lerp(b,.41)+n*bend
	marks.mark([a,m+n*width,b,m-n*width],tint)

func thread(a: Vector2, b: Vector2, start: float, end: float, tint: Color) -> void:
	var n := (a-b).normalized().orthogonal()
	marks.mark([a+n*start,a-n*start,b-n*end,b+n*end],tint)

func wash(a: Vector2, b: Vector2, c: Vector2, d: Vector2, first: Color, last: Color) -> void:
	marks.face([a,b,c,d],[first,first,last,last])

func jitter(a: float, b: float) -> float:
	return rng.randf_range(a,b)
