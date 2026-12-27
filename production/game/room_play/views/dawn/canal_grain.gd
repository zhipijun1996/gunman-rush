extends RefCounted
## Painted behind the birds, in the old guide's world coordinates.
const Wind = preload("res://rooms/plains/p06/visual/wind.gd")
const Strokes = preload("../causeway_dawn/strokes.gd")
const INK := Color("302338")
const HONEY := Color("f6aa5d")
const LIGHT := Color("fff2b2")
const STRAW := Color("cc7347")
const BLADE := Color("274557cb")
const MOSS := Color("6a987db3")

var marks := Strokes.new()

# Fold the leaf across its long vein, letting the far barb catch the sun.
func _leaf(a: Vector2, b: Vector2, width: float, curve: float, shade: Color, light: Color) -> void:
	var n := (b-a).orthogonal().normalized()
	var m := a.lerp(b,.44)+n*curve
	marks.face([m-n*width,a,m+n*width,b], [shade,shade,light,light])

func meadow(brush: Node2D, field: Rect2, y: float, tick: int, hero: Vector2) -> void:
	var clip := field.grow(48)
	var clock := tick/60.
	# The last tufts dwindle before the chick's perch. The breeze travels
	# from the deeper banks across the board, the fine awns trailing last.
	for patch: Vector3 in [Vector3(263,6,14),Vector3(289,4,12),Vector3(343,8,19),
			Vector3(390,3,9),Vector3(421,6,16),Vector3(467,3,11),Vector3(518,9,18),
			Vector3(564,5,12),Vector3(613,6,19),Vector3(637,4,14),Vector3(679,4,10)]:
		for j in int(patch.y):
			var seed := patch.x+41.9*j
			var edge := j-(patch.y-1)*.5
			var x := patch.x+edge*6+2.7*sin(seed)
			var root := Vector2(x,y+.6)
			if not clip.has_point(root): continue
			var wind := Wind.field(x,y,clock)
			var free := smoothstep(9.,35.,hero.distance_to(root-Vector2(0,18)))
			var h := patch.z*(.85+.22*cos(seed)+.09*sin(seed*7))*lerpf(.26,1.,free)
			var bend := .16*edge-.24-.91*wind+.18*sin(seed*1.6)
			var top := root+Vector2(bend,-1.17+.42*wind)*h
			var knee := root.lerp(top,.56)+Vector2(.18*h,0)
			marks.face([root-Vector2(.74,0),root+Vector2(.82,0),knee+Vector2(.61,0),knee-Vector2(.8,0)],
					[BLADE,BLADE,MOSS,BLADE])
			var n := (top-knee).orthogonal().normalized()
			marks.face([knee-n*.74,knee+n*.76,top+n*.47,top-n*.41],[BLADE,MOSS,HONEY,BLADE])
			var shoot := root+Vector2(.77*bend+.21*cos(seed),-.53)*h
			_leaf(root,shoot,1.37,-.055*h,BLADE,MOSS)
			var green := MOSS.lerp(Color("ffc7778c"),.62*wind)
			_leaf(root,shoot+Vector2(3,-2),.83,.72,BLADE,green)
			if j%3==1: continue
			var tip := (top-knee).normalized()
			var neck := top-tip*h*.27
			var col := HONEY.lerp(Color("fb8580"),.5+.47*sin(seed))
			var glint := col.lerp(LIGHT,.32+.6*wind)
			var size := smoothstep(2.,8.,h)
			_leaf(neck,top+tip*(1.65*size),1.72*size,.33*size,STRAW,glint)
			_leaf(neck+n*size,top+(n*2+tip*.62)*size,.84*size,0,col,LIGHT)
			marks.mark([neck+n*.52*size,neck-n*.54*size,top+tip*4.1*size],glint)
	marks.finish(brush)

# Short tapered kernels alternate round a single rachis. The ones on the
# sack face are a faded block print, so they move with the cloth.
func _ear(base: Vector2, tip: Vector2, ink: bool = false) -> void:
	var v := tip-base
	var n := v.orthogonal().normalized()
	var w := v.length()*.22
	var dark := Color("713837") if ink else Color("633237")
	var gold := Color("ffa752") if ink else HONEY
	var lit := Color("ffd88c") if ink else LIGHT
	_leaf(base,tip,w*.27,0,dark,gold)
	for i in 7:
		var side := -1. if i%2 else 1.
		var start := base+v*(.15+i*.089)
		var end := start+v*.26+n*w*side*(1.-.077*i)
		var shade := STRAW if side<0 else gold
		_leaf(start-n*.44,end,1.94,.18*side,dark,dark)
		_leaf(start,end-n*.32*side,1.32,.24*side,shade,lit)
		if not ink:
			marks.mark([end-n*.59,end+n*.29,end+v*.25+n*side],Color(lit,.92))
	_leaf(tip-v*.19,tip+v*.085,1.3,0,gold,lit)

