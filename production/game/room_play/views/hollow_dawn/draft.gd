extends "res://rooms/plains/p06/visual/paint.gd"
## The organ mouths catch a west wind. Follow a gust across the opening
## from the dry stone steps to the little spill of grain in the gallery.
const Breeze = preload("res://rooms/plains/p06/visual/wind.gd")
const Strokes = preload("../causeway_dawn/strokes.gd")
var wind := Strokes.new()
var view: Rect2
var clock: float
var floor_outline: PackedVector2Array
var hooks: Array[Vector2] = []
var seeds: Array[Vector4] = []
var stems: Array[Vector4] = []
var lips: Array[Rect2] = []
var hero: PlayerMotor
var travel: Vector2

func build(court) -> void:
	halo = court.halo
	floor_outline = court.stone
	hooks.assign(court.hooks)
	lips.assign(court.lips)
	lips.append_array(court.stairs)
	rng.seed = 45126
	for i in 112:
		seeds.append(Vector4(r(0,1230),r(0,687),r(24,83),r(2.1,7.4)))
	for clump in [Vector3(30,455,11),Vector3(159,455,22),Vector3(196,455,17),
		Vector3(259,507,13),Vector3(312,507,10),Vector3(545,613,14),
		Vector3(1000,665,25),Vector3(1046,665,32),Vector3(902,530,29),
		Vector3(934,530,48),Vector3(950,530,58)]:
		for i in 12:
			stems.append(Vector4(clump.x+r(-13,11),clump.y+1,clump.z*r(.35,1.15),r(-1,1)))

func _draw() -> void:
	_silk()
	_ears()
	_dust()
	for slab in lips:
		if not view.grow(100).intersects(slab): continue
		var t := .5+.39*sin(clock*.77+slab.end.x*.16)
		var spot := slab.position + Vector2(t*slab.size.x,0)
		var f := Breeze.field(-spot.x,spot.y,clock)
		var w := minf(48,slab.size.x*.36)
		draw_texture_rect(halo,Rect2(spot-Vector2(70,31),Vector2(140,62)),false,fade(GOLD,.27*f))
		draw_texture_rect(halo,Rect2(spot-Vector2(w,4),Vector2(w*2,8)),false,fade(LIGHT,.65*f))

func _mark(a: Vector2, b: Vector2, width: float, col: Color) -> void:
	var n := (a-b).normalized().orthogonal()*width
	var mid := a.lerp(b,.43)
	wind.mark([a,mid+n,b,mid-n],col)

func _dust() -> void:
	var clip := view.grow(25)
	for i in seeds.size():
		var mote := seeds[i]
		var angle := 3.1*clock+i
		var x := fposmod(mote.x+clock*mote.z+travel.x*.11,1230.)-69.
		var y := mote.y+16*sin(angle*.37)+6*cos(angle*.78)+travel.y*.18
		var a := Vector2(x,y)
		if not clip.has_point(a) or Geometry2D.is_point_in_polygon(a+Vector2(7,4),floor_outline): continue
		var t := Breeze.field(-x,y,clock)
		var alpha := .31+.23*sin(angle)+.29*t
		if hero: alpha *= smoothstep(22,65,a.distance_to(hero.position))
		var col := Color("ffae91") if i%4==0 else Color("fff2bd")
		var b := a+Vector2(1+t,.45*cos(angle))*mote.w
		_mark(a,b,.08*mote.w+.43*absf(cos(angle)),Color(col,alpha))
		if i%6==0:
			_mark(b.lerp(a,.36),b,1.06,Color("fff7ce",alpha))
			glow(b,15,"ffe19b",alpha*.49)
	wind.finish(self)

func _ears() -> void:
	var clip := view.grow(92)
	for i in stems.size():
		var stem := stems[i]
		var a := Vector2(stem.x,stem.y)
		if not clip.has_point(a): continue
		var strength := Breeze.field(-a.x,a.y,clock)
		var h := stem.z
		var bend := .13+.46*strength+.38*stem.w
		var tip := a+Vector2(bend,-1+.17*strength)*h
		var mid := a.lerp(tip,.54)+Vector2(-.12*h,0)
		var stem_width := Vector2.RIGHT*minf(2.1,.09*h)
		var col := Color("13404b").lerp(Color("548d76"),strength)
		wind.mark([a-stem_width,a+stem_width,mid+stem_width*.63,mid-stem_width*.63],col)
		wind.mark([mid-stem_width*.63,mid+stem_width*.63,tip],col.lightened(.18))
		if i%3==0: continue
		var sunlit := Color("ef766a").lerp(Color("ffefab"),.48+.24*stem.w+.25*strength)
		var axis := (tip-mid).normalized()
		var end := tip+axis*minf(h*.33,11)
		_mark(tip-axis*minf(6,h*.18),end,minf(3.3,h*.12),sunlit.darkened(.13))
		_mark(tip,end,minf(1.8,h*.1),sunlit)
		if h>30:
			for side: int in [-1,1]:
				var barb := axis.rotated(side*.53)
				_mark(tip,tip+barb*9,1.24,sunlit)
				_mark(tip-axis*4,tip-axis*4+barb*7,.94,sunlit)
	wind.finish(self)

func _silk() -> void:
	for i in hooks.size():
		var a := hooks[i]
		var reach := 54.+sin(i*37)*23.
		if not view.grow(139).has_point(a): continue
		var gold := Color("e9a961")
		var dark := Color("384659")
		var hook := a+Vector2(0,3)
		var blue := i%3==1
		var fabric := Color("236169") if blue else Color("a14342")
		var left := hook-Vector2(6,0)
		var right := hook+Vector2(6,0)
		var mid := hook
		var top := dark
		for j in 11:
			var t := (j+1)/11.
			var delay := clock-t*.25
			var f := Breeze.field(-hook.x,hook.y,delay)
			var sway := sin(delay*4.+i*.91-t*4.)
			var hem := hook+Vector2(.17+f*.59+.14*sway,1.-.16*f+.03*sway)*reach*t
			var w := (6.-t*1.5)*(1.-t*.22*cos(2.*t+clock*1.84+i))
			var n := (left.lerp(right,.5)-hem).normalized().orthogonal()*w
			var u := hem+n
			var v := hem-n
			var col := fabric.lerp(gold,.16+.16*sway)
			var ridge := hem+n*(.15+.61*sway)
			wind.face([left,mid,ridge,u],[top,top.darkened(.2),col.darkened(.26),col])
			wind.face([mid,right,v,ridge],[top,top,col.lightened(.16),col.darkened(.25)])
			_mark(left,u,.97,Color("ffda88d2"))
			_mark(right,v,.78,Color("ffc87797"))
			left = u
			right = v
			mid = ridge
			top = col
		var tail := Vector2(5,9)
		wind.mark([left,mid,left+tail],fabric)
		wind.mark([mid,right,right+tail*.76],fabric.lightened(.19))
		var thread := a+Vector2(2*Breeze.field(-a.x,a.y,clock),reach*.6)
		l(a,thread,dark,1.7)
		place(thread.x,thread.y,.05*sin(clock*2+i))
		box(-3,0,6,22,dark)
		box(-2,0,2,22,"d9a364")
		box(-3,3,6,2,"a57654")
		box(-3,18,6,1.5,"ffd690")
		reset()
	wind.finish(self)
