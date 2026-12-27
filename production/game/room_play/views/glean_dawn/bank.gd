extends "../dawn/shore.gd"
## Take the contact line straight from the live quay. Both hollows are solid.
var foot: Array[Rect2] = []
var apron: Rect2

func build(data: Dictionary,light: Texture2D) -> void:
	halo = light
	texture_repeat = TEXTURE_REPEAT_ENABLED
	bounds = FixedWorldProvider.rect(data.bounds)
	var path := PackedVector2Array()
	for point: Array in data.entities.quay.properties.points:
		path.append(FixedWorldProvider.point(point))
	shell.append(path)
	for i in path.size():
		var a := path[i-1]
		var b := path[i]
		if b.x<=a.x or a.y!=b.y: continue
		foot.append(Rect2(a,Vector2(b.x-a.x,1)))
	apron = foot.back()
	var apron_face := preload("viaduct.gd").new()
	apron_face.position = apron.position
	apron_face.width = apron.size.x
	add_child(apron_face)

func _draw() -> void:
	rng.seed = 317
	var path := shell[0]
	_basalt(path)
	for i in path.size():
		var a := path[i-1]
		var b := path[i]
		if b.x<0 or b.x>=apron.position.x or b.x!=a.x: continue
		_cut(a,b,Vector2.LEFT if b.y>a.y else Vector2.RIGHT,31.)
	for edge in foot:
		var a := edge.position
		var b := a+Vector2(edge.size.x,0)
		if edge==apron: continue
		_garden(a,b,80 if edge.size.x>150 else 36)
	_rock_face()

func _basalt(outline: PackedVector2Array) -> void:
	var uv := PackedVector2Array()
	for v in outline:
		uv.append(Vector2(v.x-.22*v.y,.16*v.x+v.y)/790.)
	draw_colored_polygon(outline,Color("f0f8ff"),uv,ART.basalt)

func tuft(a: Vector2,k: float) -> void:
	# The wind is blowing from the grain country towards the works.
	draw_set_transform(a,0,Vector2(-1,1)*k)
	sprite("props/meadow",Rect2(648,545,584,372),Rect2(-50,-47,81,50))
	reset()

func _vine(a: Vector2,k: float) -> void:
	draw_set_transform(a,-.07+.23*sin(a.x),Vector2(k*(.87+.13*sin(a.x)),k))
	sprite("props/meadow",Rect2(885,60,342,444),Rect2(-41,-7,61,79))
	reset()

func _rock_face() -> void:
	# Fractures follow the underside of the natural ledges instead of
	# repeating at the pitch of the adjoining man-made columns.
	var shade := Color("060f26c6")
	var open := Color(shade,0)
	draw_polygon([Vector2(-40,645),Vector2(985,651),Vector2(985,994),Vector2(-40,994)],
			[open,open,shade,shade])
	for seam: Vector2 in [Vector2(123,677),Vector2(332,730),Vector2(588,673),
			Vector2(793,647),Vector2(852,816),Vector2(924,711)]:
		var q := seam
		for j in 6:
			var v := Vector2(r(-46,-11),r(19,45))
			l(q,q+v,"081329aa",3)
			beam(q-Vector2(13,-6),q+v,r(3.,12.),"45617824")
			beam(q+Vector2(7,7),q+v,r(2.,11.),"0a1228aa")
			slash(q+Vector2(2,0),q+v*.84,1.3,"34526a51")
			q += v
	# Sparse roots wrap over the first broken return wall.
	for origin: Vector3 in [Vector3(418,551,1.04),Vector3(397,560,.6),Vector3(630,567,.43)]:
		var q := Vector2(origin.x,origin.y)
		_vine(q,origin.z)
		for j in 8:
			var root := q+Vector2(r(-23,-7),r(-1,10))
			slash(root,root+Vector2(r(-19,-4),r(5,14)),r(.86,2.6),"12545a98")
