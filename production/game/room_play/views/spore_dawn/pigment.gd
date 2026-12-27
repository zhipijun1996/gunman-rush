extends "res://rooms/plains/p06/visual/paint.gd"
## Keep each family of brush marks in order, including washes that fade
## along the curve. Static layers submit these once, with no redraw on pan.
const Strokes := preload("../causeway_dawn/strokes.gd")
var batch := Strokes.new()

func flush() -> void:
	batch.finish(self)

func light(at: Vector2, radius: Vector2, tint: Color) -> void:
	flush()
	draw_texture_rect(halo,Rect2(at-radius,radius*2),false,tint)

func two(a: Vector2, b: Vector2, c: Vector2, d: Vector2, near: Color, far: Color) -> void:
	batch.face([a,b,c,d],[near,near,far,far])

func mark(a: Vector2, b: Vector2, width: float, tint: Color) -> void:
	var n := (a-b).normalized().orthogonal()*width*.5
	batch.mark([a-n,a+n,b],tint)

func streak(a: Vector2, b: Vector2, width: float, tint: Color, bend := 0.) -> void:
	var n := (a-b).normalized().orthogonal()
	var m := a.lerp(b,.41)+n*bend
	batch.mark([a,m+width*n*.5,b,m-width*n*.5],tint)

func stroke(a: Vector2, b: Vector2, width: float, tint: Color) -> void:
	var n := (a-b).normalized().orthogonal()*width*.5
	batch.mark([a-n,a+n,b+n,b-n],tint)

func curl(a: Vector2, c: Vector2, d: Vector2, b: Vector2, size: Vector2, base: Color, tip: Color, steps := 12) -> void:
	var start := a
	var last := (c-a).normalized().orthogonal()*.5*size.x
	for i in range(1,steps+1):
		var u := i/float(steps)
		var end := a.bezier_interpolate(c,d,b,u)
		var rim := a.bezier_derivative(c,d,b,u).normalized().orthogonal()*.5*lerpf(size.x,size.y,u)
		two(start-last,start+last,end+rim,end-rim,base.lerp(tip,(i-1)/float(steps)),base.lerp(tip,u))
		last = rim
		start = end

func fleck(at: Vector2, w: float, h: float, tint: Color, angle := 0.) -> void:
	var v := Vector2.from_angle(angle)
	var x := v*w
	var y := v.orthogonal()*h
	batch.mark([at-y,at+x*.76-y*.71,at+x,at],tint)
	batch.mark([at+x,at+x*.76+y*.71,at+y,at],tint)
	batch.mark([at+y,at-x*.76+y*.71,at-x,at],tint)
	batch.mark([at-x,at-x*.76-y*.71,at-y,at],tint)
