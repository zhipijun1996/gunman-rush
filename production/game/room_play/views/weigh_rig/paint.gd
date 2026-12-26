extends "res://rooms/plains/p06/visual/paint.gd"
## A wash of indigo under the bronze, with the worn edges facing the shaft.
const Plan = preload("../../stage/p10.gd")
const INK := Color("16172d")
const IRON := Color("213549")
const VERDIGRIS := Color("39646a")
const OXIDE := Color("783d38")
const COPPER := Color("c57646")
const HONEY := Color("ffc566")
const CREAM := Color("fff5c0")
const WINE := Color("631d34")
const RED := Color("e14239")
const FLAME := Color("ff7945")
static var shine: Texture2D
var mill: Node2D

func _ready() -> void:
	if not shine:
		var light := preload("res://rooms/plains/p06/visual/light.gd").new()
		shine = light._map(1)
		light.free()
	halo = shine
	visibility_changed.connect(queue_redraw)

func _process(_delta: float) -> void:
	if is_visible_in_tree(): queue_redraw()

func profile(coords: Array) -> PackedVector2Array:
	var path := PackedVector2Array()
	for i in range(0,coords.size(),2): path.append(Vector2(coords[i],coords[i+1]))
	return path

func plate(coords: Array, top: Color, bottom: Color = Color.TRANSPARENT) -> void:
	var points := profile(coords)
	if not bottom.a:
		draw_colored_polygon(points,top)
		return
	var bounds := Rect2(points[0],Vector2.ZERO)
	for v in points: bounds = bounds.expand(v)
	var tones := PackedColorArray()
	for v in points: tones.append(top.lerp(bottom,(v.y-bounds.position.y)/bounds.size.y))
	draw_polygon(points,tones)

func stripe(coords: Array, color: Color, width := 1.0) -> void:
	draw_polyline(profile(coords),color,width,true)

func rim(at: Vector2, radius: float, start: float, stop: float, color: Color, width := 1.0) -> void:
	draw_arc(at,radius,start,stop,maxi(5,ceili((stop-start)*sqrt(radius)*1.6)),color,width,true)

func bolt(at: Vector2, size: float) -> void:
	dot(at,size+1,INK)
	dot(at,size,OXIDE)
	dot(at-Vector2.ONE*size*.19,size*.78,HONEY)
	dot(at-Vector2.ONE*size*.4,size*.32,CREAM)
