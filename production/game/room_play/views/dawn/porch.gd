extends RefCounted
## P01 hayloft. Everything is drawn in the straw screen's local coordinates.
## The posts and the back of the gun rack are on the far side of the path.
const Dawn = preload("room.gd")
const Faces = preload("res://rooms/plains/p06/visual/faces.gd")
const Wind = preload("res://rooms/plains/p06/visual/wind.gd")
const MEADOW = preload("res://rooms/plains/dawn/props/meadow.png")
const DARK := Color("17223a")
const SKY := Color("ffe99e")
const SEAMS := [804.0, 822.0, 891.0]
const DRUM := Vector2(942,834)
const BACK := Rect2(696,844,240,160)

var pen: Node2D
var rng := RandomNumberGenerator.new()
var straw_points := PackedVector2Array()
var straw_colors := PackedColorArray()
var straw_indices := PackedInt32Array()

static func fixed(art: Node2D) -> void:
	var mill := new()
	mill.pen = art
	mill.rng.seed = 389
	mill._wall()
	mill._post(750)
	mill._post(920)
	mill._loft()
	mill._sill()

func _r(lo: float, hi: float) -> float:
	return rng.randf_range(lo,hi)

func _wash(x: float, y: float, w: float, h: float, top: Color, bottom: Color) -> void:
	pen.draw_polygon([Vector2(x,y),Vector2(x+w,y),Vector2(x+w,y+h),Vector2(x,y+h)],
			[top,top,bottom,bottom])

func _band(x: float, y: float, w: float, h: float, ink: Color) -> void:
	pen.draw_rect(Rect2(x,y,w,h),ink)

func _glow(p: Vector2, size: Vector2, tint: Color) -> void:
	var halo := Rect2(p-size,size*2)
	var lit := halo.intersection(BACK)
	var scale := Dawn.halo.get_size()/halo.size
	pen.draw_texture_rect_region(Dawn.halo,lit,Rect2((lit.position-halo.position)*scale,lit.size*scale),tint)

# Short tapered strokes split the long grain at the end of a cut.
func _grain(x: float, y: float, w: float, h: float, count: int, horizontal := false) -> void:
	var splinters := Faces.new()
	var along := Vector2.RIGHT if horizontal else Vector2.DOWN
	var across := Vector2.DOWN if horizontal else Vector2.RIGHT
	var height := w if horizontal else h
	var width := h if horizontal else w
	for i in count:
		var len := height*_r(.04,.39)
		var a := Vector2(x,y)+along*_r(0,height-len)+across*_r(1,width-1)
		var b := a+along*len+across*_r(-1.3,1.3)
		var c := a.lerp(b,_r(.08,.65))+across*_r(.35,1.4)
		splinters.triangle(a,b,c,Color("ffe9ad2c") if i%3==0 else Color("1616314c"))
	splinters.submit(pen)

func _rivet(p: Vector2, size: float) -> void:
	pen.draw_circle(p+Vector2(-.4,.9),size+1,DARK,true,-1,true)
	pen.draw_circle(p,size,Color("a85e45"),true,-1,true)
	pen.draw_circle(p+Vector2(.19,-.28)*size,size*.72,Color("f4b664"),true,-1,true)
	pen.draw_line(p+Vector2(.09,-.7)*size,p+Vector2(.65,-.3)*size,Color("fff6c1"),.85,true)

