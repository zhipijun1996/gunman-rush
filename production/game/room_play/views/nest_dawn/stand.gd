extends "res://rooms/plains/p06/visual/paint.gd"
## Wild stands behind both banks, with taller, wetter leaves sheltering the
## hatch below. The stems and fan ribs are live. Dry filaments draw only once.
const Wind = preload("res://rooms/plains/p06/visual/wind.gd")
const Head = preload("dandelion.gd")
const Strokes = preload("../causeway_dawn/strokes.gd")
# Tip location, radius and stem heel. All positions are in world coordinates.
const FLOWERS := [
	Vector4(277,391,48,315),Vector4(362,402,23,339),
	Vector4(776,302,47,883),
	Vector4(1421,494,125,1670),Vector4(1937,501,55,2153),
	Vector4(2450,411,74,2710),
	Vector4(2781,554,49,2887),Vector4(2864,587,21,2911),
]
const FEET := [629,616,607,1019,944,851,842,858]
const BLADES := [
	Vector4(204,560,112,434),Vector4(174,565,28,383),Vector4(301,571,216,463),
	Vector4(751,598,606,377),Vector4(796,591,744,325),Vector4(987,607,916,407),
	Vector4(1136,613,941,496),
	Vector4(1262,892,1002,546),Vector4(1278,891,1267,471),Vector4(1295,910,1568,589),
	Vector4(1486,938,1166,639),Vector4(1537,920,1396,666),Vector4(1467,972,1640,733),
	Vector4(1740,1023,1510,697),Vector4(1782,1044,1638,663),Vector4(2025,1018,2016,564),
	Vector4(2015,1010,2141,638),Vector4(2067,864,1938,459),Vector4(2132,827,1832,588),
	Vector4(2344,764,2196,554),Vector4(2582,840,2508,535),Vector4(2693,843,2774,554),
	Vector4(2789,789,2630,611),Vector4(2867,824,2834,592),
	Vector4(3149,903,2877,631),Vector4(3225,897,3083,691),Vector4(3293,903,3101,714)
]
var flowers: Array[Sprite2D] = []
var brush := Strokes.new()
var view: Rect2
var travel: Vector2
var clock: float

# Rasterise the fine, intersecting filaments once at follow-camera scale.
# Shared backing preserves the tiny pale strokes when a head turns in wind.
func plant() -> void:
	var sheet := SubViewport.new()
	sheet.transparent_bg = true
	sheet.disable_3d = true
	sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	var rects: Array[Rect2] = []
	var width := 0
	var height := 0
	for f: Vector4 in FLOWERS:
		var half := ceili(f.z*2.22)
		rects.append(Rect2(width,0,2*half,2*half))
		width += 2*half
		height = maxi(height,2*half)
	sheet.size = Vector2i(width,height)
	add_child(sheet)
	var paint := CanvasItemMaterial.new()
	paint.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	for i in FLOWERS.size():
		var f: Vector4 = FLOWERS[i]
		var head := Head.new()
		head.halo = halo
		head.seed_id = int(f.x*947)
		head.radius = f.z
		head.position = rects[i].get_center()
		head.scale = Vector2.ONE*(f.z*.0145)
		head.shedding = i in [0,3,5,6]
		head.self_modulate = Color(1,1,1,.29 if i==4 else .375+f.z*.00157)
		sheet.add_child(head)
		var flower := Sprite2D.new()
		flower.material = paint
		flower.texture = sheet.get_texture()
		flower.texture_filter = TEXTURE_FILTER_LINEAR
		flower.scale = Vector2.ONE/1.45
		flower.region_enabled = true
		flower.region_rect = rects[i]
		add_child(flower)
		flowers.append(flower)

func sample() -> void:
	for i in FLOWERS.size():
		var f: Vector4 = FLOWERS[i]
		var q := Vector2(f.x,f.y)
		var gust := Wind.field(q.x,q.y,clock-.26)-.5
		var span := float(FEET[i])-f.y
		var drift := _depth(f)
		var head := flowers[i]
		head.position = q+drift+Vector2(-.086*span,.039*span)*gust
		head.rotation = -.07*gust+.033*sin(clock*1.76+f.x)
	queue_redraw()

func _depth(f: Vector4) -> Vector2:
	return travel*lerpf(.172,.072,smoothstep(10,118,f.z))

func _draw() -> void:
	for i in FLOWERS.size():
		var f: Vector4 = FLOWERS[i]
		var foot := Vector2(f.w,FEET[i])+_depth(f)
		var head := flowers[i].position
		if not view.grow(f.z+55).intersects(Rect2(foot,head-foot).abs()): continue
		_stalk(foot,head,f.z)
	for i in BLADES.size():
		var leaf: Vector4 = BLADES[i]
		var drift := travel*(.048 if i%3 else .095)
		var foot := Vector2(leaf.x,leaf.y)+drift
		var tip := Vector2(leaf.z,leaf.w)+drift
		if not view.grow(132).intersects(Rect2(foot,tip-foot).abs()): continue
		_fold(foot,tip,i)
	for i in FLOWERS.size():
		var f: Vector4 = FLOWERS[i]
		if f.z<40: continue
		_drift(flowers[i].position,f.z,7+i*19)
	brush.finish(self)

