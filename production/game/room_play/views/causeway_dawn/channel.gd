extends "../dawn/vista.gd"
## From the east the pale band appears to be sky between banks of blossom.
## The ripples resolve as the river turns through both eyes of the bridge.
const CURRENT := Vector2(.151,.207)
const REFLECTION := Color("ffe1a7")
const REED := Color("2c6376")
const Strokes = preload("strokes.gd")
var hems := Strokes.new()
var depths := Strokes.new()
var reflection := Strokes.new()
var ripples := Strokes.new()
var patches := {}

class Glint:
	var speed: float
	var offset: Vector2
	var span: Vector2
	var ink: Color
	var width: float
	var bend: float

# Mooring position on the far bank, distance out from it and sail scale.
const FLEET := [
	Vector3(71,29,.38),Vector3(321,64,.73),Vector3(413,41,.49),
	Vector3(891,22,.45),Vector3(1052,32,.68),Vector3(1278,18,.38),
	Vector3(1423,57,.67),Vector3(1484,42,.42),Vector3(1853,30,.54),
	Vector3(2211,65,.93),Vector3(2322,34,.56),Vector3(2810,80,1.05),
	Vector3(2944,35,.55),Vector3(2987,30,.35),Vector3(3285,13,.33)
]

func landscape() -> void:
	sky(Vector2(1382,514),Vector2(.325,.25),1.02)
	wash(Rect2(-750,-80,4940,680),Color("18455f68"),Color("4b8d9d00"))
	_bank(0,364,.088,.67,Color("ebfbfcde"))
	_water()
	_fleet()
	_bank(3,514,.103,.79,Color("f3fbffe7"))
	_bank(4,701,.070,1.01,Color.WHITE)
	rays(sun,1190,.082)
	wash(Rect2(-50,936,3590,432),Color("37698d00"),Color("265b70"))
	# Recess behind the veil. It should only read as an interior on discovery.
	if view.end.y>823 and view.position.x<1200 and view.end.x>800:
		wash(Rect2(800,820,400,346),Color("33587700"),Color("416b7d"))
		wash(Rect2(800,1166,400,211),Color("416b7d"),Color("82aa9e"))
		glow(Vector2(1000,1392),223,"ffd293",.42)

func _bank(index: int,y: float,slope: float,k: float,tint: Color) -> void:
	# Keep the foot of each brush column still in the sheared bank and
	# submit the entire moving fringe with a single texture binding.
	var bias: Vector2 = travel*Dawn.PARALLAX[index]
	var tex: Texture2D = Dawn.BANKS[index]
	var base := Vector2(-238,y)+bias
	var h := tex.get_height()*k
	var step := 24.*1.32
	var start := maxi(0,floori((view.position.x-base.x-48)/step))
	var stop := mini(125,ceili((view.end.x-base.x+48)/step))
	if base.y+(start*step-238)*slope>view.end.y+24: return
	if base.y+h+(stop*step-238)*slope<view.position.y-24: return
	draw_set_transform_matrix(Transform2D(Vector2(1,slope),Vector2.DOWN,Vector2(0,-bias.x*slope)))
	var prev: Vector2
	var old: Color
	var uvs := PackedVector2Array()
	for n in range(start,stop+1):
		var q := base+Vector2(n*step,0)
		var wind := Wind.field(q.x,q.y+160,clock)-.5
		var edge := q+Vector2(-19,11)*wind*(.74+index*.25)
		var color := tint.lerp(tint*Color("d5dcff"),.19-wind*.36)
		if n>start:
			var u := n/125.
			hems.face([prev,edge,q+Vector2(0,h),q+Vector2(-step,h)],[old,color,tint,tint])
			uvs.append_array([Vector2(u-.008,0),Vector2(u,0),Vector2(u,1),Vector2(u-.008,1)])
		prev = edge
		old = color
	hems.finish(self,uvs,tex.get_rid())
	reset()

func _course(x: float) -> float:
	return 513+x*.086+31*cos(.00475*x+1.45)+13*sin(.009*x)

func _water() -> void:
	var drift := travel*CURRENT
	var river := view.grow(173)
	if river.end.y<420+drift.y: return
	var begin := floori((river.position.x-drift.x)/30.)
	var end := ceili((river.end.x-drift.x)/30.)
	var uvs := PackedVector2Array()
	var last: Vector2
	var far: Color
	var near: Color
	for i in range(begin,end+1):
		var x := i*30.
		var a := Vector2(x,_course(x))+drift
		var dx := sun.x-a.x
		var sheen := exp(-dx*dx/162000.)
		var back := Color("a6c7bc").lerp(Color("ffe1ac"),sheen*.92)
		var deep := Color("3a8395").lerp(Color("638e96"),.57+.22*sin(x*.016))
		if i>begin and a.y<=river.end.y and a.y+390>=river.position.y:
			var s := Vector2(0,97)
			var d := Vector2(0,374)
			var fog := Vector2(0,-45)
			depths.face([last+fog,a+fog,a,last],[Color(far,0),Color(back,0),back,far])
			depths.face([last,a,a+s,last+s],[far,back,deep,near])
			depths.face([last+s,a+s,a+d,last+d],[near,deep,REED,REED])
			var shine := Color("fff9ee3c")
			var faint := Color("d6eae90b")
			var u := (x+800)/4900.
			var start := u-30./4900.
			reflection.face([last,a,a+s*1.9,last+s*1.9],[faint,faint,shine,shine])
			uvs.append_array([Vector2(start,.925),Vector2(u,.925),Vector2(u,.68),Vector2(start,.68)])
			var light := Color("fee1b280")
			_ripple(last,a+Vector2(5,-.8),1.3,light)
			_reflections(i,a,sheen)
		last = a
		far = back
		near = deep

	# Three runs share the same canvas transform. Keep the reflected sky
	# between the water mass and the wind marks even at a crop boundary.
	depths.finish(self)
	reflection.finish(self,uvs,Dawn.SKY.get_rid())
	ripples.finish(self)