func _wall() -> void:
	_wash(696,844,240,160,Color("1d263e"),Color("b67f66"))
	var edges := [696,719,747,770,789,804,822,845,869,891,910,936]
	for i in range(1,edges.size()):
		var x: int = edges[i-1]
		var w: int = edges[i]-x
		var c := Color("28334b").lerp(Color("47536a"),_r(0,.78))
		_wash(x+.7,844,w-1,160,c,Color("9a8677").lerp(Color("726071"),_r(.1,.95)))
		_band(x+w-2,844,1,160,Color("f8c08b41"))
		_grain(x+1,844,w-2,157,18)
		if i%2:
			var p := Vector2(x+w*_r(.24,.68),_r(892,971))
			_glow(p,Vector2(7,17),Color("341c3257"))
			pen.draw_polyline([p+Vector2(1,-17),p+Vector2(-2,-1),p+Vector2(1,6),p+Vector2(0,23)],
					Color("311b3636"),1,true)
	# Cool reflected light in the eaves gives way to the raking morning sun.
	_glow(Vector2(699,965),Vector2(71,172),Color("ffb58980"))
	_glow(Vector2(866,997),Vector2(138,95),Color("ffc1875d"))
	_wash(696,844,240,76,Color("121b37e9"),Color("18324700"))
	for x: float in SEAMS:
		var w := 2.4 if x==822 else 4.4
		var edge := x-w*.5
		_glow(Vector2(x,902),Vector2(w*6,131),Color("ffa25c69"))
		_wash(edge-1,844,w+2,160,Color("ffc363"),Color("ffd48e33"))
		_wash(edge,844,w,160,Color("fffdde"),Color("ffbd7a6c"))
		for i in 8:
			var y := _r(847,976)
			pen.draw_colored_polygon([Vector2(edge-1,y),Vector2(edge+_r(.2,2),y+2),
					Vector2(edge-1,y+_r(4,19))],Color("713f4050"))
		# Each shaft keeps one hard leading edge and a much softer fringe.
		var a := Vector2(x,844)
		var b := a+Vector2(-75,160)
		pen.draw_polygon([a-Vector2(w,0),a+Vector2(w,0),b+Vector2(28,0),b-Vector2(7,0)],
				[Color("ffe6a77d"),Color("fff1bc65"),Color("ffc78503"),Color("fff5b535")])
		pen.draw_polygon([a,a+Vector2(9,0),b+Vector2(52,0),b],
				[Color("ffdcc149"),Color("ffd68600"),Color("fff49300"),Color("ffd1771b")])
	_glow(Vector2(790,973),Vector2(109,117),Color("ffe4978c"))
	_wash(696,844,240,15,Color("271833a9"),Color("27203600"))
	_band(696,844,3,160,Color("282541b0"))
	_wash(698,852,1,152,Color("f8a27b4c"),Color("ffd494"))
	_wash(699,844,4,160,Color("181d35c3"),Color("8e483b88"))
	_wash(702,853,1,151,Color("89544e23"),Color("ffb673bf"))

