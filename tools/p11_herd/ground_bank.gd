extends "res://rooms/plains/p06/visual/paint.gd"
## The gully is a continuous outcrop. Its only apertures are the two ends.
const LAND = preload("res://level.gd")

func _draw() -> void:
	rng.seed = 53751
	_outcrop()
	_rack()
	for deck in LAND.BOARDS:
		if deck.x > 1600: _bracket(deck)
		_deck(deck)

func _outcrop() -> void:
	var outline := PackedVector2Array()
	for f in LAND.FLOORS:
		outline.append(Vector2(f.x,f.z))
		outline.append(Vector2(f.y,f.z))
	outline.append(Vector2(3400,1176))
	outline.append(Vector2(0,1176))
	# Let each fault cut its own slice of basalt. No mirrored repetitions
	# or join marks running down from the edges of the walkable steps.
	draw_colored_polygon(outline,Color("0d1020"))
	var fault := PackedVector2Array([Vector2(-1,510),Vector2(-1,1177)])
	var starts := [722,1351,2065,2776,3500]
	var crops := [Vector2(80,2),Vector2(19,35),Vector2(71,100),Vector2(70,12),Vector2(0,123)]
	for k in starts.size():
		var next := PackedVector2Array()
		for j in 10:
			next.append(Vector2(starts[k]-j*8+r(-59.,62.),510+j*75.))
		var part := fault.duplicate()
		for j in range(next.size()-1,-1,-1):
			part.append(next[j])
		var x0: float = (starts[k-1] if k else 0)-145
		for patch in Geometry2D.intersect_polygons(outline,part):
			var uv := PackedVector2Array()
			var tint := PackedColorArray()
			for a in patch:
				uv.append((a-Vector2(x0,508.)+crops[k])/Vector2(1020.,805.))
				tint.append(Color.WHITE.lerp(Color("62618b"),smoothstep(805.,1180.,a.y)))
			draw_polygon(patch,tint,uv,ART.basalt)
		fault = next
	for i in range(1,LAND.FLOORS.size()):
		var f: Vector3 = LAND.FLOORS[i]
		var last: Vector3 = LAND.FLOORS[i-1]
		var dir := signf(last.z-f.z)
		var top := minf(last.z,f.z)
		var high := absf(last.z-f.z)
		var rim := Vector2(f.x,top)
		l(rim,rim+Vector2(0,high),TIDE,3.6)
		for j in range(2,int(high)-2,3):
			var foot := rim+Vector2(0,j)
			var distance: float = r(3,21) * dir
			var angle := minf(j-1,absf(distance)*r(.22,1.7))
			beam(foot,foot+Vector2(distance,-angle),r(1,3.5),pick([ROCK,TIDE,TIDE,WET,DEEP]))
		for j in range(16,int(high)-8,18):
			var q := rim+Vector2(0,j)
			beam(q,q+Vector2(-dir*r(2,6),r(-13,4)),r(2,6),pick([TIDE,WET,DEEP]))
	for f in LAND.FLOORS:
		_sod(f)
	for a in [Vector3(42,518,.96),Vector3(68,526,.59),Vector3(653,518,1.25),
			Vector3(782,519,.67),Vector3(958,740,.78),Vector3(1481,842,.9),
			Vector3(1820,842,.55),Vector3(1952,570,1.16),Vector3(1991,571,.54),
			Vector3(2341,568,.67),Vector3(2553,568,1.15),Vector3(2569,571,.53),
			Vector3(2817,768,.84),Vector3(3229,768,1.18)]:
		place(a.x,a.y,r(-.16,.09),a.z)
		sprite("props/meadow",Rect2(885,60,342,444),Rect2(-41,2,61,79))
	reset()

func _sod(f: Vector3) -> void:
	for j in range(int(f.x)+2,int(f.y)-2):
		var q := Vector2(j,f.z+2)
		var d: float = r(12,36)+sin(j*.042)*7+sin(j*.019)*6
		var fall := Vector2(-r(2,10),maxf(d,9))
		beam(q,q+fall,r(2,6),pick([TIDE,TIDE,ROCK,"25405a","1a2d45"]))
		beam(q,q+fall*.61,r(1,5),pick(["1f7166","337d67","18505a","204e5d"]))
		if chance(.17):
			slash(q+fall*.35,q+fall*1.1,1.12,"51837895")
	box(f.x,f.z,f.y-f.x,5,"f29582")
	box(f.x,f.z,f.y-f.x,2.1,"fff4be")
	for j in range(int(f.x)+4,int(f.y)-1,3):
		var q := Vector2(j,f.z)
		beam(q+Vector2(0,r(1.9,4.9)),q+Vector2(-r(-2,10),r(5,14)),r(.8,2.3),
				pick(["ff8279","b35569","ffbc84","ffe89c"]))