func _ripple(a: Vector2,b: Vector2,w: float,tint: Color,bend:=0.) -> void:
	var n := (a-b).normalized().orthogonal()
	var m := a.lerp(b,.4)+n*bend
	ripples.mark([a,m+n*w,b,m-n*w],tint)

func _ripples_at(index: int) -> Array[Glint]:
	if patches.has(index): return patches[index]
	var patch: Array[Glint] = []
	rng.seed = 33400+index
	for k in 10:
		var spot := Glint.new()
		spot.speed = r(.9,1.8)
		spot.offset = Vector2(r(-8,36),r(2,183))
		spot.span = Vector2(r(11,102),r(-8,1))
		spot.ink = pick([Color("d8ebd0"),Color("397d89"),Color("276d7d"),REFLECTION])
		spot.width = r(.4,2.45)
		spot.bend = r(-2,2)
		patch.append(spot)
	patches[index] = patch
	return patch

func _reflections(i: int,a: Vector2,sheen: float) -> void:
	# The wavelets keep their bank coordinates as the camera moves.
	# Include their longest reach to the left and the full tidal drift.
	if a.y+192<view.position.y or a.y-8>view.end.y: return
	if a.x+47<view.position.x or a.x-137>view.end.x: return
	var patch := _ripples_at(i)
	for k in patch.size():
		var spot := patch[k]
		var v := sin(clock*spot.speed+i+k*.35)
		var pos := a+spot.offset+Vector2(6*v,0)
		var reach := Vector2(spot.span.x*(1+.15*v),spot.span.y)
		var peak := .095+.049*v+sheen*.08
		_ripple(pos,pos-reach,spot.width,Color(spot.ink,peak),spot.bend)
		if k%4 or sheen<.35: continue
		_ripple(pos,pos-reach*.54,1.35,Color(REFLECTION,(.35+.25*v)*sheen))

func _fleet() -> void:
	var drift := travel*CURRENT
	for z: Vector3 in FLEET:
		var age := clock*.91+z.x
		var berth := Vector2(z.x-4.6*sin(age*.16),_course(z.x)+z.y+.96*sin(age*1.63))+drift
		if not view.grow(83).has_point(berth): continue
		var f := Wind.field(berth.x,berth.y,clock)
		var k := z.z
		place(berth.x,berth.y,.028*sin(age),k)
		_skiff(f,age)
		reset()

# The small pennants, seams and broken reflections use the same brush.
func p(points,ink):
	hems.mark(points,co(ink))

func _skiff(wind: float,age: float) -> void:
	var clear := .66+.09*sin(age*.19)
	var ink := Color("365e73").lerp(Color("729293"),.24)
	var hull := Color(ink,clear)
	var timber := Color("674b5c8a")
	var tip := Vector2(5,-44)
	# The leech bows to leeward. The masthead stays fixed to the hull.
	var clew := Vector2(-18-wind*6,-6)
	var bow := Vector2(-11-wind*5,-26)
	var tack := Vector2(1,-12)
	var spur := Vector2(14,-14)
	var edge := Vector2(11,-31)
	var sand := Color("ffe5ac94")
	var silk := Color("e99d7ca1")
	var shade := Color("9b69767b")
	l(Vector2(1,-1),tip,hull,1.5)
	l(Vector2(-24,-5),tip,"664f600f",1)
	draw_polygon([clew,bow,tip,tack],[sand,silk,sand,shade])
	draw_polygon([tack,tip,edge,spur],[hull,shade,sand,silk])
	line([clew,bow,tip,edge,spur],Color(ink,.39),1.25)
	l(tip,tack,hull,1.1)
	l(tack,clew,"ffe6ad96",1.53)
	for i in range(1,4):
		var t := i*.25
		var a := tip.lerp(bow,t*2) if i<3 else bow.lerp(clew,.54)
		var b := tip.lerp(tack,t)
		slash(a,b,.85,"94627569",1.)
	var tail := tip+Vector2(-8-8*wind,2*sin(age*2))
	beam(tip,tail,1.6,"9d595e9a")
	hems.finish(self)
	super.p([Vector2(-27,-8),Vector2(-14,-4),Vector2(13,-4),Vector2(23,-6),Vector2(15,0),Vector2(-19,0)],hull)
	beam(Vector2(-18,-3),Vector2(18,0),2.1,timber)
	slash(Vector2(-28,-6),Vector2(19,-4),1.3,sand)
	for i in 8:
		var q := Vector2(-21+sin(i*23+age)*11,2+3.35*i)
		var delta := Vector2(37+sin(age*1.53+i)*11,-1.1)
		var tint := Color(ink,.27-.03*i) if i%3 else Color(silk,.21)
		slash(q,q+delta,1.9,tint)
	slash(Vector2(-31,1.4),Vector2(46+13*wind,1),1.3,"fee6ac8f")
	hems.finish(self)
