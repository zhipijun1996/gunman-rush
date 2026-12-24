extends "paint.gd"
## The pollarded orchard tree. Bark follows the tension of each branch.
## Small leaf strokes are grouped tangentially around much larger washes.
const COPSES = [
	[1273, 505, 152, 98], [1172, 473, 92, 59], [1273, 419, 114, 62],
	[692, 299, 203, 133], [438, 280, 181, 110], [619, 182, 213, 107],
	[796, 167, 147, 86], [281, 331, 184, 109], [152, 424, 166, 86],
	[382, 425, 167, 70], [530, 489, 113, 73], [568, 390, 145, 86],
	[735, 344, 112, 69], [795, 286, 92, 47], [304, 535, 119, 57]
]
const SHADE = [Color("273656"),Color("205267"),Color("407a73"),Color("74a475"),
	Color("c4c873"),Color("ffbe77"),Color("ffe398")]
const BLOSSOM = [Color("44304f"),Color("73435b"),Color("aa5065"),Color("d96b70"),
	Color("ef8574"),Color("ffad78"),Color("ffe7a3")]
var vertices := PackedVector2Array()
var colors := PackedColorArray()
static var foliage: ArrayMesh

func _draw() -> void:
	rng.seed = 810
	_bole([727,878,114, 720,794,70, 741,683,52, 763,556,51, 819,443,24, 834,345,14, 918,230,1])
	_bole([726,758,5, 735,621,46, 691,534,43, 627,464,32, 561,334,19, 492,262,1])
	_bole([712,555,24, 624,487,32, 483,455,24, 311,403,18, 111,391,1])
	_bole([409,433,14, 348,499,8, 274,518,2])
	_bole([679,528,19, 640,452,21, 692,310,14, 761,192,1])
	_bole([1350,769,51, 1318,627,37, 1273,560,21, 1156,482,1])
	_bole([1328,665,18, 1313,530,16, 1396,429,1])
	_bole([749,655,8, 792,565,25, 842,515,15, 895,457,8, 945,433,1])
	_bole([865,490,7, 899,458,7, 927,443,6, 953,438,1])
	_bole([584,466,9, 511,521,8, 472,587,3, 406,609,1])
	_bole([677,734,2, 705,811,24, 643,842,12, 571,867,1])
	_bole([688,803,9, 678,847,14, 637,869,1])
	_bole([759,767,2, 765,824,19, 804,855,6, 848,871,1])
	for j in 9:
		var base := Vector2(636+j*21, 864)
		slash(base, Vector2(680+j*10, 809-55*sin(j*.42)), random(1.8,7.2), "4226357c", 5*cos(j))
	# Warm reflected light through the fork, with two narrow slits of sky.
	glow(Vector2(754,564), 237, "ffbb7c", .39)
	glow(Vector2(806,708), 277, "ffe082", .25)
	if not foliage:
		for group: Array in COPSES:
			_copse(Vector2(group[0],group[1]), Vector2(group[2],group[3]))
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = vertices
		data[Mesh.ARRAY_COLOR] = colors
		foliage = ArrayMesh.new()
		foliage.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		vertices.clear()
		colors.clear()
	draw_mesh(foliage, null)
	for i in [Vector2(865,218), Vector2(546,416), Vector2(1194,397), Vector2(682,297)]:
		glow(i, 233, "ffac68", .35)
	glow(Vector2(1009,435), 283, "fff2bd", .34)
	for cord in [[706,386,.72], [425,431,.81], [421,442,1.08], [465,548,.64], [811,303,.64], [1317,494,1.25], [1335,525,.73]]:
		place(cord[0], cord[1], .1*sin(cord[0]), cord[2])
		sprite("props/meadow", Rect2(885,60,342,444), Rect2(-41,-7,61,79), Color("ffdbc4"))
		reset()

func _bole(coords: Array) -> void:
	var prev: Vector2
	var pn: Vector2
	var pigment := PackedColorArray(["2b2c4e", "514155", "6c4454", "966059", "cb7955", "ffc975"])
	for i in range(0, coords.size(), 3):
		var a := Vector2(coords[i],coords[i+1])
		var after := Vector2(coords[i+3],coords[i+4]) if i+3<coords.size() else a
		var n := -(after-(prev if i>0 else a)).normalized().orthogonal()*float(coords[i+2])
		if i>0:
			var start := prev+(prev-a).normalized()
			var alpha := 0.0 if i==3 and coords[1]<850 else 1.0
			for k in 5:
				var u := float(k)*.4-1.
				var w := u+.41
				draw_polygon([start+pn*u,start+pn*w,a+n*w,a+n*u],
					[Color(pigment[k],alpha),Color(pigment[k+1],alpha),pigment[k+1],pigment[k]])
			for j in int(n.length()*1.6):
				var f := random(-.98,.98)
				var t := random(.02,.88)
				var base := start+pn*f
				var tip := a+(f+random(-.11,.11))*n
				slash(base.lerp(tip,t),base.lerp(tip, minf(1,t+random(.12,.85))),
					random(.45,3.8),pick(["47284067","ffac6a39","371f3652","ffc47842"]), random(-1.6,1.6))
		prev = a
		pn = n

func _copse(origin: Vector2, span: Vector2) -> void:
	# Broad, broken arcs of facing planes with gold rims on the upper right.
	var pink := origin.y < 244 or origin.x > 1100 or origin.x < 340
	for i in 32:
		var fraction := i/31.
		var x := sin(i*11.4)*random(.48,1) if i%5 else 0.0
		var y := (1-2*fraction)*sqrt(1.-x*x)
		var at := origin+Vector2(x,y)*span
		var d := span.x*random(.15,.43)
		var palette: Array = BLOSSOM if (pink and chance(.83)) or y < -.69 else SHADE
		var sun := clampf(.23 + fraction*.43 + x*.23 + random(-.33,.16), .05, .84)
		var core := int(sun*4)
		for j in 12:
			var delta := Vector2.from_angle(TAU*j/12)*Vector2(d,d*.65)
			_stroke(at+delta*.33,delta*.52, d*.39, palette[core],palette[core+1])
		for j in 70:
			var vec := Vector2.from_angle(random(-PI,PI))*sqrt(random(0,1.36))
			var height := -vec.y+.52*vec.x
			var grade := clampi(int(sun*4.4 + height*1.74 + random(-.6,.86)), 0,5)
			var angle := random(-.66,.24)+vec.x*.56
			var tangent := Vector2.from_angle(angle)*random(4,11)
			var point := at+vec*Vector2(d,d*.66)
			if height > .95 and sun>.46 and chance(.36): grade = 5
			_stroke(point, tangent, random(1.8,4.8), palette[grade], palette[grade+1])
			if j%2:
				point += Vector2(random(-12,7), random(-7,-2))
				_stroke(point, tangent*.54, random(1,3), palette[grade], palette[grade+1])

func _stroke(at: Vector2, tangent: Vector2, width: float, dark: Color, bright: Color) -> void:
	var n := tangent.normalized().orthogonal()*width
	var a := at-tangent
	var b := at+tangent
	var mid := at+n*.75
	var foot := at-n*.42
	vertices.append_array(PackedVector2Array([a, mid, b, a, foot, b]))
	colors.append_array(PackedColorArray([dark,bright,bright,dark,dark,bright]))
