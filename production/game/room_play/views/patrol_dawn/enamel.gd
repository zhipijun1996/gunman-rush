extends Node2D
## Small cut-metal shapes, drawn in each rigid attachment's own coordinates.
const INK := Color("17172c")
const SEAM := Color("2b2031")
const DEPTH := Color("19243a")
const BLUED := Color("204153")
const ENAMEL := Color("17616a")
const GLAZE := Color("439993")
const TARNISH := Color("734042")
const COPPER := Color("bd6540")
const BRASS := Color("f29f53")
const STRAW := Color("ffda83")
const PEARL := Color("fff2bf")
const CYAN := Color("5ae6e5")
const ICE := Color("e5ffef")
const EMBER := Color("ff5034")
const HEAT := Color("ff9839")
const WARN := Color("772136")
const CLEAR := Color.TRANSPARENT
var _bloom: GradientTexture2D

func _halo(at: Vector2, span: Vector2, tint: Color, opacity: float) -> void:
	if opacity < .005: return
	if not _bloom:
		_bloom = GradientTexture2D.new()
		_bloom.width = 96
		_bloom.height = 96
		_bloom.fill = GradientTexture2D.FILL_RADIAL
		_bloom.fill_from = Vector2(.5,.5)
		_bloom.fill_to = Vector2(1,.5)
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0,.22,.56,1])
		gradient.colors = PackedColorArray([Color.WHITE, Color(1,1,1,.65), Color(1,1,1,.23), Color(1,1,1,0)])
		_bloom.gradient = gradient
	draw_texture_rect(_bloom,Rect2(at-span,span*2),false,Color(tint,opacity))

# Compact xy pairs for contours. No floating point coordinates are snapped.
func _points(xy: Array) -> PackedVector2Array:
	return PackedFloat32Array(xy).to_byte_array().to_vector2_array()

func _plate(xy: Array, paint: Color, edge: Color = INK, width := 1.8) -> void:
	var path := _points(xy)
	draw_colored_polygon(path,paint)
	if edge.a > 0:
		path.append(path[0])
		draw_polyline(path,edge,width,true)

func _wash(xy: Array, paint: Color) -> void:
	draw_colored_polygon(_points(xy),paint)

func _line(xy: Array, paint: Color, width := 1.0) -> void:
	draw_polyline(_points(xy),paint,width,true)

func _oval(x: float, y: float, w: float, h: float, paint: Color) -> void:
	var path := PackedVector2Array()
	for i in 24:
		path.append(Vector2(x,y)+Vector2(w,h)*Vector2.from_angle(TAU*i/24))
	draw_colored_polygon(path,paint)

func _disc(at: Vector2, radius: float, paint: Color) -> void:
	draw_circle(at,radius,paint,true,-1,true)

func _arc(at: Vector2, radius: float, start: float, end: float, paint: Color, width: float) -> void:
	draw_arc(at,radius,start,end,clampi(ceili(radius*(end-start)*.55),6,64),paint,width,true)

func _rivet(x: float, y: float, radius: float) -> void:
	var at := Vector2(x,y)
	_disc(at,radius+1,INK)
	_disc(at,radius,COPPER)
	_disc(at-Vector2(.2,.32)*radius,radius*.66,STRAW)

func _spark(at: Vector2, size: Vector2, paint: Color) -> void:
	var w := size.x
	var h := size.y
	var path := _points([0,-h, .18*w,-.22*h, w,0, .18*w,.22*h, 0,h, -.18*w,.22*h, -w,0, -.18*w,-.22*h])
	draw_colored_polygon(Transform2D(0,at)*path,paint)
