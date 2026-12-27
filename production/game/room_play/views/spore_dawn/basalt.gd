extends "pigment.gd"
## Only the outside of the joined stone catches the wet rim. In particular
## the survey arc and the upper turf enclose a blind slit in the rock.
var shells: Array[PackedVector2Array] = []
var sills: Array[Rect2] = []
var sides: Array = []
var bounds: Rect2

func build(data: Dictionary, source: Texture2D) -> void:
	texture_repeat = TEXTURE_REPEAT_ENABLED
	halo = source
	bounds = FixedWorldProvider.rect(data.bounds)
	shells.append(PackedVector2Array([Vector2(0,200),Vector2(500,192),Vector2(500,250),Vector2(0,450)]))
	for item: Dictionary in data.entities.values():
		if item.definition_id!="terrain.polygon" or item.id.ends_with("_cap"): continue
		var poly := PackedVector2Array()
		for raw in item.properties.points: poly.append(FixedWorldProvider.point(raw))
		for i in range(shells.size()-1,-1,-1):
			var joined := Geometry2D.merge_polygons(poly,shells[i])
			if joined.size()!=1: continue
			poly = joined.front()
			shells.remove_at(i)
		shells.append(poly)
	for shell in shells:
		if Geometry2D.is_polygon_clockwise(shell): shell.reverse()
		for i in shell.size():
			var a := shell[i-1]
			var b := shell[i]
			if not bounds.has_point(a.lerp(b,.5)) or a.x==0 and b.x==0: continue
			if b.x>a.x and b.y==a.y:
				sills.append(Rect2(a,Vector2(b.x-a.x,1)))
			else:
				sides.append([a,b])

func _draw() -> void:
	rng.seed = 8154
	for shape in shells:
		var uv := PackedVector2Array()
		for pos in shape: uv.append(Vector2(pos.x+.14*pos.y,pos.y-.21*pos.x)/764.)
		draw_colored_polygon(shape,Color("e3efff"),uv,ART.basalt)
	_depth()
	for side in sides: _roughen(side[0],side[1])
	for slab in sills: _edge(slab)
	flush()

func _depth() -> void:
	var dark := Color("070f27c2")
	two(Vector2(-5,285),Vector2(439,270),Vector2(450,-50),Vector2(-5,-50),Color(dark,0),dark)
	two(Vector2(1080,770),Vector2(1960,578),Vector2(1960,1010),Vector2(1080,1010),Color(dark,0),dark)
	two(Vector2(0,717),Vector2(670,756),Vector2(670,1010),Vector2(0,1010),Color(dark,0),dark)
	two(Vector2(545,270),Vector2(1183,270),Vector2(1115,340),Vector2(450,367),Color("d6705641"),Color("662c4200"))
	for pit in [Vector2(348,184),Vector2(458,326),Vector2(1095,62),Vector2(1690,29),
			Vector2(1199,776),Vector2(1554,637),Vector2(332,883)]:
		_seam(pit)

func _seam(a: Vector2) -> void:
	var p := a
	for i in 7:
		var q := p+Vector2(r(-55,3),r(6,29))
		if not _stone(q) or not _stone(p): break
		var fold := p+Vector2(-9,8)
		batch.mark([p,fold,q],Color("42637738"))
		var side := q+Vector2(r(-38,-7),r(-12,9))
		if _stone(side):
			batch.mark([q,p,side],Color("09102961"))
			mark(q,side,2.8,Color("436c834c"))
		stroke(p,q,2.7,Color("0b0b21bf"))
		mark(p+Vector2(1,1),q+Vector2(1,2),1.8,Color("8394b03c"))
		for j in 6:
			var k := p.lerp(q,r(.04,.98))
			var m := k+Vector2(r(-23,-6),r(-6,1))
			if _stone(m):
				streak(k,m,r(.8,3),Color("4b718015"))
		p = q

func _stone(pos: Vector2) -> bool:
	for poly in shells:
		if Geometry2D.is_point_in_polygon(pos,poly): return true
	return false

func _roughen(a: Vector2, b: Vector2) -> void:
	var t := (b-a).normalized()
	var n := -t.orthogonal()
	var wet := Color("266079") if a.y<=270 else Color("348482")
	var high := Color("b6ddcf") if a.y>380 else Color("a8a4bf")
	var length := a.distance_to(b)
	stroke(a+n*1.4,b+n*1.4,2.8,Color("12162d"))
	for i in int(length*.39):
		var d := rng.randf_range(0,length)
		var p := a+t*d
		var face := a+t*clampf(d+r(-14,12),0,length)
		mark(p+n*r(-1,1),face+n*r(5,22),r(1,4.6),pick([Color("0b1a2b"),Color("1f3145"),Color("142839"),Color(wet,.48)]))
		if chance(.6):
			mark(p+n*r(-4,1),face+n*r(2,10),r(.6,2.4),Color(wet,r(.3,.88)))
		if chance(.09):
			streak(p,p+t*4+n*1.4,r(.5,1.8),Color(high,.66))
	if absf(n.x)>.99 or absf(n.y)<.84:
		mark(a+n*2.3,b+n*2.3,1.9,Color(wet,.8))

func _edge(slab: Rect2) -> void:
	var y := slab.position.y
	var x := slab.position.x
	var w := slab.size.x
	var warm := y<300
	var lip := Color("fff3bf") if warm else Color("fff5ca")
	var under := Color("f58c75") if warm else Color("81cfc1")
	var moist := Color("207360") if warm else Color("2e5f72")
	var stone := Color("18314a") if warm else Color("18304a")
	var bottom := Vector2(x,y+23)
	two(slab.position,slab.position+Vector2(w,0),bottom+Vector2(w,0),bottom,Color(moist,.7),Color(stone,0))
	for j in range(1,int(w),2):
		var pos := Vector2(x+j,y+1.8)
		var h := (14+sin(j*.064+y)*5+sin(j*.21)*3)*rng.randf_range(.84,1.79)
		var reach := minf(j,r(5,13))
		var toe := pos+Vector2(-reach,h)
		mark(pos,toe,r(1,7),pick([stone,moist.darkened(.2),stone.lightened(.05)]))
		mark(pos+Vector2(1,2),toe.lerp(pos,.4),r(.8,5),pick([moist,moist.lightened(.09),Color("194760")]))
		if chance(.31): mark(pos,toe,r(.7,1.9),Color(under,.36))
		if chance(.18): mark(pos+Vector2(.3,4),pos+Vector2(-minf(3,j),r(6,15)),1.7,under)
	var stop := slab.position+Vector2(w,0)
	stroke(slab.position+Vector2(0,2.5),stop+Vector2(0,2.5),5,under.darkened(.07))
	stroke(slab.position+Vector2(0,1),stop+Vector2(0,1),2,lip)
	for j in range(3,int(w)-2,3):
		var pos := Vector2(x+j+r(-1,1),y+1)
		mark(pos+Vector2(0,r(.5,2)),pos+Vector2(-minf(j,r(-1,5)),r(5,11)),r(.8,3),pick([
			under,under,moist,Color("f5b486") if warm else Color("9886b0"),Color("ebdbab")]))
		if chance(.11):
			streak(pos+Vector2(1,1),pos+Vector2(5,-.1),r(.6,1.6),lip)
