extends "../dawn/shore.gd"
## This ordinary room has one uninterrupted lawn plus two ceiling sweeps.
## Extend the flat door sills only as far as the world apertures.
var thorns: Array[Rect2] = []
var lawn: PackedVector2Array
var brush := preload("../causeway_dawn/strokes.gd").new()
var painting := false

func p(points,ink):
	if painting:
		brush.mark(points,co(ink))
	else:
		super.p(points,ink)

func l(a,b,c,w=1.0):
	if painting: brush.finish(self)
	super.l(a,b,c,w)

func _garden(a: Vector2,b: Vector2,h: float) -> void:
	painting = true
	super._garden(a,b,h)
	brush.finish(self)
	painting = false

func build(data: Dictionary,light: Texture2D) -> void:
	g = data
	halo = light
	texture_repeat = TEXTURE_REPEAT_ENABLED
	bounds = FixedWorldProvider.rect(data.bounds)
	for item in data.entities.values():
		match item.definition_id:
			"hazard.spikes":
				thorns.append(FixedWorldProvider.rect(item.properties.bounds))
			"platform.timber":
				if not item.id.ends_with("_seam"):
					boards.append(FixedWorldProvider.rect(item.properties.rect))
			"terrain.polygon":
				var outline := PackedVector2Array()
				for point in item.properties.points:
					outline.append(FixedWorldProvider.point(point))
				if item.id == "meadow":
					lawn = outline.slice(0,-6)
					lawn[0].x = bounds.position.x
					lawn[-1].x = bounds.end.x
				else:
					shell.append(outline)
	rng.seed = 2271
	for j in range(0,lawn.size(),2):
		var a := lawn[j]
		var b := lawn[j+1]
		for rack in thorns:
			if rack.end.y != a.y or rack.position.x >= b.x or rack.end.x <= a.x: continue
			_crest(a,Vector2(rack.position.x,a.y))
			a.x = rack.end.x
		_crest(a,b)
	receivers.append_array(boards)
	var leaves := preload("leaves.gd").new()
	leaves.show_behind_parent = true
	leaves.g = g
	add_child(leaves)

func _crest(a: Vector2,b: Vector2) -> void:
	if b.x <= a.x: return
	receivers.append(Rect2(a,Vector2(b.x-a.x,1)))
	for i in range(6,int(b.x-a.x)-3,8):
		var h: float = r(4,9) if a.y>=700 else r(5,12)
		grass.append(Vector3(a.x+i+r(-2,2),a.y+1,h))

func _draw() -> void:
	rng.seed = 2513
	for outline in shell: _basalt(outline)
	var turf := lawn.duplicate()
	turf.append_array([bounds.end,Vector2(0,bounds.end.y)])
	_basalt(turf)
	_fissures()
	_roots()
	for outline in shell:
		for j in range(1,outline.size()-1):
			var a := outline[j-1]
			var b := outline[j]
			_bevel(a,b,(b-a).normalized().orthogonal())
	for i in range(2,lawn.size(),2):
		var normal := Vector2.RIGHT if lawn[i].y<lawn[i-1].y else Vector2.LEFT
		_bevel(lawn[i-1],lawn[i],normal)
	for slab in receivers:
		if slab.size.y == 1:
			_garden(slab.position,slab.position+Vector2(slab.size.x,0),51)
	for tuft_at: Vector3 in [
			Vector3(138,518,.74),Vector3(172,518,.41),Vector3(387,518,.48),
			Vector3(593,529,.43),Vector3(806,424,.55),Vector3(864,424,.67),
			Vector3(1083,486,.49),Vector3(1118,549,.51),Vector3(1190,549,.56),
			Vector3(1367,830,.26),Vector3(2035,744,.32),Vector3(2278,660,.73),
			Vector3(2291,660,.59),Vector3(2550,660,.47),Vector3(2601,660,.48),
			Vector3(2810,716,.65),Vector3(3059,768,.44),Vector3(3156,768,.65),
			Vector3(3196,768,.47),Vector3(3286,768,.38)]:
		super.tuft(Vector2(tuft_at.x,tuft_at.y),tuft_at.z)
	for vine: Vector3 in [
			Vector3(338,518,.98),Vector3(724,425,1.21),Vector3(757,424,.77),Vector3(994,486,.71),
			Vector3(1258,613,.64),Vector3(2095,612,.66),Vector3(2514,663,.77),Vector3(2541,661,1.1),
			Vector3(2869,715,.84),Vector3(3272,768,1.03)]:
		_vine(Vector2(vine.x,vine.y),vine.z)
	for rack in thorns: _scorch(rack)
	for cluster: Vector3 in [
			Vector3(1343,893,.9),Vector3(1409,875,.52),Vector3(1620,856,1.2),
			Vector3(1670,900,.55),Vector3(1859,1039,.96),Vector3(1988,802,.8)]:
		place(cluster.x,cluster.y,r(-.25,.21),cluster.z)
		_brood()
		reset()

