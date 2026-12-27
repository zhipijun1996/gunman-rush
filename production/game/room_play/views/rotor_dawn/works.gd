extends "res://rooms/plains/p06/visual/paint.gd"
## The two profiles of the iron rim turn on the same shaft. The foundry's
## bearing stays still. Sunlight catches each tooth only on the western arc.
const Cast = preload("casting.gd")
const SUN := Color("ffda93")
const THICKNESS := Vector2(7,3)
var face: Node2D
var far_side: Node2D
var reflection := Node2D.new()
var bearing := Node2D.new()
var sheen := Cast.BATCH.new()

func build(plate: Node2D) -> void:
	face = plate
	far_side = plate.duplicate() if plate is Sprite2D else Cast.new()
	far_side.position = THICKNESS
	far_side.self_modulate = Color("8e9fb2")
	add_child(far_side)
	add_child(face)
	add_child(reflection)
	reflection.draw.connect(_glancing_light)
	add_child(bearing)
	bearing.draw.connect(_cap)

func advance(time: float) -> void:
	face.rotation = .28+time*.065
	far_side.rotation = face.rotation
	reflection.queue_redraw()

func _draw() -> void:
	# The back legs disappear into the mill race behind the freight apron.
	for side: int in [-1,1]:
		draw_set_transform(THICKNESS,-side*.55)
		box(-17,-2,34,231,Cast.BLUE)
		draw_polygon([Vector2(-14,0),Vector2(14,0),Vector2(14,221),Vector2(-14,221)],
			[Cast.DARK,Cast.GREEN,Cast.PATINA,Cast.BLUE])
		box(-14,48,3,165,Cast.PATINA)
		box(-9,51,1.1,163,Cast.GREEN)
		box(-17,68,34,10,Cast.DARK)
		box(-17,69,34,3,Cast.PATINA)
		for x in [-10,10]: dot(Vector2(x,74),1.7,Cast.COPPER)
	reset()

func _cap() -> void:
	var c := Vector2.ZERO
	bearing.draw_circle(c,31.4,Cast.DARK,true,-1,true)
	bearing.draw_circle(c,28,Cast.RUSSET,true,-1,true)
	bearing.draw_arc(c,26,-3.79,-.52,45,Cast.COPPER,4,true)
	bearing.draw_arc(c,27,-3.15,-1.63,27,SUN,1.5,true)
	bearing.draw_circle(c,21,Cast.BLUE,true,-1,true)
	bearing.draw_arc(c,19,.35,2.8,28,Cast.PATINA,1.6,true)
	bearing.draw_arc(c,16,-3.53,-.71,29,Cast.DARK,3,true)
	var nut := PackedVector2Array()
	for j in 6: nut.append(Vector2.from_angle(j*TAU/6+.14)*14.)
	bearing.draw_polygon(nut,[Cast.COPPER,Cast.RUSSET,Cast.RUSSET,Cast.BEVEL,SUN,Cast.COPPER])
	bearing.draw_circle(c,9,Cast.RUSSET,true,-1,true)
	bearing.draw_circle(Vector2(-.9,-1.1),7.2,Cast.COPPER,true,-1,true)
	bearing.draw_arc(c,7.65,-3.28,-1.33,17,Cast.BEVEL,1.6,true)

func _glancing_light() -> void:
	var axle := face.rotation
	# Warm light lies across the casting, independent of its rotation.
	for i in 32:
		var a := axle+i*Cast.PITCH
		var v := Vector2.from_angle(a)
		var s := smoothstep(.10,1.,v.dot(Vector2(-.86,-.51)))
		if s<=0.: continue
		var brightness := s*s*s*s
		var n := Vector2(-v.y,v.x)
		var d := v*212
		_stroke(d-n*5.6,d+n*6,Color(SUN,.88*brightness),2.)
		_stroke(d-n*6,v*195-n*9,Color(SUN,.62*s),1.45)
		var pin := v*177
		var dimple := 5.1 if i%4==0 else 3.4
		var last := pin+Vector2.from_angle(-3.39)*dimple
		for k in 4:
			var next := pin+Vector2.from_angle(-3.39+.565*(k+1))*dimple
			_stroke(last,next,Color(SUN,s),1.18)
			last = next
		if i%4==0:
			var rail := Color(SUN,.69*brightness)
			_stroke(v*68-n*10,v*133-n*9,rail,1.6)
			_stroke(v*133-n*9,v*156-n*19,rail,1.6)
	sheen.finish(reflection)
	for i in [167,191]:
		reflection.draw_arc(Vector2.ZERO,i,-3.26,-1.77,69,Color(SUN,.51),1.35,true)
		reflection.draw_arc(Vector2.ZERO,i,-2.93,-2.37,33,Color(SUN,.60),1.72,true)
	reflection.draw_arc(Vector2.ZERO,51,-3.07,-1.86,28,Color(SUN,.62),1.58,true)

# Soft shoulders prevent glints on the moving rivets from stepping between
# screen pixels. All the little highlights share one canvas triangle batch.
func _stroke(a: Vector2,b: Vector2,ink: Color,width: float) -> void:
	var edge := (a-b).normalized().orthogonal()*width
	var clear := Color(ink,0)
	sheen.face([a,b,b+edge,a+edge],[ink,ink,clear,clear])
	sheen.face([a-edge,b-edge,b,a],[clear,clear,ink,ink])