func _drift(origin: Vector2,size: float,phase: int) -> void:
	# Pale seeds fan out to leeward. They lift at first and lose height
	# toward the end of their flight. Fade at both ends of the loop.
	var count := clampi(roundi(size*.11),4,14)
	for i in count:
		var id := i+phase
		var t := fposmod(clock*(.112+.027*sin(id*61.))+id*.6180339,1.)
		var lift := 103.+63.*sin(id*18.142)
		var distance := 407.+142.*sin(id*11.413)
		var start := origin+Vector2.from_angle(PI+sin(id*.87))*size*.76
		var body := start+Vector2(-distance*t,-lift*sin(t*2.79)+17.*sin(id+clock*1.94))
		if not view.grow(40).has_point(body): continue
		var alpha := smoothstep(.0,.15,t)*(1.-smoothstep(.66,1.,t))
		var s := .63+.28*cos(10.7*id)+.14*sin(clock*1.28+id)
		var wind := Wind.field(body.x,body.y,clock)
		var n := Vector2.from_angle(-1.84-.7*wind+.29*sin(id+clock*1.83))*s
		var tip := body+n*16.
		var pale := Color("fffae1",alpha*.77)
		var ivory := Color("fff5d0",alpha*.65)
		slash(body,tip,1.1*s,ivory,.89*s)
		slash(body-n*3,body+n*5,1.83*s,Color("b47f66",.65*alpha),.63)
		beam(body,body+n*4,1.28*s,ivory)
		for j in range(-3,4):
			var side := tip+n.orthogonal()*j*3.44+n*(3.3+sin(j*3.+id))
			slash(tip,side,1.72*s,ivory,.89*s)
			beam(tip,side+n*1.6,.69*s,pale)

func p(points,ink):
	brush.mark(points,co(ink))

func _stalk(a: Vector2,b: Vector2,radius: float) -> void:
	var width := 2.+radius*.067
	var bend := Vector2(a.x+15,lerpf(a.y,b.y,.55))
	var shoulder := b+Vector2((a.x-b.x)*.28,radius*2.)
	var last := a
	var n := Vector2.LEFT*width
	var shadow := Color("326061",.20+.21*radius*.008)
	var edge := Color("ebcf98",.22+.12*radius*.008)
	for j in range(1,22):
		var t := j/21.
		var q := a.bezier_interpolate(bend,shoulder,b,t)
		var side := (q-last).normalized().orthogonal()*width*(.99+.38*cos(4.7*t))
		brush.face([last-n,q-side,q+side,last+n],[shadow,shadow,edge,edge])
		slash(last+n,q+side,.99,edge)
		last = q
		n = side
	for i in 7:
		var tip := b+Vector2.from_angle(PI*.21+i*.187)*radius*(.176+.129*sin(58*i))
		slash(b,tip,width*.41,"53735e6b",2.5)

func _fold(a: Vector2,b: Vector2,index: int) -> void:
	var h := a.y-b.y
	var length := a.distance_to(b)
	var width := length*(.067+.025*cos(index))+.9
	var wind := Wind.field(b.x,b.y,clock-.39)-.5
	var tip := b+Vector2(-.15,.067)*length*wind
	var ctrl := a+Vector2((tip.x-a.x)*.1,-.68*h)
	var bend := tip+Vector2((a.x-tip.x)*.57,.092*h)
	var last := a
	var n := Vector2.ZERO
	var density := (.21 if index%3 else .31)+.056*sin(index)
	var back := Color("2f6c77",density)
	var center := Color("407c79",density+.06)
	var face := Color("91b383",density)
	var light := Color("ffdeb1",density)
	for i in range(1,18):
		var t := i/17.
		var q := a.bezier_interpolate(ctrl,bend,tip,t)
		var side := (q-last).normalized().orthogonal()*width*(1.-.25*t)*sin(t*PI)
		brush.face([last-n,q-side,q,last],[back,back,center,center])
		brush.face([last,q,q+side,last+n],[center,center,face,face])
		if i%4:
			slash(last-n,q-side,1.8,Color(light,density*.63),.44)
		if i>3 and i<15:
			var edge := q-side
			var join := last.lerp(q,.76)
			slash(last,q,1.85,Color(light,density*.44))
			slash(last-n*.61,q-side*.73,3.,Color(back,density*.41))
			if (i+index)%5==0:
				beam(join,edge-(q-last)*.77,width*.27,Color(back,density*.83))
				beam(join,edge,width*.077,Color(light,density*.78))
		last = q
		n = side