func _post(x: float) -> void:
	# Cast shadows are on the boarding, never the actor's travel plane.
	_wash(x-27,844,23,160,Color("15193888"),Color("4925471a"))
	for side in [-1,1]:
		var p := Vector2(x-14,900)
		var q := Vector2(x+side*48-14,849)
		var v := Vector2(5,side*5)
		for shadow in Geometry2D.intersect_polygons([p-v,p+v,q+v,q-v],
				[BACK.position,Vector2(936,844),BACK.end,Vector2(696,1004)]):
			pen.draw_colored_polygon(shadow,Color("15183664"))
	_wash(x-10,844,20,160,DARK,Color("644557"))
	_wash(x-7,844,13,160,Color("4f3948"),Color("cb8654"))
	_wash(x+5,844,3,160,Color("936253"),Color("ffc16f"))
	_band(x-6,844,1,160,Color("fdcd883b"))
	_grain(x-6,844,11,159,24)
	var knot := Vector2(x+1,948 if x==750 else 934)
	pen.draw_polyline([knot+Vector2(-2,-24),knot-Vector2(1,7),knot+Vector2(2,0),
			knot+Vector2(1,9),knot+Vector2(-1,16)],Color("491e365f"),1.1,true)
	pen.draw_line(knot-Vector2(1,5),knot+Vector2(1,1),Color("f5b2779c"),.8,true)
	_glow(Vector2(x+7,951),Vector2(18,65),Color("ffc66b4a"))
	for side in [-1,1]:
		var p := Vector2(x,895)
		var q := Vector2(x+side*49,843)
		var v := Vector2(1,side)
		pen.draw_line(p,q,Color("27223a"),14,true)
		pen.draw_line(p,q,Color("80514a"),9.2,true)
		pen.draw_line(p-v*1.7,q-v*1.7,Color("b57554"),2,true)
		pen.draw_line(p-v*3,q-v*3,Color("ffb165") if side<0 else Color("d58151"),1,true)
		pen.draw_line(p.lerp(q,.21),q,Color("39284191"),1.4,true)
		pen.draw_line(p.lerp(q,.3)+v*2,p.lerp(q,.69)+v*2,Color("f2bb843c"),1.4,true)
		_rivet(p.lerp(q,.62),1.8)
	pen.draw_colored_polygon([Vector2(x-13,882),Vector2(x,890),Vector2(x+13,882),
			Vector2(x+10,904),Vector2(x,909),Vector2(x-10,904)],Color("27304a"))
	pen.draw_polyline([Vector2(x-10,884),Vector2(x,891),Vector2(x+11,884)],Color("df975f"),1.6,true)
	pen.draw_polyline([Vector2(x-9,901),Vector2(x,905),Vector2(x+9,901)],Color("468287"),2.2,true)
	_rivet(Vector2(x,896),3.6)
	for y in [906,913,985,999]:
		_band(x-12,y-1,24,6,DARK)
		_band(x-11,y,21,3,Color("457075"))
		_band(x-10,y,18,1,Color("eaa868"))
		_band(x+6,y,2,3,Color("ffdf98"))
	_wash(x-11,989,21,9,Color("1e2d46"),Color("435065"))
	_rivet(Vector2(x,994),1.7)
	_glow(Vector2(x,999),Vector2(37,8),Color("341a33a9"))
	_wash(x-51,844,minf(102,936-x+51),62,Color("181b3aab"),Color("20213d00"))

func _sill() -> void:
	_wash(548,1004,872,10,Color("9e6547"),Color("332539"))
	_band(548,1004,872,2.8,Color("ffce83"))
	_band(548,1004,872,1.15,Color("fff8cf"))
	_band(548,1013,872,1,Color("e68d5b"))
	for x in range(548,1410,81):
		_grain(x,1006,minf(81,1420-x),7,11,true)
		_band(x+_r(0,36),1006,_r(5,38),.9,Color("ffdc8981"))
	# Brass corner guard at the lip of the first jump.
	_wash(548,1005,4,88,Color("fead57"),Color("84465800"))
	_wash(548,1005,1,66,Color("fff0a5"),Color("ff945e00"))
	for x in [550,686,750,831,920,976,1096,1205,1327,1412]:
		_band(x,1004,7,10,DARK)
		_band(x+1,1004,5,8,Color("9e5c49"))
		_band(x+1,1004,5,2,Color("fff4b6"))
		_rivet(Vector2(x+3.5,1009),1.35)
	# Empty sockets remain in the ground after the pistol has been taken.
	pen.draw_texture_rect(Dawn.halo,Rect2(738,999,104,12),false,Color("30203dcf"))
	for side in [-1,1]:
		var a := Vector2(790+side*14,1003)
		var b := a+Vector2(side*4,-15)
		pen.draw_line(a,b,DARK,8,true)
		pen.draw_line(a,b,Color("298073"),4,true)
		pen.draw_line(a+Vector2(1.4,0),b+Vector2(1.4,0),Color("ffb660"),1,true)
		_band(b.x-4,b.y,8,3,Color("f5b05f"))
		_band(b.x-3,b.y,6,1.3,Color("fffaca"))
	_band(769,999,42,5,DARK)
	_band(770,1000,40,2,Color("8f5847"))
	_band(771,999,38,1,SKY)

static func _in_view(art: Node2D, bounds: Rect2) -> bool:
	var view := art.get_global_transform_with_canvas().affine_inverse()*art.get_viewport_rect()
	return view.intersects(bounds)

