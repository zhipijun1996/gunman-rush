extends "../dawn/air.gd"
## Weeping broom grows around the damp springers. Tips turn first and the
## heavy lower branches return late. Roots always coincide with the stone.
const LEAVES := [
	Vector4(134,75,39,2),Vector4(497,75,73,4),Vector4(558,75,44,2),
	Vector4(2084,75,27,2),Vector4(2390,75,91,3),
	Vector4(2511,375,53,3),Vector4(2666,375,116,4),
	Vector4(2926,675,71,3),Vector4(3206,675,42,2),Vector4(3255,675,92,4),
	Vector4(3314,675,46,2),Vector4(1192,380,57,3),Vector4(1632,380,48,3),
	Vector4(1163,899,32,1),Vector4(820,852,55,1),Vector4(1177,914,62,1),
]

var marks := preload("strokes.gd").new()

var meadow: Array[Vector3]
var tips := PackedColorArray()

func build(shore: Node2D) -> void:
	super.build(shore)
	# Draw the same two-tone grass as the plain in two line batches.
	meadow = stems
	stems = []
	for s in meadow:
		tips.append(mix("ef7d74",EDGE,.55+.45*sin(s.x)))

func _grass() -> void:
	var stalk := PackedVector2Array()
	var crest := PackedVector2Array()
	var tints := PackedColorArray()
	var box := view.grow(16)
	for i in meadow.size():
		var s := meadow[i]
		var a := Vector2(s.x,s.y)
		if not box.has_point(a): continue
		var f := Wind.field(s.x,s.y,clock)
		var tip := a+Vector2(-s.z*(.24+f*.83),s.z*(-1.03+f*.44))
		var u := a.lerp(tip,.58)+Vector2(1,0)
		stalk.append_array([a,u,u,tip])
		crest.append_array([u,tip])
		tints.append(tips[i])
	if stalk.is_empty(): return
	draw_multiline(stalk,Color("24575c"),1.3,true)
	draw_multiline_colors(crest,tints,1.85,true)

# The seed and leaf brushes are both made of short strokes in world space.
func p(points,ink):
	marks.mark(points,co(ink))

func _draw() -> void:
	_bounce()
	_grass()
	super._draw()
	marks.finish(self)
	for tuft in LEAVES:
		var a := Vector2(tuft.x,tuft.y)
		if not view.grow(tuft.z+43).has_point(a): continue
		rng.seed = int(tuft.x)
		for j in int(tuft.w):
			var k: float = r(.43,1.) if j else 1.
			var offset: float = (j*.5 if j%2 else -j*.5)*16
			var root := a+Vector2(offset,-4)
			_fall(root,tuft.z*k)
	marks.finish(self)
	# Only the living ends of the scoured stems flex out into the light.
	for bed in [Vector2(408,625),Vector2(667,675),Vector2(1555,785),Vector2(2399,885),Vector2(3278,943)]:
		if not view.grow(104).has_point(bed): continue
		_spray(bed)
	marks.finish(self)

func _fall(root: Vector2,h: float) -> void:
	var size := clampf(h/65.,.48,1.07)
	var left: float = r(-.4,.08)
	var n := ceili(h/10)
	var p0 := root
	var stem := PackedVector2Array()
	for j in range(1,n+1):
		var t := j/float(n)
		var gust := Wind.field(root.x,root.y+h*t,clock-.34*t)
		var dx := h*(t*left-.32*t*t*gust)
		var p1 := root+Vector2(dx+sin(t*5)*4.4,h*t*(1-.1*t*gust))
		var tip := p1+Vector2(-1.3-gust*3.5,3.7)
		stem.append_array([p0,p1])
		for side in [-1,1]:
			var q := p0.lerp(p1,.51*side+.49)
			var end := q+Vector2(side*r(4,12)-t*gust*7,r(4,16))*size
			var bend := q.lerp(end,.4)+Vector2(side*1.3,.3)
			beam(bend,end,4*size,"132539")
			slash(q,end,2.9*size,pick(["113844","17525a","124b54"]),.78*side)
			beam(q,end,1.1*size,pick(["296660","759676","307371"]))
		if j==n or chance(.26):
			beam(p1,tip,2.3*size,pick(["e28676","cc5f60","b69b6d"]))
			beam(tip,tip+Vector2(-2.8,2),1.25*size,"ffc78f")
		p0 = p1
	draw_multiline(stem,Color("171a31"),1.65*size,true)

func _spray(a: Vector2) -> void:
	rng.seed = int(a.x*13)
	for j in 9:
		var x: float = r(-6,7)
		var height: float = r(13,43)
		var root := a+Vector2(x,1)
		var flex := Wind.field(a.x+x,a.y-height,clock)
		var bend := root+Vector2(x*.84,-height*.66)
		var tip := root+Vector2(x*2-height*(.28+.81*flex),-height*(1.-.34*flex))
		var stalk := PackedVector2Array()
		for i in 6:
			stalk.append(root.bezier_interpolate(root.lerp(bend,.8),bend,tip,i*.2))
		line(stalk,"194251",1.45)
		slash(stalk[3],tip,2.1,pick(["ec7463","ec8d70","dc8760"]))
		beam(stalk[4],tip,1.3,EDGE)

# A little of the broken water light catches the arrises facing the sun.
# The broad patches drift up the piers, leaving the roadway in shade.
func _bounce() -> void:
	for source: Vector3 in [Vector3(673,510,640),Vector3(1211,507,691),Vector3(1545,507,750)]:
		var origin := Vector2(source.x,source.y)
		var side := signf(1380-source.x)
		if not view.grow(54).intersects(Rect2(origin,Vector2(5,source.z-source.y))): continue
		var sway := sin(source.x*.09+clock*1.42)
		var top := origin+Vector2(13*side,-29)
		glow(top,51,"ffd799",.17+.064*sway)
		for i in 3:
			var u := (i+.5+.20*sway)/3.
			var phase := clock*1.71+source.x+i*1.62
			var light := .48+.37*sin(phase)+.15*cos(phase*1.85)
			var q := origin+Vector2(-5*u*side,(source.z-source.y)*u)
			var size := Vector2(37,63)
			draw_texture_rect(halo,Rect2(q-size,size*2),false,fade("ffaa64",.08+.16*light))
			beam(q,q+Vector2(-side*.64,14+12*light),.88,fade("ffe6a4",.36*light))
