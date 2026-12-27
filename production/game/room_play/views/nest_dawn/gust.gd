extends "../dawn/air.gd"
## The exposed seed heads lead the gust. The low grass and trailing tips
## catch up under the lip. Keep the two-way approaches to the coin quiet.
const Strokes = preload("../causeway_dawn/strokes.gd")
const STANDS := [
	Vector3(148,518,39),Vector3(174,518,19),Vector3(384,518,22),
	Vector3(809,424,44),Vector3(853,424,26),Vector3(1118,549,32),
	Vector3(2281,660,46),Vector3(2542,660,34),Vector3(2807,716,39),
	Vector3(3157,768,26),Vector3(3186,768,42),Vector3(3287,768,23),
]
# The height is sampled on the actual ceiling. Roots never follow parallax.
const FALLS := [
	Vector3(105,44,2),Vector3(281,64,3),Vector3(324,40,1),Vector3(568,81,4),
	Vector3(699,31,2),Vector3(1849,54,3),Vector3(2067,31,1),
	Vector3(2514,98,3),Vector3(2572,54,2),Vector3(2776,66,2),
	Vector3(3016,84,3),Vector3(3282,56,3),Vector3(3325,38,2),
]
var grass: Array[Vector3]
var brow := PackedColorArray()
var falls: Array[Vector3] = []
var brush := Strokes.new()

func build(shore: Node2D) -> void:
	super.build(shore)
	grass = stems
	stems = []
	for s in grass:
		brow.append(mix("ef7d74",EDGE,.56+.44*sin(s.x)))
	for slot: Vector3 in FALLS:
		for j in int(slot.z):
			var x := slot.x+19.*(j*.5 if j%2 else -j*.5)
			for sweep: PackedVector2Array in shore.shell:
				for i in range(1,sweep.size()-1):
					var a := sweep[i-1]
					var b := sweep[i]
					if x<a.x or x>=b.x: continue
					var y := lerpf(a.y,b.y,inverse_lerp(a.x,b.x,x))
					falls.append(Vector3(x,y-3.,slot.y*(1. if j==0 else r(.46,.84))))
					break

func p(points,ink):
	brush.mark(points,co(ink))

func _draw() -> void:
	_grass()
	for stand: Vector3 in STANDS:
		var root := Vector2(stand.x,stand.y)
		if view.grow(79).has_point(root): _sheaf(root,stand.z)
	brush.finish(self)
	super._draw()
	for leaf in falls:
		var root := Vector2(leaf.x,leaf.y)
		if view.grow(leaf.z+48).has_point(root): _trail(root,leaf.z)
	brush.finish(self)

func _grass() -> void:
	var stalk := PackedVector2Array()
	var tips := PackedVector2Array()
	var tints := PackedColorArray()
	var area := view.grow(20.)
	var sole := hero.position+Vector2(0,18) if hero and hero.is_on_floor() else Vector2.INF
	for i in grass.size():
		var s := grass[i]
		var a := Vector2(s.x,s.y)
		if not area.has_point(a): continue
		var gust := Wind.field(a.x,a.y,clock)
		var press := (1.-smoothstep(4,24,a.distance_to(sole)))*.91 if sole.is_finite() else 0.
		var b := a+Vector2(-s.z*(.22+.98*gust),s.z*(-1.05+.45*gust)*(1.-press))
		var u := a.lerp(b,.57)+Vector2(.76,0)
		stalk.append_array([a,u,u,b])
		tips.append_array([u,b])
		tints.append(brow[i])
	if not stalk.is_empty():
		draw_multiline(stalk,Color("21585b"),1.35,true)
		draw_multiline_colors(tips,tints,1.85,true)

func _sheaf(root: Vector2,h: float) -> void:
	rng.seed = int(root.x*773)
	var stalk := PackedVector2Array()
	var stems_tint := PackedColorArray()
	for j in 10:
		var size: float = h*r(.42,1.08)
		var x: float = r(-13,14)
		var base := root+Vector2(x,1.)
		var wind := Wind.field(base.x,base.y-size,clock-.14)
		var tip := base+Vector2(x*1.36-size*(.21+.98*wind),size*(-1.+.22*wind))
		var elbow := base+Vector2(x*.53,-size*.81)
		var shoulder := tip+Vector2((base.x-tip.x)*.76,size*.06)
		var ink: Color = pick(["154451cc","1c545bcc","1f6360cf"])
		var a := base
		var ear := tip
		for i in range(1,7):
			var q := base.bezier_interpolate(elbow,shoulder,tip,i/6.)
			stalk.append_array([a,q])
			stems_tint.append(ink)
			if i==4: ear = q
			a = q
		if j%3:
			var tint: Color = pick(["e57c6fc6","fa9373d9","e58d76d3"])
			var middle := ear.lerp(tip,.5)+Vector2(.53,-.69)
			slash(ear,tip,1.62,tint,.74)
			beam(middle,tip,.92,"ffe7ade1")
			beam(middle,middle+Vector2(-2.5,-3.25),1.14,tint)
		else:
			slash(ear,tip,1.3,"76936ed3",.72)
	draw_multiline_colors(stalk,stems_tint,1.33,true)

func _trail(root: Vector2,h: float) -> void:
	rng.seed = int(root.x*71)
	var bough := PackedVector2Array()
	var k := clampf(h/74.,.55,.97)
	var lean: float = r(-.29,.11)
	var n := ceili(h/8)
	var a := root
	for j in range(1,n+1):
		var t := j/float(n)
		var gust := Wind.field(root.x,root.y+h*t,clock-.42*t)
		var bend := (lean-.52*t*gust)*h*t+sin(7*t)*3.5
		var b := root+Vector2(bend,h*t*(1.-.103*t*gust))
		bough.append_array([a,b])
		for sign_x in [-1.,1.]:
			var s := a.lerp(b,.48+.31*sign_x)
			var end := s+Vector2(sign_x*r(4,12)-gust*7.*t,r(7,19))*k
			var mid := s.lerp(end,.47)+Vector2(sign_x*1.24,0)
			beam(mid,end,3.7*k,"15293c")
			slash(s,end,3.21*k,pick(["124551","173b4a","1c5a54"]),1.2*sign_x)
			beam(s,end,1.23*k,pick(["36776a","3d786c","6c8b6b"]))
		if j==n or chance(.17):
			var tip := b+Vector2(-4.5*gust,6)*k
			beam(tip,b,2.39*k,pick(["db7656","bb5759","c48f5c"]))
			beam(tip,tip+Vector2(-2,2.1),1.52*k,EDGE)
		a = b
	draw_multiline(bough,Color("102139"),1.82*k,true)