func _deck(f: Vector3) -> void:
	var width := f.y-f.x
	place(f.x,f.z)
	box(0,0,width,17,DEEP)
	box(2,12,width-4,3.5,TIDE)
	sprite("crest",Rect2(39,880,1458,58),Rect2(0,-.8,width,14.8))
	box(3,0,width-6,1.6,LIGHT)
	for x in [3,width-12]:
		box(x,1,9,15,DEEP)
		box(x+1,1,7,13,"a46349")
		box(x+1,1,7,3,EDGE)
		box(x+1,2,1,10,GOLD)
		dot(Vector2(x+4.5,8),3,DEEP)
		dot(Vector2(x+4.1,7.4),1.8,LIGHT)
	reset()

func _bracket(f: Vector3) -> void:
	# Both brackets return into the stone, even where the stepping surface ends short.
	var anchor := Vector2(1934,f.z+67)
	var left := Vector2(f.x+13,f.z+14)
	var right := Vector2(f.y-14,f.z+14)
	for q in [left,right]:
		l(q,anchor,"363149bd",7)
		l(q,anchor,"4d6565dc",3.2)
		l(q-Vector2(0,2),anchor-Vector2(0,2),"dfb08fd6",1.3)
		l(q,q.lerp(anchor,.11),TIDE,6.5)
	l(Vector2(1934,f.z+11),anchor,TIDE,9)
	l(Vector2(1931,f.z+11),anchor,GOLD,1.4)
	wheel(anchor,10)
	dot(anchor,1.4,LIGHT)

func _pole(a: Vector2,b: Vector2,wide: float) -> void:
	var normal := (b-a).normalized().orthogonal()
	if normal.x > normal.y: normal *= -1
	l(a,b,DEEP,wide)
	l(a,b,TIDE,wide*.6)
	var offset := normal*wide*.35
	l(a+offset,b+offset,GOLD,wide*.19)
	slash(a+offset,b.lerp(a,.26)+offset,.76,EDGE)
	for q in [a,b]:
		l(q-normal*wide*.57,q+normal*wide*.57,DEEP,8)
		l(q-normal*wide*.48,q+normal*wide*.48,"ab6747",4.6)
		dot(q,1.6,LIGHT)

func _cables() -> void:
	for side in [-1,1]:
		var hook := Vector2(1436+side*102,355)
		var hinge := Vector2(1436+side*84,143+side*6)
		var start := Vector2(hinge.x+side*21,-6)
		for offset in [-3,3]:
			var off := Vector2(offset,0)
			l(start+off,hinge+off,"32293caa",2)
			l(start+off+Vector2.LEFT,hinge+off+Vector2.LEFT,"e4b892b0",.8)
		l(hinge,hook,"3d333dac",2)
		l(hinge+Vector2.LEFT,hook+Vector2.LEFT,"f9dbaad0",.85)
		wheel(hinge,8.7)
		l(hinge+Vector2(0,7),hinge+Vector2(side,16),DEEP,6)
		l(hinge+Vector2(0,10),hinge+Vector2(.6*side,13),GOLD,6)
		wheel(hook,8)
	_pole(Vector2(1342,357),Vector2(1354,240),8)
	_pole(Vector2(1532,357),Vector2(1520,172),8)
	_pole(Vector2(1327,358),Vector2(1347,314),5)
	_pole(Vector2(1546,358),Vector2(1528,297),5)