func _sling(brush: Node2D, hook: Vector2, neck: Vector2) -> void:
	var n := Vector2(-.4,-.74)
	brush.draw_line(hook,neck,INK,3.45,true)
	brush.draw_line(hook+n,neck+n,Color("c28360"),1.24,true)
	for i in 4:
		var a := hook.lerp(neck,.08+i*.19)
		brush.draw_line(a-n,a+n,Color("fdd28e"),.83,true)
	brush.draw_circle(hook,2.6,INK,true,-1,true)
	brush.draw_circle(hook+n,1.36,LIGHT,true,-1,true)

func _cloth(brush: Node2D, rip: float) -> void:
	# Fold under the loose corner, with a dark slit where the grain escapes.
	var outline := PackedVector2Array([Vector2(-11,-1),Vector2(10,-1),Vector2(15,6),Vector2(21,11),
			Vector2(23,18),Vector2(22,28),Vector2(15,35),Vector2(6,38),Vector2(rip+6,36),
			Vector2(rip+2,32),Vector2(rip-4,35),Vector2(-22,32),Vector2(-24,25),
			Vector2(-23,17),Vector2(-19,10),Vector2(-13,5),Vector2(-11,-1)])
	brush.draw_colored_polygon(outline.slice(0,-1),INK)
	brush.draw_polyline(outline,INK,1.66,true)
	var shadow := Color("523047")
	var red := Color("a3533b")
	var flax := Color("d87e48")
	brush.draw_polygon([Vector2(-10,0),Vector2(9,0),Vector2(14,7),Vector2(20,12),
			Vector2(22,20),Vector2(20,27),Vector2(13,34),Vector2(4,36),
			Vector2(rip+6,34),Vector2(rip,28),Vector2(rip-4,33),Vector2(-21,30),
			Vector2(-23,24),Vector2(-21,16),Vector2(-18,11),Vector2(-12,5)],
			[shadow,shadow,red,red,shadow,shadow,shadow,shadow,shadow,shadow,red,red,flax,HONEY,flax,red])
	# A bulging sunlit face, gathered towards the neck and hem.
	brush.draw_polygon([Vector2(-9,1),Vector2(8,1),Vector2(15,10),Vector2(17,21),
			Vector2(12,29),Vector2(5,32),Vector2(-7,30),Vector2(-17,26),
			Vector2(-20,19),Vector2(-17,12)],
			[red,shadow,flax,red,red,red,red,flax,flax,HONEY])
	marks.face([Vector2(-20,15),Vector2(-10,5),Vector2(-5,4),Vector2(-16,13)],
			[HONEY,LIGHT,flax,flax])
	marks.mark([Vector2(-11,3),Vector2(-5,3),Vector2(-16,10)],shadow)
	marks.mark([Vector2(-6,2),Vector2(-2,2),Vector2(-12,17)],red)
	marks.mark([Vector2(-2,2),Vector2(4,3),Vector2(6,15)],Color("703337"))
	marks.mark([Vector2(6,3),Vector2(10,3),Vector2(18,14)],shadow)
	marks.mark([Vector2(11,29),Vector2(20,18),Vector2(18,25)],shadow)
	marks.mark([Vector2(-21,24),Vector2(-8,29),Vector2(-18,28)],red)
	marks.mark([Vector2(-11,1),Vector2(10,1),Vector2(13,7),Vector2(-7,4)],Color("3d203d9a"))
	marks.mark([Vector2(16,30),Vector2(21,25),Vector2(19,29),Vector2(10,35)],Color("669598"))
	marks.mark([Vector2(rip-6,31),Vector2(rip-2,26),Vector2(rip+5,34)],INK)
	_leaf(Vector2(rip-7,33),Vector2(rip-2,26),1.2,0,red,HONEY)
	_leaf(Vector2(rip+1,30),Vector2(rip+5,36),1.26,0,flax,STRAW)
	for i in 5:
		var seam := Vector2(14+2*sin(.69*i),12+3.4*i)
		_leaf(seam,seam+Vector2(-2.7,1.4),.68,0,STRAW,HONEY)
	_ear(Vector2(-6,27),Vector2(3,9),true)
	marks.finish(brush)