# The visible face winds more slowly than the drum (4:1). Integrate the
# changing radius over 160 px of curtain to keep its six spokes legible at 30 fps.
static func wheel(art: Node2D, f: float) -> void:
	if not _in_view(art,Rect2(918,811,48,48)): return
	var r := 12.+7.*f
	art.draw_circle(DRUM+Vector2(-2,3),r+1.5,Color("181932a1"),true,-1,true)
	art.draw_circle(DRUM,r+1,DARK,true,-1,true)
	if f>0:
		art.draw_circle(DRUM,r-.8,Color("975237"),true,-1,true)
		for i in 3:
			art.draw_arc(DRUM,11+(2*i+2)*f,0,TAU,36,Color("efb463"),1.1,true)
	art.draw_set_transform(DRUM,-40./7.*log(r/12.))
	art.draw_texture_rect_region(MEADOW,Rect2(-12.5,-12.5,25,25),Rect2(536,130,324,324))
	art.draw_set_transform(Vector2.ZERO)
	art.draw_circle(DRUM,1.9,Color("b36543"),true,-1,true)
	art.draw_circle(DRUM+Vector2(.5,-.7),1.45,Color("fff4b5"),true,-1,true)
	art.draw_arc(DRUM,r-1,-1.26,-.39,10,Color("ffefae"),1.2,true)

static func shaft(art: Node2D, elapsed: float) -> void:
	if not _in_view(art,Rect2(690,840,253,171)): return
	for x: float in SEAMS:
		var sun := Wind.field(x,844,elapsed)
		var a := Vector2(x,845)
		var b := Vector2(x-69,1004)
		var c := Color(SKY,.09+.2*sun)
		art.draw_polygon([a-Vector2(2,0),a+Vector2(5,0),b+Vector2(21,0),b-Vector2(11,0)],
				[c,c,Color(SKY,0),Color(SKY,.09*sun)])
		art.draw_texture_rect(Dawn.halo,Rect2(b-Vector2(41,6),Vector2(82,12)),false,Color(SKY,.46*sun))
	var dust := PackedVector2Array()
	var light := PackedColorArray()
	for i in 36:
		var x := 705+fposmod(i*79.39-elapsed*(11+i%7),207.)
		var fall := fposmod(i*31.7+elapsed*(3+i%4),129.)
		var y := 858+fall+5*cos(elapsed*1.8+i)
		var ray := x+.46*(y-845)
		var spill := minf(absf(ray-SEAMS[0]),minf(absf(ray-SEAMS[1]),absf(ray-SEAMS[2])))
		var bright := (1-smoothstep(2,31,spill))*smoothstep(0,21,fall)*(1-smoothstep(113,129,fall))
		if bright<.035: continue
		dust.append(Vector2(x,y))
		dust.append(Vector2(x+1+i%3,y+.7*sin(i+2.5*elapsed)))
		light.append(Color(SKY,bright*(.52+.29*cos(elapsed*2+i))))
	if not dust.is_empty(): art.draw_multiline_colors(dust,light,1,true)

# Keep the soft square caps and the solid core of the 1 and 2.5 px strokes.
# Sharing eight vertices avoids eighteen separately tracked triangles per stalk.
func _stroke(i: int, a: Vector2, b: Vector2, c: Color, half_core: float, fringe: float) -> void:
	var along := (b-a).normalized()
	var side := along.orthogonal()
	var d := side*half_core
	var q := side*(half_core+fringe)
	var e := along*fringe
	straw_points[i] = a+d
	straw_points[i+1] = b+d
	straw_points[i+2] = b-d
	straw_points[i+3] = a-d
	straw_points[i+4] = a+q-e
	straw_points[i+5] = b+q+e
	straw_points[i+6] = b-q+e
	straw_points[i+7] = a-q-e
	var clear := Color(c,0)
	straw_colors[i] = c
	straw_colors[i+1] = c
	straw_colors[i+2] = c
	straw_colors[i+3] = c
	straw_colors[i+4] = clear
	straw_colors[i+5] = clear
	straw_colors[i+6] = clear
	straw_colors[i+7] = clear

