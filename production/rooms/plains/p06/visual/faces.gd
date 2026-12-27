extends RefCounted
## One uninterrupted run of faces on the same canvas, transform and texture.
## Submit before a line, sprite or change of coordinates to keep painter order.
var points := PackedVector2Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()
var uv := PackedVector2Array()

func triangle(a: Vector2, b: Vector2, c: Vector2, ink: Color) -> void:
	var i := points.size()
	points.append(a)
	points.append(b)
	points.append(c)
	colors.append(ink)
	colors.append(ink)
	colors.append(ink)
	indices.append(i)
	indices.append(i+1)
	indices.append(i+2)

# Match draw_polygon's first ear on a clockwise screen-space convex quad.
func quad(vertices: PackedVector2Array, tones: PackedColorArray) -> void:
	var i := points.size()
	points.append_array(vertices)
	colors.append_array(tones)
	indices.append(i+3)
	indices.append(i)
	indices.append(i+1)
	indices.append(i+1)
	indices.append(i+2)
	indices.append(i+3)

func fill(vertices: PackedVector2Array, ink: Color) -> void:
	# Stems can bend into a concave shape as the player presses them down.
	var i := points.size()
	for cut in Geometry2D.triangulate_polygon(vertices):
		indices.append(i+cut)
	points.append_array(vertices)
	for j in vertices.size(): colors.append(ink)

func submit(layer: CanvasItem, texture := RID()) -> void:
	if indices.is_empty(): return
	RenderingServer.canvas_item_add_triangle_array(layer.get_canvas_item(),indices,points,colors,uv,[],[],texture)
	points.clear()
	colors.clear()
	indices.clear()
	uv.clear()
