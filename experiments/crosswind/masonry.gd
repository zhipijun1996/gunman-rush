extends "res://art15/v4/look.gd"

# P07. One continuous outcrop across each hollow. The exposed faces change
# grain at oblique faults, independently of the rectangles of the floor.
const Wind = preload("res://art2/wind.gd")
const MEADOW = "props/meadow"
const BLOOM := Rect2(648,545,584,372)
const CREEPER := Rect2(885,60,342,444)
const BRACE := Rect2(32,1044,1190,128)
const HINGE := Rect2(534,126,328,332)
const BED := Color("121429")
const DARK := Color("081027")
const TWILIGHT := Color("253655")
const MOSS := Color("174656")
const SEA := Color("268074")
const BLUSH := Color("eb7774")
const WHEAT := Color("ffda99")

# Root x, y, height. Bunched up against sheltered corners with bare runs
# between. Gate sills and the whole strike plate are kept free.
const CLOUDS := [
	[26,502,44],[49,502,18],[167,502,15],[191,502,21],
	[233,597,37],[254,597,18],[336,597,13],[381,677,32],[423,677,18],
	[522,677,22],[554,677,37],[608,606,14],[727,606,17],[871,606,13],
	[980,606,26],[1029,552,15],[1147,552,24],[1172,552,18],
	[1235,662,38],[1257,662,17],[1361,662,23],
	[1680,703,26],[1698,703,14],[1822,703,18],[1848,703,42],
	[1903,581,19],[2037,518,17],[2110,518,25],[2269,518,17],[2299,518,43],
	[305,394,24],[328,394,12],[425,394,16],[684,444,24],
	[1219,436,23],[1387,436,17],[1664,455,14],[1754,455,21],
]
const TRAILS := [
	[59,506,103],[25,509,68],[177,506,70],[323,602,92],
	[484,681,53],[562,681,89],[595,610,46],[643,610,85],[848,609,57],
	[1027,556,77],[1064,559,44],[1176,556,113],[1208,558,70],
	[1333,667,56],[1694,709,119],[1737,710,63],[1881,585,65],
	[2049,522,87],[2094,522,60],[2267,522,92],[2300,522,122],
	[307,398,72],[413,400,39],[395,486,56],[418,486,30],
	[692,447,61],[1220,440,47],[1371,489,46],[1752,458,84],
	[28,194,76],[2284,246,64],[913,94,71],[1986,160,56],
]

var room
var leaves := Node2D.new()
var stalks: Array[Vector4] = []
var faces: Array[Rect2] = []
var sward: Array[Rect2] = []
var points := PackedVector2Array()
var inks := PackedColorArray()
var edge_mesh := ArrayMesh.new()

func setup(host) -> void:
	room = host
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for path in ["basalt", MEADOW]:
		art[path] = load_art(path)
	for solid in room.layout.solid:
		faces.append(Rect2(solid[0],solid[1],solid[2],solid[3]))
	for i in 14:
		var f := faces[i]
		if i == 6: continue # flush bronze face
		if i == 3 or i == 9:
			var port := faces[14 if i == 3 else 15]
			sward.append(Rect2(f.position,Vector2(port.position.x-f.position.x,f.size.y)))
			f = Rect2(Vector2(port.end.x,f.position.y), Vector2(f.end.x-port.end.x,f.size.y))
		sward.append(f)
	rng.seed = 562051
	for f in sward:
		var x: float = f.position.x+r(5,12)
		while x < f.end.x-3:
			var h: float = r(4.2,11.5)*(.82+.21*sin(x*.079))
			stalks.append(Vector4(x,f.position.y,h,r(0.,1.)))
			x += r(4.,10.)
	add_child(leaves)
	leaves.draw.connect(_windward)

func advance(_delta: float) -> void:
	t = room.tick/60.0
	leaves.queue_redraw()

