extends RefCounted
## Group neighboring marks under one canvas transform, keeping draw order
## and per-vertex colour. Only convex quads or kites split through b and d.
var vertices := PackedVector2Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()

func _quad(n: int) -> void:
	indices.append(n+3)
	indices.append(n)
	indices.append(n+1)
	indices.append(n+1)
	indices.append(n+2)
	indices.append(n+3)

func mark(points: PackedVector2Array,ink: Color) -> void:
	var n := vertices.size()
	vertices.append_array(points)
	if points.size()==3:
		indices.append(n)
		indices.append(n+1)
		indices.append(n+2)
	else:
		_quad(n)
		colors.append(ink)
	colors.append(ink)
	colors.append(ink)
	colors.append(ink)

func face(points: PackedVector2Array,tones: PackedColorArray) -> void:
	_quad(vertices.size())
	vertices.append_array(points)
	colors.append_array(tones)

func finish(layer: CanvasItem,uv:=PackedVector2Array(),texture:=RID()) -> void:
	if indices.is_empty(): return
	RenderingServer.canvas_item_add_triangle_array(layer.get_canvas_item(),indices,vertices,colors,uv,[],[],texture)
	vertices.clear()
	colors.clear()
	indices.clear()