func _basalt(outline: PackedVector2Array) -> void:
	var uv := PackedVector2Array()
	var tints := PackedColorArray()
	for v in outline:
		uv.append(Vector2(v.x-.14*v.y,v.y+.18*v.x)/772.)
		var light := smoothstep(0,283,v.y)*(1.-smoothstep(896,1175,v.y))
		tints.append(Color("8397bf").lerp(Color("ecffff"),light))
	draw_polygon(outline,tints,uv,ART.basalt)

func _bevel(a: Vector2,b: Vector2,inside: Vector2) -> void:
	var width := a.distance_to(b)
	var along := (b-a)/width
	var shade := Color("182642")
	var tint := Color("28615e") if inside.x>.18 else Color("1a4052")
	l(a+inside,b+inside,tint,2.5)
	for j in int(width*.18):
		var at: float = r(1,width-1)
		var q := a+along*at
		var delta: float = r(-17,12)
		var toward: Vector2 = q+along*clampf(delta,-at,width-at)+inside*r(6,23)
		beam(q+inside*2,toward,r(.87,3.79),tint.lerp(shade,r(.05,.9)))
		if j%3==1:
			slash(q+inside*2.4,toward,1.5,"42727080")
			beam(q,q.lerp(toward,.33),1.15,"57887891")

func _fissures() -> void:
	var blue := Color("090e24d5")
	var haze := Color(blue,0)
	draw_polygon([Vector2(0,662),Vector2(1334,1050),Vector2(1334,1175),Vector2(0,1175)],[haze,haze,blue,blue])
	draw_polygon([Vector2(1334,1050),Vector2(3400,890),Vector2(3400,1175),Vector2(1334,1175)],[haze,haze,blue,blue])
	for crack: Vector2 in [Vector2(319,682),Vector2(769,591),Vector2(679,728),
			Vector2(1196,722),Vector2(1120,960),Vector2(2471,746),Vector2(2723,858),
			Vector2(3143,877),Vector2(3277,947),Vector2(338,6),Vector2(2628,2),Vector2(3383,156)]:
		var a := crack
		for j in (4 if crack.y<10 else 7):
			var b := a+Vector2(r(-62,-4),r(11,48))
			var c := b+Vector2(-26,7)
			beam(c,a,9,"0b0f2486")
			beam(a.lerp(b,.47),c,11,"40738a28")
			beam(a+Vector2(0,12),b,5,"5976912e")
			l(a,b,"0c0e24c3",2.86)
			l(a+Vector2(1.7,1.7),b,"4b778371",.9)
			for i in 4:
				var s := a.lerp(b,r(.11,.97))
				slash(s,s+Vector2(r(-58,-7),r(-18,6)),r(1,4),"2668723a")
			a = b

# Thin grass belongs under a running insect. Tall clusters are placed by hand.
func tuft(a: Vector2,k: float) -> void:
	if a.y>=700 or a.y==610 or chance(.49): return
	super.tuft(a,minf(k,.34))

func _scorch(rack: Rect2) -> void:
	var w := rack.size.x
	place(rack.position.x,rack.end.y)
	var hot := Color("fd663dc1")
	var cold := Color(hot,0)
	draw_polygon([Vector2(0,-24),Vector2(w,-24),Vector2(w,1),Vector2(0,1)],[cold,cold,hot,hot])
	box(0,0,w,11,"371831")
	box(0,3,w,4,"852b36")
	box(0,6,w,2,"e86142")
	for j in range(2,int(w)-2,7):
		var root := Vector2(j,6)
		beam(root,root+Vector2(-2,r(3,10)),2.42,"743444")
		beam(root,root+Vector2(r(1,5),2),1.42,"ffab65")
		slash(root+Vector2(1,1),root+Vector2(3,r(5,8)),.93,"b6443b")
	reset()