func _awning() -> void:
	# Tension across two lines. Bias the hem up on the windward side.
	var top := PackedVector2Array()
	var hem := PackedVector2Array()
	for i in 41:
		var u := i/40.
		top.append(Vector2(1354+166*u,246-38*u+sin(u*PI)*8))
		hem.append(Vector2(1350+175*u,287-29*u+sin(u*PI)*21))
	for i in 40:
		var fold: float = sin(i*.81)*.091+sin(i*.35)*.092+r(-.065,.055)
		var warm := Color("fae1ab").lerp(Color("ed9679"),.31+i*.009+fold)
		var shade := Color("b96861").lerp(Color("ffce98"),.41+fold)
		draw_polygon([top[i],top[i+1],hem[i+1],hem[i]],[warm,warm,shade,shade])
		var side := -1 if i>20 else 1
		slash(hem[i],top[i].lerp(hem[i],r(.38,.87))+Vector2(side*3,0),r(.4,1.4),"ffedaa66")
		slash(top[i],top[i].lerp(hem[i],r(.06,.32))+Vector2(side*6,0),r(.5,1.8),"99445061")
	# A faded woven border follows the belly of the drying shade.
	for t in [.15,.18,.79,.86]:
		var seam := PackedVector2Array()
		for i in top.size():
			seam.append(top[i].lerp(hem[i],t))
		line(seam,"e5926aaf" if t<.5 else "ffdf9dbd",1)
	for i in range(9,32,2):
		var q := top[i].lerp(hem[i],.82)
		slash(q,q+Vector2(-3,-5),1.9,"a04e4e94")
		slash(q,q+Vector2(5,-5),1.9,"fdf3bddc")
	for j in 42:
		var i: int = rng.randi_range(3,31)
		var u: float = r(.11,.82)
		var q := top[i].lerp(hem[i],u)
		slash(q,top[i+3].lerp(hem[i+3],u),r(.3,1.1),"88474121")
	for edge in [top,hem]:
		line(edge,"744249",4.2)
		line(edge,"ffce89",1.6)
		for i in range(0,41,8):
			var tie: Vector2 = edge[i]
			l(tie+Vector2(-1,-3),tie+Vector2(2,4),"6f4143",2)
			dot(tie-Vector2(0,1),.9,LIGHT)
	for i in [0,1,2,4,34,36,37,38,39]:
		l(top[i],hem[i],"476867a8",4)
	l(Vector2(1354,245),Vector2(1521,207),"4a3840",2)
	l(Vector2(1354,244),Vector2(1521,206),"ffdfa8",1)
	l(hem[32],Vector2(1492,278),DEEP,2)
	for q in [top[0],top[40],hem[0],hem[40]]:
		wheel(q,6.3)

func _rack() -> void:
	_cables()
	_awning()
	var edge: Rect2 = LAND.COMB
	var left := edge.position-Vector2(0,5)
	var right := left+Vector2(edge.size.x,0)
	for side in [-1,1]:
		var joint := left if side < 0 else right
		_pole(joint,joint+Vector2(34*side,-14),7)
	box(left.x-8,left.y-12,edge.size.x+16,17,DEEP)
	box(left.x-2,left.y-8,edge.size.x+4,10,"862e38")
	box(left.x,left.y-8,edge.size.x,1.5,"f67f52")
	for i in 5:
		var width := edge.size.x*.2
		var root := edge.position+Vector2(width*(i+.5),0)
		draw_set_transform(root,0,Vector2(width/22.,edge.size.y/64.))
		var tip := Vector2(-3,64)
		p([Vector2(-11,-7),Vector2(11,-7),Vector2(8,41),tip,Vector2(-8,44)],DEEP)
		p([Vector2(-10,-5),Vector2(10,-5),Vector2(6,40),Vector2(-3,61),Vector2(-7,43)],"b02837")
		p([Vector2(-10,0),Vector2(3,4),Vector2(0,39),Vector2(-3,61),Vector2(-7,43)],"fa4736")
		line([Vector2(-10,-4),Vector2(-8,42),tip,Vector2(8,41),Vector2(11,-5)],DEEP,1.1)
		p([Vector2(-9,2),Vector2(-5,5),Vector2(-6,37)],"ffe590")
		p([Vector2(-7,41),Vector2(0,37),Vector2(-3,61)],"ff9b49")
		slash(Vector2(0,6),Vector2(-1,39),2.8,"ff713c")
		l(Vector2(-7,42),Vector2(-3,60),"ffedaa",1)
		dot(Vector2(0,-4),4,DEEP)
		dot(Vector2(0,-4),2.4,GOLD)
		dot(Vector2(-.6,-4.6),1.2,EDGE)
	reset()