func _draw() -> void:
	if not room: return
	rng.seed = 11178
	points.clear()
	inks.clear()
	_floor()
	for i in 4: _wing(faces[i+10],i)
	_skyline()
	_mast(faces[14])
	_mast(faces[15])
	for f in sward: _fringe(f)
	# Batch the grass fringe, lichens and rock chips in a single static mesh.
	edge_mesh.clear_surfaces()
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = points
	data[Mesh.ARRAY_COLOR] = inks
	edge_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	draw_mesh(edge_mesh,null)
	points.clear()
	inks.clear()

func _stroke(a: Vector2, b: Vector2, w: float, root: Color, tip: Color) -> void:
	var n := (b-a).orthogonal().normalized()*w
	points.append(a+n)
	points.append(a-n)
	points.append(b)
	inks.append(root)
	inks.append(root)
	inks.append(tip)

func _basalt(path: PackedVector2Array, origin: Vector2, span: float) -> void:
	var uv := PackedVector2Array()
	for a in path: uv.append((a-origin)/span)
	draw_colored_polygon(path,Color.WHITE,uv,art.basalt)

func _floor() -> void:
	var cuts := [
		[Vector2(0,502),Vector2(0,1025)],
		[Vector2(995,606),Vector2(962,718),Vector2(919,758),Vector2(874,913),Vector2(807,942),Vector2(789,1025)],
		[Vector2(1660,703),Vector2(1591,753),Vector2(1574,859),Vector2(1501,918),Vector2(1478,1025)],
		[Vector2(2300,518),Vector2(2300,1025)]
	]
	for i in 3:
		var poly := PackedVector2Array()
		for j in range([0,4,7][i],[4,7,10][i]):
			poly.append(faces[j].position)
			poly.append(Vector2(faces[j].end.x,faces[j].position.y))
		for a in cuts[i+1]:
			if poly[-1] != a: poly.append(a)
		for j in range(cuts[i].size()-1,-1,-1):
			if poly[0] != cuts[i][j]: poly.append(cuts[i][j])
		_basalt(poly,[Vector2(-10,478),Vector2(785,300),Vector2(1440,472)][i],[1020.,898.,905.][i])
		if i == 0: continue
		var cut: Array = cuts[i]
		line(cut,"0b0c1dd2",2.2)
		for j in range(1,cut.size()):
			var a: Vector2 = cut[j-1]
			var b: Vector2 = cut[j]
			var tip := a.lerp(b,.32)+Vector2(27,-6)
			p([a,b,tip],"47557045")
			slash(a,b,1.5,"3d59677e")
			for k in 12:
				var v: Vector2 = a.lerp(b,r(.13,.76))
				_stroke(v,v+Vector2(r(5,29),r(-16,-3)),r(.6,3.4),Color("2f596750"),Color("13254530"))
	for i in range(1,10):
		var h := faces[i].position.y-faces[i-1].position.y
		_cliff(faces[i].position.x,minf(faces[i].position.y,faces[i-1].position.y),absf(h),signf(h))

func _cliff(x: float, y: float, h: float, d: float) -> void:
	var top := Vector2(x,y)
	var end := Vector2(x,y+h)
	var mid := top.lerp(end,r(.42,.65))
	var crag := mid+Vector2(-d*r(9,23),-6)
	p([top,end,crag],"30647064" if d < 0 else "3c385b77")
	l(top,end,BED,2.4)
	for j in int(h*.27):
		var a: Vector2 = top.lerp(end,r(.08,.98))
		var b: Vector2 = a+Vector2(-d*r(4,18),r(-14,4))
		_stroke(a,b,r(1,4),pick([MOSS,TWILIGHT,Color("176369")]),Color("17374553"))
	for j in 4:
		var a: Vector2 = top.lerp(end,r(.1,.75))
		_stroke(a+Vector2(-d,0),a+Vector2(.8*d,r(7,16)),1.6,SEA,Color("5e8d79"))