func sack(brush: Node2D, x: float, y: float, tick: int) -> void:
	var clock := tick/60.
	var wind := Wind.field(x,y,clock)
	var turn := .049*sin(3.84*clock)+.041*(wind-.43)
	var o := Vector2(x,y+28)
	for side in [-1,1]:
		_sling(brush,Vector2(x+side*34,y+7),o+Vector2(side*9,0).rotated(turn))
	brush.draw_set_transform(o,turn)
	_cloth(brush,-13. if x<1500 else -8.)
	var lean := wind*3
	_ear(Vector2(-6,0),Vector2(-15-lean,-14))
	_ear(Vector2(6,0),Vector2(16-lean,-15))
	_ear(Vector2(0,0),Vector2(1-lean,-19))
	marks.finish(brush)
	# Soft turned-back lip and the two wraps of the binding.
	brush.draw_polygon([Vector2(-14,-7),Vector2(2,-4),Vector2(14,-7),Vector2(10,1),Vector2(-11,1)],
			[HONEY,Color("8f4939"),STRAW,INK,INK])
	var knot := PackedVector2Array([Vector2(-11,-1),Vector2(-6,.65),Vector2(4,1.4),Vector2(11,0)])
	brush.draw_polyline(knot,INK,5.75,true)
	brush.draw_polyline(knot,HONEY,2.95,true)
	brush.draw_line(Vector2(-10,-2),Vector2(3,.5),LIGHT,1.07,true)
	brush.draw_circle(Vector2(-8,1),2.97,INK,true,-1,true)
	brush.draw_circle(Vector2(-8,0),2.05,LIGHT,true,-1,true)
	brush.draw_set_transform(Vector2.ZERO)

# At the well the leaves tuck under the two lips of the bank. Start on
# the old closed silhouette, then let the loose ends trail down the cut.
func bank(brush: Node2D, parted: float, tick: int) -> void:
	var ease := smoothstep(0.,1.,parted)
	for side in [-1,1]:
		for i in 23:
			var old := Vector2(400+side*(52+(i*13)%45),1273+i*.46)
			var bend: float = i*5.3+side+tick*.046
			var closed := Vector2(-side*(77+3*cos(bend)),-21+7*sin(i*4.48))
			var seed: float = i*8.21+side*5.4
			var rim := i<14
			var setback := (i*17)%35 if rim else (i*11)%6
			var height := 1272.+2*sin(seed) if rim else 1277.+(i-14)*7.3
			var root := old.lerp(Vector2(400+side*(48+setback),height),ease)
			var gust := Wind.field(root.x,root.y,tick/60.)
			var drift: float = -side*(6+6*sin(seed)) if rim else -side*(6+4*cos(seed))
			var fall := Vector2(drift-4*gust,14+8*cos(seed)+4*gust)
			var span := closed.lerp(fall,ease)
			var knee := Vector2(0,-2+sin(bend)).lerp(Vector2(-side*4,2*sin(seed)),ease)
			var wide := Vector2(0,5).lerp(Vector2(side*(1.6+1.1*gust),.7),ease)
			var green := Color(["324e47","4f7952","75934e","98ac51","476d47"][i%5])
			var leaf := green.lerp(Color(["193445","255361","306d68","426960","214658"][i%5]),ease)
			var light := leaf.lerp(Color("a9c57d"),.25+gust*.17)
			_fold(root,span,knee,wide,leaf,light)
	marks.finish(brush)

func _fold(root: Vector2, span: Vector2, knee: Vector2, width: Vector2, shade: Color, light: Color) -> void:
	var a := root
	var rib := Vector2(0,2)
	for j in range(1,5):
		var u := j*.25
		var b := root+span*u+knee*(4*u*(1-u))
		var rim := width*sin(PI*u)
		marks.face([a-rib,a,b,b-rim],[shade,light,light,shade])
		marks.face([a,a+rib,b+rim,b],[light,shade.darkened(.24),shade,light])
		a = b
		rib = rim