func _brood() -> void:
	# A recess lined with the same straw that shows at the cut turf.
	# Split pods are dull and much smaller than a real pickup.
	oval(Vector2(1,3),44,25,"122c39")
	oval(Vector2(-1,2),39,24,"1a484a")
	oval(Vector2(0,-1),37,22,"0a1124")
	oval(Vector2(-4,4),30,15,"101b2c")
	painting = true
	for i in 76:
		var angle := i*TAU/76.
		var normal := Vector2.from_angle(angle)
		var q: Vector2 = normal*Vector2(38,22)*r(.9,1.15)
		var along := normal.orthogonal()
		var end: Vector2 = q+normal*r(-10,17)+along*r(7,23)
		var tint: Color = pick(["255056","173a48","132835","3b5652","0a1f33"])
		slash(q,end,r(2.1,5.7),tint,-3)
		slash(q+normal,end+normal,.99,mix(tint,"99815a",r(.14,.55)),-3)
	var shell_count := rng.randi_range(2,5)
	for i in shell_count:
		var q := Vector2((i-shell_count*.5)*7.72+r(-2,2),r(7,14))
		var cap := q+Vector2(r(-1,4),r(-12,-7))
		var heel := q.lerp(cap,.28)
		var lip := q.lerp(cap,.77)
		var side := Vector2(3.12,.12)
		var low := Color("4a4650")
		var clay := Color("957b61")
		var rind := Color("aca484")
		brush.face([q-side*.55,q+side*.55,heel+side,heel-side],[low,low,clay,clay])
		brush.face([heel-side,heel+side,lip+side*.86,lip-side*.86],[clay,low,clay,rind])
		brush.face([lip-side*.86,lip+side*.86,cap+side*.48,cap-side*.34],[rind,clay,rind,rind])
		beam(lip-side*.6,q,.86,"d3bea077")
		if i%2: slash(cap-side*.27,lip+side*.9,1.21,"4f4b4c")
	for i in 14:
		var x: float = r(-37,17)
		var start := Vector2(x,r(12,23)-x*x*.008)
		var end := Vector2(x+r(11,27),r(6,17))
		slash(start,end,r(1.05,3.1),pick(["205054","244450","615958","52615a"]),3.04)
		slash(start,end,.65,"bba97b85",3.6)
	brush.finish(self)
	painting = false

# The leaf stocks enter the soil as split runners. Broken flecks and cuffs
# follow the grain of the root. The oldest strands disappear into dark rock.
func _roots() -> void:
	painting = true
	var original := rng.state
	for point: Vector4 in [
			Vector4(147,518,84,106),Vector4(483,582,-66,154),
			Vector4(811,424,-133,223),Vector4(1080,486,-93,155),
			Vector4(1129,549,-64,179),Vector4(1396,830,23,81),
			Vector4(1823,974,-27,113),Vector4(2290,660,-22,108),
			Vector4(2492,660,136,234),Vector4(2802,716,-29,162),
			Vector4(3172,768,-148,201)]:
		rng.seed = int(point.x*791)
		var top := Vector2(point.x,point.y+4)
		var span := Vector2(point.z,point.w)
		var turn := Vector2(-span.x*.16,span.y*.44)
		var fold := Vector2(span.x*.96,span.y*.36)
		var radius := clampf(span.y*.044,3.5,8.5)
		_runner(top,top+turn,top+fold,top+span,radius)
		var end := top+Vector2(-span.x*.4,span.y*.57)
		_runner(top,top+turn*.76,end+Vector2(span.x*.21,-19),end,radius*.51)
	brush.finish(self)
	painting = false
	rng.state = original

func _runner(heel: Vector2,a: Vector2,b: Vector2,tip: Vector2,width: float) -> void:
	var q := heel
	var side := (a-heel).normalized().orthogonal()*width
	var count := ceili(heel.distance_to(tip)/9.)
	for j in range(1,count+1):
		var t := j/float(count)
		var v := heel.bezier_interpolate(a,b,tip,t)
		var n := (v-q).normalized().orthogonal()*width*(1.-t)*(1.+.22*sin(21*t))
		var back := Color("0a1023",.81-.4*t)
		var edge := Color("54685f",.77-.51*t)
		var mass := Color("162836",.87-.5*t)
		brush.face([q-side,v-n,v+n,q+side],[back,back,mass,mass])
		brush.face([q,v,v+n,q+side],[mass,mass,edge,edge])
		beam(q+side*.72,v+n*.53,width*.18*(1.-t),"98765e6d")
		if j%3==1:
			var end: Vector2 = q+(v-q)*r(1.4,2.84)+side*r(-5,5)
			slash(q,end,width*.45*(1.-t),"23383fc1",4.)
			slash(q,end,width*.22*(1.-t),"63565580",4.)
			beam(q-side,v+n,width*.23*(1.-t),"0e2432c7")
		side = n
		q = v
