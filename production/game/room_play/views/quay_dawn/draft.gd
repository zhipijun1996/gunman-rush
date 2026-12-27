extends "../dawn/air.gd"
## Only the lit ends move at the wall. The bright crowns in front of the
## mill bend under the visitor as well as under the travelling gust.
const Tea = preload("teahouse.gd")
const Ink = preload("../causeway_dawn/strokes.gd")
const STONE := Color("191932")
const WOOD := Color("77373b")
const BRONZE := Color("c0603e")
const SEED := Color("ffd88a")
var marks := Ink.new()
var stalks: Array[Vector3]
var seed_tint := PackedColorArray()

func build(shore: Node2D) -> void:
	super.build(shore)
	stalks = stems
	stems = []
	rng.seed = 19428
	for i in stalks.size():
		var s := stalks[i]
		var crown := (1.-smoothstep(621,1310,s.x)) if s.y==1201 else .28
		var height: float = r(0.,24.)*(.29+sin(s.x*.046)*.19+cos(s.x*.019)*.16+crown*.71)
		s.z += maxf(0,height)
		stalks[i] = s
		seed_tint.append(Color("ef726b").lerp(Color("ffebaa"),r(.1,.97)))

func _draw() -> void:
	super._draw()
	_crop()
	if view.intersects(Rect2(70,100,325,535)):
		var f := Wind.field(214,385,clock)
		for anchor: Vector2 in Tea.LAMPS: _lantern(anchor)
		_steam()
		glow(Vector2(175,318),82,"ffac53",.15+.08*f)
		glow(Vector2(181,541),64,"ffbc6c",.16+.072*f)
	_draw_lamps()

func _crop() -> void:
	var clip := view.grow(63)
	var here := hero.position+Vector2(0,14) if hero else Vector2(-1000,-1000)
	for i in stalks.size():
		var s := stalks[i]
		var a := Vector2(s.x,s.y)
		if not clip.has_point(a): continue
		var f := Wind.field(a.x,a.y,clock)
		var bend := 1.-smoothstep(7,57,a.distance_to(here))
		var angle := -.18-.93*f
		var drift := (a.x-here.x)*.58*bend
		var v := Vector2(s.z*angle+drift,-s.z*(1.26-.5*f)*(1.-.91*bend))
		var tip := a+v
		var mid := a+v*Vector2(.28,.66)
		var light := seed_tint[i].lerp(Color("ffe797"),f*.3)
		var end := tip+Vector2(-.46*s.z,-s.z*(.32-.36*f)*(1.-.85*bend))
		var dark := Color("285257").lerp(Color("487e65"),.82*f)
		marks.mark([a-Vector2(3,0),mid-Vector2(1.7,0),mid+Vector2(.57,0),a+Vector2(1.4,0)],Color("193d4a"))
		marks.mark([mid-Vector2(1.55,0),tip,mid+Vector2(.59,0)],dark)
		marks.mark([a-Vector2(2,0),a+v*Vector2(.49,.77),a+Vector2(1.1,0)],dark)
		var n := (end-tip).normalized().orthogonal()*minf(2.6,s.z*.19)
		var knee := tip.lerp(end,.48)
		marks.mark([mid,knee+n*.73,end,knee-n],light)
		marks.mark([knee,end,knee-n*.74],Color("ffefad"))
	marks.finish(self)

func _lantern(anchor: Vector2) -> void:
	var upper := anchor.y<300
	var k := .9 if upper else 1.07
	var f := Wind.field(anchor.x,anchor.y,clock-.22)
	var sway := .087+.16*f+.027*sin(3.26*clock+anchor.x)
	var v := Vector2.DOWN.rotated(sway)
	var axle := anchor+v*(47 if upper else 54)
	var fire := .76+.12*sin(clock*3.27+anchor.x)+.063*cos(clock*8.03)
	glow(axle,96*k,"ffac50",.37*fire)
	glow(axle,49*k,"ffd166",.57*fire)
	l(anchor,axle,STONE,2.48)
	l(anchor+Vector2(1,0),axle+Vector2(1,0),SEED,1.14)
	var a := anchor.lerp(axle,.32)
	ring(a,3.3,WOOD,2.1)
	dot(a,1.7,SEED)
	place(axle.x,axle.y,sway,k)
	oval(Vector2.ZERO,17,24,STONE)
	oval(Vector2.ZERO,15.6,22,"c14437")
	oval(Vector2.ZERO,13,21,"fe7e3e")
	oval(Vector2.ZERO,10,19,"ffd478")
	oval(Vector2(-1,-2),6,13,"ffe598")
	for y in range(-15,16,5):
		var w := 15*sqrt(1.-pow(y/22.,2))
		l(Vector2(-w,y),Vector2(w,y),"b13b3356",.96)
	for side in [-1,1]:
		line([Vector2(side*5,-19),Vector2(side*12,-8),Vector2(side*12,6),Vector2(side*6,19)],"a53c32",1.16)
	for y in [-22,17]:
		box(-12,y,24,6,STONE)
		box(-10,y+1,20,3,BRONZE)
		box(-9,y+1,18,1,SEED)
	glow(Vector2(-1,-1),31,"ffda6c",fire*.61)
	dot(Vector2(0,25),2.1,SEED)
	reset()
	var knot := axle+v*25*k
	var flutter := Wind.field(knot.x,knot.y,clock-.55)
	var mid := knot+Vector2(-5.*flutter,12)*k
	var tip := mid+Vector2(-15.*flutter,14.-8.*flutter)*k
	line([knot,mid,tip],WOOD,2.17)
	beam(mid,tip+Vector2(-3,0),3.7,"bf4544")
	beam(mid,tip+Vector2(1,2),2.4,"fa7558")
	dot(mid,2.5,WOOD)
	dot(mid-Vector2(0,.5),1.5,SEED)

func _steam() -> void:
	for j in 2:
		var origin := Vector2(213,515) if not j else Vector2(174,528)
		var pts := PackedVector2Array()
		var inks := PackedColorArray()
		var height := 48.-j*19.
		for i in 13:
			var u := i/12.
			var t := clock*3.5-9*u+j
			var steam := origin+Vector2(5*sin(t)*u-11.*u*u,-u*height)
			pts.append(steam)
			inks.append(Color(Color("fff4ce"),.89*(1.-u)))
			if i%3==1: glow(steam,10.+u*15,"fff4df",.31*(1.-u))
		draw_polyline_colors(pts,inks,2.2 if not j else 1.45,true)

func _draw_lamps() -> void:
	if view.end.x<1470: return
	for x in [1735,1811,1886]:
		var root := Vector2(x,555)
		if not view.grow(169).has_point(root): continue
		var power := .86+.094*cos(clock*3.7+x)+.04*cos(clock*7.+x)
		glow(root,42,"ff913e",.39*power)
		var a := root+Vector2(-6,20)
		var b := root+Vector2(6,20)
		var high := Color(Color("ffd58b"),.23*power)
		var low := Color(high,0)
		draw_polygon([a,b,b+Vector2(42,144),a+Vector2(-42,144)],[high,high,low,low])
	for j in 6:
		var a := Vector2(1576+j*58,805)
		if not view.grow(65).has_point(a): continue
		var wave := .44+.25*sin(clock*2.21+j)+.09*sin(clock*5.32-j*4.7)
		glow(a+Vector2(0,4),43,"ff803b",.34*wave)
		for x in [-14,-5,4,13]:
			box(a.x+x,a.y,2.56,9,fade("ffb366",wave))