func _bundle(vertices: int) -> void:
	straw_points.resize(vertices)
	straw_colors.resize(vertices)
	# One index pattern serves the solid face, then each of its four sides.
	var strokes := vertices/8
	for i in range(straw_indices.size()/30,strokes):
		for k in [0,1,2,0,2,3, 0,4,5,0,5,1, 1,5,6,1,6,2,
				2,6,7,2,7,3, 3,7,4,3,4,0]:
			straw_indices.append(8*i+k)
	var indices := straw_indices.slice(0,strokes*30)
	RenderingServer.canvas_item_add_triangle_array(pen.get_canvas_item(),indices,straw_points,straw_colors)

# Individual sheaves are tied at the waist, then staggered as a stack.
func _sheaf(x: float, y: float, w: float, h: float) -> void:
	var bow := _r(-4,4)
	var tie := y+h*_r(.39,.64)
	var umber := Color("613f3b").lerp(Color("8f5437"),_r(.1,.91))
	var straw := Color("bd7346").lerp(Color("f8b65e"),_r(.15,.82))
	var l := x+3+bow*.4
	var r := x+w-3+bow*.4
	pen.draw_polygon([Vector2(x+2,y),Vector2(x+w-2,y),Vector2(r,tie),Vector2(x+w,y+h),
			Vector2(x,y+h),Vector2(l,tie)],[umber,umber,umber,straw,straw,umber])
	# Reserve two segments per stem. All pale tips follow the stems, in
	# original paint order, with room for one extra highlight per tip.
	var stem := 0
	var tip := floori(w*.5)*16
	straw_points.resize(tip*2)
	straw_colors.resize(tip*2)
	for i in range(1,floori(w),2):
		var p := Vector2(x+i+_r(-3,3),y+h+_r(-5,4))
		var a := Vector2(x+w*.5+bow+(i-w*.5)*.7,tie)
		var b := Vector2(x+i+_r(-3,3),y+_r(-4,4))
		var grain := umber.lerp(straw,_r(0,1))
		_stroke(stem,p,a,grain,.625,1.25)
		_stroke(stem+8,a,b,grain.darkened(.19),.625,1.25)
		stem+=16
		var end := p.lerp(a,_r(.09,.49))
		var glow := Color("fff19d").lerp(straw,_r(.1,.8))
		_stroke(tip,p,end,glow,.25,.625)
		tip+=8
		if i%5==0:
			_stroke(tip,b,a,Color("fcc37892"),.25,.625)
			tip+=8
	_bundle(tip)
	var arch := [Vector2(x,tie-1),Vector2(x+w*.5+bow,tie+1),Vector2(x+w,tie-2)]
	pen.draw_polyline(arch,Color("4a3238"),4.3,true)
	pen.draw_polyline(arch,Color("c08056"),1.35,true)
	pen.draw_line(arch[1]-Vector2(1,2),arch[1]+Vector2(3,5),Color("e7aa66"),1.7,true)

# The load presses out against the ropes between pairs of iron straps.
func _lash(x: float, y: float, end: float, bow: float) -> void:
	var rope := PackedVector2Array()
	var twist := PackedVector2Array()
	for i in 37:
		var u := i/36.
		var a := Vector2(x+sin(u*PI)*bow+sin(u*PI*7),lerpf(y,end,u))
		rope.append(a)
		twist.append(a+Vector2(-1,1))
		twist.append(a+Vector2(1.6,-.8))
	pen.draw_polyline(rope,Color("2e213bcf"),6,true)
	pen.draw_polyline(rope,Color("b86746"),3.2,true)
	pen.draw_multiline(twist,Color("ffcd7ca3"),1.5,true)
	pen.draw_polyline([Vector2(x-4,y),Vector2(x-3,y+10),Vector2(x+3,y+11),
			Vector2(x+4,y)],Color("1d2e42"),3.3,true)
	_band(x-4,y+8,8,1.5,Color("ffbc62"))

