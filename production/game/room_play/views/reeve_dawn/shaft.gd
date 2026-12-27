extends "paint.gd"
## The two old tail lines pick up reflected light below the straw.
## The real steps mask the strands and their worn guides on the near side.
const WEST := [Vector2(600,1123),Vector2(693,1184),Vector2(693,1314),
	Vector2(708,1394),Vector2(886,1482),Vector2(951,1564),Vector2(927,1672),
	Vector2(771,1793),Vector2(720,1887),Vector2(810,2008),Vector2(810,2178)]
const EAST := [Vector2(812,1123),Vector2(787,1184),Vector2(787,1314),
	Vector2(801,1394),Vector2(973,1482),Vector2(1014,1564),Vector2(989,1672),
	Vector2(838,1793),Vector2(783,1887),Vector2(877,2008),Vector2(877,2178)]
const COLD := Color("456171")
const HEMP := Color("b7886a")
const FLAX := Color("f1c791")
var first := 0
var braid := preload("res://game/room_play/views/causeway_dawn/strokes.gd").new()

func _draw() -> void:
	for path in [WEST,EAST]:
		for i in range(first,first+2):
			var a: Vector2 = path[i]
			var b: Vector2 = path[i+1]
			var depth := smoothstep(1120.,2050.,a.y)
			var shade := COLD.lerp(Color("57557e"),depth)
			var rope := HEMP.lerp(Color("947f96"),depth)
			var light := FLAX.lerp(Color("d7b6b8"),depth)
			var trace := PackedVector2Array()
			var gleam := PackedVector2Array()
			var n := (b-a).normalized().orthogonal()
			var sections := ceili(a.distance_to(b)/6.)
			for j in range(sections+1):
				var u := float(j)/sections
				var q := a.lerp(b,u)
				q += Vector2(5.*cos(.13*a.x),11.)*sin(PI*u)
				trace.append(q)
				gleam.append(q-n*1.13)
				if j==0: continue
				var v := q-3.*n
				var w := q+2.7*n+(b-a).normalized()*3.6
				braid.mark([v,v+n*3.,w,w-n*3.],Color(shade,.54))
			line(trace,shade,6.47)
			line(trace,rope,3.86)
			line(gleam,Color(light,.88),1.21)
			braid.finish(self)
		if first==4: _splice(path[4],path[5])
		_splice(path[first+1],path[first+2])

func _splice(q: Vector2,toward: Vector2) -> void:
	var depth := smoothstep(1110.,2050.,q.y)
	var dark := COLD.lerp(Color("59507a"),depth)
	var light := FLAX.lerp(Color("dab4b3"),depth)
	var mid := HEMP.lerp(Color("a07989"),depth)
	var v := (toward-q).normalized()
	var n := v.orthogonal()
	var tip := q+Vector2(6.+3.*sin(.23*q.y),11.+6.*cos(q.x))
	slash(q,tip,2.,dark,2.)
	beam(tip,tip+Vector2(3.,7.),1.03,mid)
	beam(tip,tip+Vector2(-.8,5.),1.11,light)
	l(q-v*3,q+v*8.,dark,12.1)
	for i in range(-1,3):
		var a := q+v*(i*3.)
		l(a-n*5.,a+n*5.+v*2.,mid,2.51)
		l(a-n*4.6,a+n*1.5+v,light,1.43)
	l(q+n*2.+v*8.,q-n*2.-v*3.,dark,3.29)
	l(q+n*1.+v*8.,q-n*3.-v*3.,mid,1.82)
