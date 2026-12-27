extends RefCounted
## One split heart per committed loss. The burst stays where the hit landed,
## the halves stay with the courier through knockback and camera pan.
const INK := Color("351f32")
const RED := Color("f44449")
const DEEP := Color("9e2441")
const HOT := Color("fff2bf")
const SIDES := [-1, 1]
var quiet := false
var _halves: Array[PackedVector2Array] = []
var _heart := PackedInt32Array()
var _with_sparks := PackedInt32Array()

# Precut both halves on the same zigzag. Each has an ink silhouette, a coral
# face and two bevels. The heart and all six strokes share one draw call.
func _init() -> void:
	var offset := 0
	for side: int in SIDES:
		var half := PackedVector2Array()
		var ink := PackedVector2Array([Vector2(2,-8),Vector2(-4,-13),Vector2(-12,-13),
			Vector2(-17,-8),Vector2(-17,0),Vector2(-1,16),Vector2(5,0),Vector2(-1,0)]) if side<0 else PackedVector2Array([
			Vector2(-2,-8),Vector2(4,-13),Vector2(12,-13),Vector2(17,-8),Vector2(17,0),Vector2(-5,17),Vector2(-1,4),Vector2(-7,4)])
		var face := PackedVector2Array([Vector2(0,-7),Vector2(side*5,-11),Vector2(side*11,-11),
			Vector2(side*15,-7),Vector2(side*15,-1),Vector2(-2,12),Vector2(2,2),Vector2(-4,2)])
		var shade := PackedVector2Array([Vector2(side*12,-1),Vector2(side*10,-3),Vector2(side*5,2),Vector2(side*7,4)])
		var glint := PackedVector2Array([Vector2(side*12,-7),Vector2(side*9,-9),Vector2(side*7,-7),Vector2(side*10,-5)])
		for polygon: PackedVector2Array in [ink, face, shade, glint]:
			for index in Geometry2D.triangulate_polygon(polygon):
				_heart.append(offset+index)
			half.append_array(polygon)
			offset += polygon.size()
		_halves.append(half)
	_with_sparks = _heart.duplicate()
	# Three nested triangles per stroke.
	for i in 6*9: _with_sparks.append(offset+i)

func draw(canvas: Node2D, origin: Vector2, t: float, fatal: bool) -> void:
	if t >= 1.0: return
	var vertices := PackedVector2Array()
	var colors := PackedColorArray()
	# Hold a legible break before the two facets separate. The last heart
	# drops apart with the body instead of lifting away from the survivor.
	var lift := 0.0 if quiet else 1.0 - pow(1.0 - t, 5)
	var release := 0.0 if quiet else smoothstep(.19 if fatal else .42, 1.0, t)
	var fade := 1.0 - smoothstep(.58, 1.0, t)
	var height := -47.0 if quiet else -39.0 - lift * 18.0
	var spread := 2.0 + release * (16.0 if fatal else 5.0)
	var size := 1.0 if quiet else 1.0 + .14 * (1.0 - smoothstep(.02,.29,t)) - release * .28
	var light := RED.lerp(HOT, .52 * (1.0 - smoothstep(0,.13,t))) if not quiet else RED
	var face := light.lerp(DEEP, release) if fatal else light
	for side: int in SIDES:
		var drop := (34.0 if fatal else 1.0) + side * 6.0
		var center := Vector2(side * spread, height + drop * release)
		var pose := Transform2D(side * release * (.8 if fatal else .3), Vector2.ONE * size, 0, center.round())
		vertices.append_array(pose * _halves[0 if side < 0 else 1])
		for i in 8: colors.append(Color(INK,fade))
		for i in 8: colors.append(Color(face,fade))
		for i in 4: colors.append(Color(DEEP,fade))
		for i in 4: colors.append(Color(HOT,fade))
	var burst := not quiet and t < .35
	if burst: _burst(vertices,colors,origin+Vector2(0,-7),t/.39)
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),_with_sparks if burst else _heart,vertices,colors)

func _burst(points: PackedVector2Array, colors: PackedColorArray, at: Vector2, progress: float) -> void:
	# Tapered strokes flank the coat. Nothing below the boot line.
	var thrust := 1.0 - pow(1.0 - progress, 3)
	var tail := 1.0 - smoothstep(.23,1,progress)
	for side: int in SIDES:
		for i in 3:
			var slope := -.85 if i == 0 else -.20 if i == 1 else .31
			var axis := Vector2(side, slope).normalized()
			var r := (53.0 if i == 1 else 40.0) + 2.0 * side
			var base := at + axis * lerpf(13.0, r, thrust)
			var tip := base + axis * (25 if i == 1 else 17) * tail
			var cross := axis.orthogonal() * (2.0 + 2.0 * tail)
			points.append_array(PackedVector2Array([base-cross*1.4,tip+axis*5,base+cross*1.4,
				base-cross,tip,base+cross,base-cross*.45,base.lerp(tip,.72),base+cross*.45]))
			for color: Color in [INK,RED,HOT]:
				for vertex in 3: colors.append(Color(color,tail))