func _loft() -> void:
	_wash(696,410,280,434,Color("6e3b36"),Color("211e36"))
	for shelf in [425,628]:
		var h := 38.5 if shelf==425 else 39.6
		for j in 5:
			var y: float = shelf+j*h
			var edges := [705,771,838,902,967] if j%2 else [705,738,802,872,934,967]
			for i in range(1,edges.size()):
				_sheaf(edges[i-1],y,edges[i]-edges[i-1]-1,h-2)
		_wash(696,shelf,280,199,Color("431d350a"),Color("4127407d"))
		_wash(696,shelf,280,56,Color("141d3ada"),Color("33173800"))
		pen.draw_polygon([Vector2(710,shelf+16),Vector2(819,shelf+4),Vector2(729,shelf+190),Vector2(710,shelf+189)],
				[Color("10193199"),Color("16173378"),Color("1b173d1f"),Color("1f173948")])
		pen.draw_polygon([Vector2(927,shelf+19),Vector2(966,shelf+9),Vector2(963,shelf+191),Vector2(838,shelf+191)],
				[Color("ffc76333"),Color("ffdc8649"),Color("fdac5e11"),Color("fdb96103")])
		_lash(750,shelf+2,shelf+198,-6)
		_lash(919,shelf+2,shelf+198,11)
		for x in [697,962]:
			_band(x,shelf,13,201,DARK)
			_band(x+2,shelf,9,201,Color("6e413c"))
			_band(x+7,shelf,4,201,Color("a86448"))
			_grain(x+1,shelf,9,201,42)
	_wash(696,438,280,388,Color("18284c00"),Color("15213797"))
	_wash(975,426,1,399,Color("fff9bc"),Color("feb87683"))
	for y in [410,611,823]:
		_lintel(y)
	# A forged saddle under the drum, riveted into the end of the lintel.
	pen.draw_colored_polygon([Vector2(911,826),Vector2(950,818),Vector2(971,826),
			Vector2(969,843),Vector2(943,849),Vector2(916,842)],DARK)
	pen.draw_colored_polygon([Vector2(913,828),Vector2(948,821),Vector2(969,826),
			Vector2(968,841),Vector2(941,845),Vector2(917,840)],Color("345464"))
	pen.draw_polyline([Vector2(915,833),Vector2(949,821),Vector2(968,826)],Color("eda25f"),1.7,true)
	_rivet(Vector2(921,834),2.7)
	_rivet(Vector2(964,834),2.7)

func _lintel(y: float) -> void:
	_band(693,y,286,21,DARK)
	_wash(695,y+2,282,15,Color("ac6245"),Color("4f3843"))
	_band(695,y+2,282,2.2,Color("e98c56"))
	_band(695,y+15,282,1,Color("b66346"))
	_band(694,y+1,284,1,Color("fff6bc") if y==410 else Color("ffc370"))
	for x in range(696,970,46):
		_grain(x,y+4,46,11,16,true)
		_band(x+_r(1,21),y+_r(3,5),_r(6,21),.7,Color("ffc688a8"))
	var knot := Vector2(799 if y==611 else 836 if y==410 else 857,y+9)
	pen.draw_polyline([knot-Vector2(40,1),knot+Vector2(-3,-2),knot+Vector2(3,0),
			knot+Vector2(24,2)],Color("5c2b3db2"),1.6,true)
	pen.draw_line(knot-Vector2(4,0),knot+Vector2(3,.5),Color("d98959"),1.1,true)
	for x in [706,750,919,968]:
		_band(x-8,y,16,21,Color("22233b"))
		_band(x-6,y+1,12,17,Color("31505a"))
		_band(x+3,y+1,3,16,Color("47817e"))
		_band(x-6,y+1,12,2,Color("ffa76b"))
		_band(x-6,y+17,12,1,Color("bd7460"))
		_rivet(Vector2(x,y+9),3.2)