func _wing(f: Rect2, i: int) -> void:
	var a := f.position
	var b := a+Vector2(f.size.x,0)
	var c := f.end
	var d := c-Vector2(f.size.x,0)
	var lc := d+Vector2(4,0)
	var rc := c-Vector2(7,0)
	_basalt([a,b,c-Vector2(0,5),rc,lc,d-Vector2(0,4)],a-[Vector2(78,61),Vector2(149,252),Vector2(426,201),Vector2(491,66)][i],655.)
	# A broken undercut, with the last plane of stone catching the reflected sky.
	var knee := lc.lerp(rc,r(.32,.65))
	var lip := knee+Vector2(12,-f.size.y*.3)
	var spur := rc+Vector2(-20,-f.size.y*.48)
	p([lc,knee,lip],"293e5a88")
	p([lip,knee,rc,spur],"060c24a4")
	p([rc,spur,b+Vector2(0,23),c-Vector2(0,5)],"45678151")
	line([d-Vector2(0,5),lc,rc,c-Vector2(0,5)],BED,2.6)
	slash(lc,lip,1.4,"54798d8e")
	for j in 19:
		var v: Vector2 = lc.lerp(rc,r(.05,.99))
		_stroke(v,v+Vector2(r(-4,20),r(-14,-2)),r(.4,2.6),Color("243557"),Color("456a730d"))
	_cliff(a.x,a.y,f.size.y-5,-1)
	_cliff(b.x,b.y,f.size.y-5,1)

func _skyline() -> void:
	# A narrow undersill along the actual upper limit. Only the ends turn
	# down to the two open exits. Keep the sky clear between the two masts.
	box(0,0,2300,6,BED)
	for i in range(0,2300,190):
		var w := minf(190.,2300.-i)
		l(Vector2(i,4),Vector2(i+w,4),"2e5358",2.4)
		slash(Vector2(i+2,6),Vector2(i+w,6),.91,"c88c5d")
		box(i-2,0,4,7,"2b2535")
	for port in room.layout.exits:
		var x := 0.0 if port[0] == "left" else 2300.
		var dx := 1.0 if x == 0. else -1.0
		var y: float = port[1]
		var rim := PackedVector2Array([Vector2(x,0),Vector2(x+dx*84,0),Vector2(x+dx*32,32),
			Vector2(x+dx*15,y-72),Vector2(x+dx*29,y-14),Vector2(x+dx*21,y),Vector2(x,y)])
		_basalt(rim,Vector2(0 if x == 0. else 1700.,-82),620.)
		line(rim.slice(1),BED,2.6)
		slash(rim[1],rim[3],3.4,"3c7478")
		slash(rim[3],rim[4],3.7,"325968")
		l(rim[4],rim[5],"c28b65",1.7)

func _mast(f: Rect2) -> void:
	var x := f.get_center().x
	var y := f.end.y
	draw_rect(f,BED)
	# Recessed, continuous web behind a sun-bleached cap and brass guides.
	draw_set_transform(Vector2(x+21,0),PI*.5)
	sprite(MEADOW,BRACE,Rect2(0,0,y,42),Color("b4c6df"))
	reset()
	for d in [-1,1]:
		box(x+19*d-3,0,6,y,BED)
		box(x+19*d-1,0,2,y,"377071")
		box(x+19*d-1,0,1,y,"dca063" if d < 0 else "8a5d59")
	for a in [8.,y*.39,y-51,y-7]:
		box(x-22,a-5,44,10,BED)
		box(x-21,a-3,42,4,"284451")
		box(x-21,a-3,42,1.3,"b47651")
		for d in [-17,17]: dot(Vector2(x+d,a),1.65,"dfa26f")
	for a in [y-29,32.]:
		dot(Vector2(x,a),21,DARK)
		sprite(MEADOW,HINGE,Rect2(x-19,a-19,38,38),Color("caa494"))

