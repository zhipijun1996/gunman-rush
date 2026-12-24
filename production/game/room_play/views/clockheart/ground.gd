extends Node2D
## The cut rock can be baked with the belfry. Only the slender seed heads
## above the contact line move. All coordinates are in the room's own frame.
const Wind = preload("res://rooms/plains/p06/visual/wind.gd")
var shore := Cliff.new()
var clock: float
var view: Rect2

func build(data: Dictionary, _room: FixedWorldRoom, light: Texture2D, _veil: Texture2D) -> void:
	shore.carve(data,light)
	view = shore.bounds

func animate(t: float, camera: Rect2, _travel: Vector2, _hero: Node2D) -> void:
	clock = t
	view = camera
	queue_redraw()

func _draw() -> void:
	for s in shore.grass:
		var a := Vector2(s.x,s.y)
		if not view.grow(21).has_point(a): continue
		var f := Wind.field(s.x,s.y,clock)
		var tip := a+Vector2(-s.z*(.37+f*.91),s.z*(-1.02+f*.46))
		var mid := a.lerp(tip,.58)+Vector2(1,0)
		draw_polyline([a,mid,tip],Color("1b515b"),1.45,true)
		var light := Color("ee7e7e").lerp(Color("fff3bc"),.5+.48*sin(s.x*.77))
		draw_line(mid,tip,light,1.8,true)
		draw_circle(tip,1.,light,true,-1,true)

class Cliff extends "../dawn/shore.gd":
	func carve(data: Dictionary, light: Texture2D) -> void:
		g = data
		halo = light
		texture_repeat = TEXTURE_REPEAT_ENABLED
		bounds = FixedWorldProvider.rect(g.bounds)
		# The six basalt solids precede the bridge in P12. Include the pier
		# when resolving inner seams, then let the belfry paint it.
		for raw in g.solids.slice(0,7): rock.append(FixedWorldProvider.rect(raw))
		rng.seed = 4712
		var entry: Array = g.sides[0]
		var jamb := Vector2(entry[1],entry[3])
		shell.append(PackedVector2Array([jamb,jamb+Vector2(-640,0),
				Vector2(jamb.x-640,bounds.position.y-640),Vector2(jamb.x,bounds.position.y-640)]))
		for i in 6:
			for side in 4: _edges(rock[i],side)
		rock.pop_back()
		# Continue the terrace under the door and into the adjoining passage.
		rims.append([rock[0].position,Vector2(jamb.x,rock[0].position.y),Vector2.DOWN,rock[0].size.y])

	# On the meadow side only a few chipped voussoirs still cling to
	# the soffit. Their grey mortar recedes behind the actual basalt lip.
	func _draw() -> void:
		place(rock[5].end.x,rock[5].end.y)
		p([Vector2(-169,-8),Vector2(-11,-8),Vector2(-27,7),Vector2(-59,16),
				Vector2(-78,24),Vector2(-92,40),Vector2(-100,54),Vector2(-121,47)],"424f65")
		var shade := Color("344159")
		var light := Color("a38a80")
		draw_polygon([Vector2(-149,-8),Vector2(-20,-8),Vector2(-30,3),Vector2(-67,13),
				Vector2(-84,21),Vector2(-99,37),Vector2(-105,47)],
				[shade,shade,light,light,light,light,light])
		line([Vector2(-26,5),Vector2(-62,15),Vector2(-82,24),Vector2(-96,41)],"ca9e77",2)
		line([Vector2(-52,4),Vector2(-82,14),Vector2(-104,35)],"615459",2)
		for joint: Vector2 in [Vector2(-91,34),Vector2(-72,20),Vector2(-46,11)]:
			var d := Vector2(-12,-18)
			l(joint+d,joint,"4b4759",2.3)
			l(joint+d+Vector2(1,0),joint+Vector2(1,0),"c8a58282",1.1)
		p([Vector2(-120,47),Vector2(-114,41),Vector2(-105,48),Vector2(-100,54)],"5f6070")
		reset()
		super()

	# Keep every chip on the stone side of the collision line. In particular,
	# the west wall ends exactly at the leftmost column of the full map.
	func _cut(a: Vector2,b: Vector2,n: Vector2,h: float) -> void:
		if a.x == bounds.position.x and b.x == a.x: return
		var length := a.distance_to(b)
		if length < 2: return
		var axis := (b-a)/length
		l(a+n,b+n,"182739",1.9)
		var x: float = r(1,8)
		while x < length-5:
			var span := minf(r(14,48),length-x)
			var depth := minf(h*.4,r(3,11))
			var foot := a+axis*x
			var heel := foot+axis*span
			var peak := foot+axis*span*.31+n*depth
			var toe := foot+axis*span*.84+n*depth*.72
			p([foot,peak,toe,heel],pick(["1b2940","1a2c45","142a3d","1c2b42"]))
			if chance(.5):
				p([foot,peak,foot+axis*span*.37+n*depth*.3],"294056")
			x += span+r(1,14)
		if n.y<-.95 and h>20 and a.x>0:
			for i in int(length/145.)+1:
				if chance(.56): _vine(a.lerp(b,r(.15,.85)),r(.52,.81))

	func _garden(a: Vector2,b: Vector2,h: float) -> void:
		var w := b.x-a.x
		for i in range(2,int(w)-2,2):
			var q := a+Vector2(i,0)
			var length := minf(h-2,r(13,30)+sin(i*.048)*5)
			beam(q,q+Vector2(-minf(i,r(2,11)),length),r(1.2,5),pick(["164053","1b334d","244957","21324e"]))
			beam(q,q+Vector2(-minf(i,r(2,10)),length*.54),r(1,4),pick(["33756b","3c766d","18505a"]))
		for i in range(14,int(w)-14,37):
			var q := a+Vector2(i,0)
			if chance(.22) and h>54: _vine(q,r(.56,minf(1.22,h/81.)))
			if _clear(q): continue
			tuft(q,r(.21,.44))
		if a == rock[3].position:
			_vine(a+Vector2(31,7),1.13)
		if w > 100:
			var crown := b-Vector2(35,0)
			if not _clear(crown): tuft(crown,.71)
		l(a+Vector2.DOWN*2,b+Vector2.DOWN*2,"ef8577",4)
		l(a+Vector2.DOWN*.95,b+Vector2.DOWN*.95,"fff3b8",2)
		for i in range(3,int(w)-1,3):
			var q := a+Vector2(i+r(-1,1),0)
			beam(q+Vector2(0,r(1,4)),q+Vector2(-minf(i,r(-2,9)),r(5,12)),r(.8,2.1),
					pick(["fd8579","a34d65","ffc88a","ffe89c"]))

	func _clear(q: Vector2) -> bool:
		for point in g.entrance.values():
			if q.distance_to(FixedWorldProvider.point(point)) < 70: return true
		return false
