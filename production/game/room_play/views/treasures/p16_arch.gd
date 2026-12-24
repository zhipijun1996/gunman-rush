extends "../dawn/shore.gd"
## Both cheeks of this arch have curved collision edges. Dress only the
## exposed segments, preserving the little gap between the wheel and wall.
var terrain := {}

func survey(doc: Dictionary,spill: Texture2D) -> void:
	halo = spill
	g = doc
	texture_repeat = TEXTURE_REPEAT_ENABLED
	rng.seed = 790
	for entity: Dictionary in doc.entities.values():
		if entity.definition_id != "terrain.polygon": continue
		var path := PackedVector2Array()
		for pair: Array in entity.properties.points: path.append(FixedWorldProvider.point(pair))
		terrain[entity.id] = path
		if entity.id.ends_with("_roof"): continue
		var w := path[1].x-path[0].x
		receivers.append(Rect2(path[0],Vector2(w,1)))
		for i in range(6,int(w)-5,8):
			grass.append(Vector3(path[0].x+i+r(-2,2),path[0].y+1,r(4,10)))

func _draw() -> void:
	rng.seed = 176
	for key in ["west_roof","east_roof","west_bank","east_bank","valley"]:
		var path: PackedVector2Array = terrain[key]
		_basalt(path)
		if key=="valley": continue
		var start := 3 if key in ["east_roof","east_bank"] else 2
		for i in range(start,path.size()):
			_facet(path[i-1],path[i])
		if key in ["east_roof","east_bank"]: _facet(path[-1],path[0])
	for key in ["west_bank","east_bank","valley"]:
		var path: PackedVector2Array = terrain[key]
		var a := path[0]
		var b := path[1]
		if key=="west_bank": a.x = 17
		if key=="east_bank": b.x = 1230
		_garden(a,b,19 if key!="valley" else 35)
	for point in [Vector2(79,450),Vector2(118,450),Vector2(1210,430),Vector2(39,764),Vector2(392,764),Vector2(1193,764)]:
		tuft(point,r(.76,1.34))
	for point in [Vector2(177,485),Vector2(127,497),Vector2(1151,467),Vector2(293,252),Vector2(589,221),Vector2(1035,226)]:
		_vine(point,r(.66,1.19))
	glow(Vector2(420,248),145,"ffbd7e",.21)
	glow(Vector2(637,152),114,"ffdf95",.17)
	_landing()

func _facet(a: Vector2,b: Vector2) -> void:
	var n := (a-b).normalized().orthogonal()
	var extent := a.distance_to(b)
	var count := ceili(extent/67.)
	var edge := Color("3d8381a8") if n.x<-.17 else Color("314d6a99")
	for i in count:
		var q := a.lerp(b,i/float(count))
		var v := a.lerp(b,(i+1.)/count)
		var t: float = r(.21,.69)
		var u: Vector2 = q.lerp(v,t)+n*r(7,17)
		var face: Vector2 = q.lerp(v,t+.26)+n*r(17,23)
		draw_polygon([q,v,face,u],[edge,Color(edge,.21),Color(edge,0),Color(edge,.39)])
		slash(q,v,1.05,"80c2ab81")
		for k in 3:
			var chip: Vector2 = q.lerp(v,r(.06,.74))
			slash(chip,chip.lerp(v,.6)+n*r(1,8),r(.7,2.8),pick(["21506899","417a8262","2c325386"]))

func _landing() -> void:
	var cap: PackedVector2Array = terrain.grass_sill
	for side in [-1,1]:
		var lip := Vector2(825+side*48,14)
		var heel := lip+Vector2(side*155,37)
		l(lip,heel,DEEP,11)
		l(lip,heel,TIDE,6)
		l(lip,heel,"bf7952",2)
		l(lip-Vector2(0,1),heel-Vector2(0,1),EDGE,.75)
		for t in [0.,.33,.67,1.]:
			var pin := lip.lerp(heel,t)
			dot(pin,6,DEEP)
			dot(pin,3,GOLD)
			dot(pin-Vector2(0,1),1.5,LIGHT)
		var anchor := lip.lerp(heel,.18)
		var end := Vector2(825+side*68,137)
		l(anchor,end,"563b48",2.5)
		l(anchor-Vector2.RIGHT,end-Vector2.RIGHT,EDGE,.76)
		wheel(anchor,9)
	_bridge(Rect2(cap[0],cap[2]-cap[0]))
	tuft(cap[0]+Vector2(12,0),.47)
	tuft(cap[1]-Vector2(13,0),.38)