func _fringe(f: Rect2) -> void:
	var a := f.position
	var b := a+Vector2(f.size.x,0)
	var depth := minf(1.,f.size.y/104.)
	for i in int(f.size.x):
		var q := a+Vector2(i,2.5)
		var crest := .84+.16*sin(.074*q.x)+.15*sin(.149*q.x+.7)
		var h: float = minf(43.,r(17.,37.)*crest)*depth
		var tail: Vector2 = q+Vector2(-r(1.,minf(i+2.,12.)),h)
		_stroke(q,tail,r(2.,5.),pick([TWILIGHT,MOSS,Color("176369")]),pick([MOSS,BED,TWILIGHT]))
		_stroke(q,tail.lerp(q,.41)+Vector2(-3,0),r(1.,4.),pick([SEA,Color("35665e"),MOSS]),MOSS)
	# Warm turned edge. Broken reflections run horizontally, roots drip down.
	for i in range(0,int(f.size.x),2):
		var q := a+Vector2(i,1.8)
		var tip: Vector2 = q+Vector2(-r(-1.,minf(i+2.,10.)),r(3.,11.))
		_stroke(q,tip,r(.7,2.5),pick([BLUSH,WHEAT,Color("e08e6e")]),pick([Color("7c455c"),Color("ffa887"),Color("af5a64")]))
	l(a,b,"aa4c5b",4.1)
	l(a+Vector2.DOWN,b+Vector2.DOWN,"ffc285",3.8)
	l(a,b,"fff3bc",1.9)
	for i in range(1,int(f.size.x)-9,5):
		var q: Vector2 = a+Vector2(i,r(-.85,.95))
		_stroke(q,q+Vector2(r(2.,9.),r(-.4,.3)),r(.38,1.15),pick([WHEAT,Color("fffbd1"),BLUSH]),Color("fff0ae"))

func _windward() -> void:
	var view := Rect2(room.camera.position-Vector2(400,225),Vector2(800,450)).grow(145)
	var boot: Vector2 = room.player.position+Vector2(0,18)
	for v in TRAILS:
		var a := Vector2(v[0],v[1])
		if room.atlas or view.has_point(a):
			var gust := Wind.field(a.x,a.y,t-.17)
			var droop := Vector2(-.02-gust*.18,1.-gust*.027)
			leaves.draw_set_transform_matrix(Transform2D(Vector2.RIGHT,droop,a))
			var h: float = v[2]
			leaves.draw_texture_rect_region(art[MEADOW],Rect2(-.54*h,-.03*h,.77*h,h),CREEPER)
	for v in CLOUDS:
		var a := Vector2(v[0],v[1])
		if room.atlas or view.has_point(a):
			var gust := Wind.field(a.x,a.y,t)
			var shear := Vector2((gust-.43)*.47,1.07-.17*gust)
			leaves.draw_set_transform_matrix(Transform2D(Vector2.RIGHT,shear,a))
			var h: float = v[2]
			leaves.draw_texture_rect_region(art[MEADOW],Rect2(-1.15*h,-.98*h,1.78*h,h),BLOOM)
	leaves.draw_set_transform(Vector2.ZERO)
	for blade in stalks:
		var a := Vector2(blade.x,blade.y)
		if not room.atlas and not view.has_point(a): continue
		var gust := Wind.field(a.x,a.y,t)
		var h := blade.z*lerpf(.12,1.,smoothstep(7.,32.,boot.distance_to(a)))
		if h < 1.6: continue
		var tip := a+Vector2(-.4-1.1*gust+.23*blade.w,-1.2+.55*gust)*h
		var mid := a.lerp(tip,.48)+Vector2(1.5,-minf(.75,h*.19))
		leaves.draw_colored_polygon([a-Vector2(1,0),mid-Vector2(.5,0),tip,mid+Vector2(.95,0),a+Vector2(1,0)],MOSS.lerp(SEA,blade.w))
		if blade.w < .47: continue
		var seed := tip+Vector2(-.61, -.25+gust*.38)*h
		var p := tip.lerp(seed,.52)
		leaves.draw_colored_polygon([tip,p+Vector2(0,h*.106),seed,p-Vector2(0,h*.12)],BLUSH.lerp(WHEAT,gust*.7+.24*blade.w))
