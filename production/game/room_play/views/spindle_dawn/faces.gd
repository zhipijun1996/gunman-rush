extends "brass.gd"
## A run is an uninterrupted sequence of flat fills at one transform.
## End it before a stroke, texture or change of coordinates.
var _active := false
var _points := PackedVector2Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()

func begin_faces() -> void:
	_active = true

func p(points,c):
	if not _active:
		super.p(points,c)
		return
	var vertices := PackedVector2Array(points)
	var first := _points.size()
	var color: Color = co(c)
	# Triangulate each original polygon separately and keep painter order.
	for index in Geometry2D.triangulate_polygon(vertices):
		_indices.append(first+index)
	_points.append_array(vertices)
	for i in vertices.size(): _colors.append(color)

func end_faces() -> void:
	_active = false
	if not _indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),_indices,_points,_colors)
	_indices.clear()
	_points.clear()
	_colors.clear()
