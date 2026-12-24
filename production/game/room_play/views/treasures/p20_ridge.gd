extends "../dawn/shore.gd"

var terrain := {}
var shelves: Array[Rect2] = []

func survey(doc: Dictionary,spill: Texture2D) -> void:
	g = doc
	halo = spill
	texture_repeat = TEXTURE_REPEAT_ENABLED
	rng.seed = 515
	for entity: Dictionary in doc.entities.values():
		if entity.definition_id != "terrain.polygon": continue
		var path := PackedVector2Array()
		for pair: Array in entity.properties.points: path.append(FixedWorldProvider.point(pair))
		if entity.id.ends_with("_shelf"):
			shelves.append(Rect2(path[0],path[2]-path[0]))
			receivers.append(Rect2(path[0],Vector2(path[1].x-path[0].x,1)))
			continue
		terrain[entity.id] = path
		for i in path.size():
			var a := path[i-1]
			var b := path[i]
			if a.y!=b.y or b.x<=a.x or a.y<=0: continue
			receivers.append(Rect2(a,Vector2(b.x-a.x,1)))
			for j in range(4,int(b.x-a.x)-4,9):
				grass.append(Vector3(a.x+j+r(-2,2),a.y+1,r(4,9)))

func _draw() -> void:
	rng.seed = 721
	for key in terrain: _basalt(terrain[key])
	for key in terrain:
		var path: PackedVector2Array = terrain[key]
		for i in path.size():
			var a := path[i-1]
			var b := path[i]
			if a.y==b.y and b.x>a.x and a.y>0:
				_garden(a,b,21 if b.x-a.x<110 else 31)
				continue
			if (a.x==b.x and a.x in [0.,1125.]) or (a.y==b.y and a.y in [0.,675.]): continue
			if key=="west_roof" and a.x>373 and b.x<450: continue
			if key=="grass_bank" and a.x==373 and b.x==450: continue
			_planes(a,b)
	for a in [Vector2(931,216),Vector2(127,199),Vector2(256,144),Vector2(449,369)]:
		_vine(a,r(.54,.89))
	for a in [Vector2(491,125),Vector2(1068,636),Vector2(63,636),Vector2(297,288),Vector2(904,636),Vector2(258,636)]:
		tuft(a,.57 if a.y==288 else 1.19)
	glow(Vector2(361,268),126,"ff995b",.27)
	_socket()
	glow(Vector2(495,116),100,"fdae69",.23)
	glow(Vector2(299,307),115,"ffc57d",.22)

# Keep each facet inside its rock. The thin blade at the tip of the
# center outcrop has a much smaller bevel than the cut overhead.
func _planes(a: Vector2,b: Vector2) -> void:
	var n := (a-b).normalized().orthogonal()
	var length := a.distance_to(b)
	var count := ceili(length/58.)
	var hue := "41888b" if n.x<-.19 else "334e69"
	if a.x<400 and a.y>261: hue = "965560"
	for i in count:
		var q := a.lerp(b,i/float(count))
		var e := a.lerp(b,(i+1.)/count)
		var depth: float = minf(length/count*.44,r(9,24))
		if minf(q.y,e.y)>370: depth *= .6
		var shoulder := q.lerp(e,.74)+n*depth
		var hip := q.lerp(e,.27)+n*depth*.46
		draw_polygon([q,e,shoulder,hip],[fade(hue,.41),fade(hue,.17),fade(hue,0),fade(hue,.24)])
		slash(q,e,1.08,fade(hue,.72))
		for k in 4:
			var chip: Vector2 = q.lerp(e,r(.07,.68))
			slash(chip,chip.lerp(e,r(.33,.89))+n*r(.8,depth*.57),r(.6,2.4),pick([fade(hue,.64),"2c2f518c","17647873"]))

func _socket() -> void:
	var c := preload("p20_cradle.gd").PIVOT
	place(c.x,c.y)
	glow(Vector2(0,3),52,"0d1028",.88)
	for sign_x in [-1,1]:
		var neck := Vector2(sign_x*15,0)
		var heel := Vector2(sign_x*48,-18)
		var foot := Vector2(sign_x*25,15)
		p([Vector2.ZERO,Vector2(0,18),foot,heel,Vector2(0,-6)],"21243d")
		line([neck,heel,foot,Vector2(0,18)],"0d1025",7.4)
		line([neck,heel,foot,Vector2(0,18)],"226069",4)
		l(heel,foot,"b36853",1.66)
		l(foot,Vector2(0,18),"744959",1.6)
		for a in [heel,foot]:
			dot(a,4.3,DEEP)
			dot(a,2.75,"cb7c50")
			dot(a-Vector2(.58,.91),1.3,EDGE)
		var notch := Vector2(29*sign_x,-4)
		slash(foot,notch,2.3,"1b6669")
	reset()
