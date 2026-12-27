extends "res://rooms/plains/p06/visual/paint.gd"
## Five linen sails in a spun wheel. The warp follows the sail's hems,
## the brighter radial bands show where the ribs pull the cloth taut.
const IRON := "43536a"
const OXIDE := "855555"
const WOOD := "936752"
const REED := "deb57e"
const BRASS := "e5b679"
const SUN := "fee4a6"
const STORM := "4a6470"

func _draw() -> void:
	rng.seed = 10338
	for j in 5:
		place(0,0,j*TAU/5.)
		_sail(j)
	reset()
	_hub()

func _sail(index: int) -> void:
	var root := Vector2(32,0)
	var tip := Vector2(384,-15)
	var tail := Vector2(306,154)
	var toe := Vector2(140,25)
	var bowed := Vector2(6,6)
	var open := Vector2(5,4)
	var luff := [Vector2(124,-1),Vector2(166,-12),Vector2(285,-11),tip]
	var hem := [toe,Vector2(224,88),Vector2(269,98),tail]
	l(root,tip,IRON,13)
	l(root,tip,WOOD,10)
	l(root+Vector2(0,-3),tip+Vector2(0,-3),REED,3.2)
	l(root+Vector2(0,3),tip+Vector2(0,3),"614157",1.7)
	l(root,tail,IRON,5.2)
	l(root,tail,"deb27d",2.5)
	l(Vector2(91,0),tail,IRON,1.8)
	l(Vector2(384,-15),tip.rotated(-TAU/5.),IRON,2.4)
	l(Vector2(384,-15),tip.rotated(-TAU/5.),SUN,1.2)
	var lines: Array[PackedVector2Array] = []
	# A little cloth turns away behind each stay. The dusky strip just
	# below it is the shadow of the crease, not a rigid metal slat.
	var seam := [0.,.068,.23,.405,.58,.763,.794,.938,1.]
	for j in seam.size():
		var path := PackedVector2Array()
		for k in 15:
			var t := k/14.
			var pleat := 1.+.12*cos(j+index)
			var q := _pt(luff,seam[j]).lerp(_pt(hem,seam[j]),t)
			q += (bowed if j%2 else open)*sin(t*PI)*pleat
			path.append(q)
		lines.append(path)
	for j in seam.size()-1:
		var a := lines[j]
		var b := lines[j+1]
		var rust := j in [0,5,7]
		var light := Color("d98a73") if rust else Color("ffdfa8")
		var shade := Color("904e58") if rust else Color("aa886f")
		var low := light.lerp(shade,.34+.08*sin(j*3.+index))
		for k in 14:
			var lo := k/14.
			var hi := (k+1)/14.
			var u := a[k]
			var v := b[k]
			var w := b[k+1]
			var z := a[k+1]
			var lit := light.lerp(low,.22+.21*cos(hi*PI*2))
			var dim := low.lerp(shade,.31+.11*sin(lo*PI*3))
			draw_polygon([u,v,w,z],[dim,lit,lit,dim])
			if j>0 and not rust:
				beam(v,u.lerp(v,.55),.97,"ffe3c166")
				beam(u,w.lerp(z,.72),.75,"93677042")
			if j==3 and k==8 and index in [1,4]:
				p([u,v.lerp(u,.46),w.lerp(z,.82)],"6f635f9b")
			if k in [3,7,11]:
				l(u,v,"b38d75",.84)
		if not rust:
			line(a,WOOD,1.9)
			line(b,"fcd292",1.7)
		for wear in 22:
			var k := rng.randi_range(0,13)
			var q := a[k].lerp(b[k],r(.06,.88))
			var end := q.lerp(a[k+1].lerp(b[k+1],r(.17,.95)),r(.25,.99))
			slash(q,end,r(.6,2),pick(["8057572d","fff6ab63","b6535925"]))
	for path: PackedVector2Array in [lines[0],lines[-1]]:
		line(path,IRON,4.2)
		line(path,REED,2.1)
	for j in seam.size():
		var mark := _pt(hem,seam[j])
		var at := _pt(luff,seam[j])
		if j:
			l(_pt(hem,seam[j-1]),mark,"61445c",3.1)
			l(_pt(hem,seam[j-1])-Vector2(0,1),mark-Vector2(0,1),REED,1.2)
		l(at+Vector2(-3,-9),at+Vector2(1,6),OXIDE,6.2)
		l(at+Vector2(-2,-9),at+Vector2(2,5),SUN,2.)
		dot(mark,3.,IRON)
		dot(mark,1.5,BRASS)
	for q in [Vector2(75,-2),Vector2(98,-2),tip]:
		p([q+Vector2(-7,-10),q+Vector2(5,-10),q+Vector2(7,8),q+Vector2(-4,10)],IRON)
		l(q+Vector2(-4,-9),q+Vector2(-2,8),BRASS,2.2)
		dot(q,2.5,REED)

func _pt(curve: Array,t: float) -> Vector2:
	return curve[0].bezier_interpolate(curve[1],curve[2],curve[3],t)

func _hub() -> void:
	var at := Vector2.ZERO
	dot(at,73,STORM)
	ring(at,69,WOOD,5)
	ring(at,66,SUN,1.85)
	ring(at,61,"6a5854",7)
	ring(at,52,BRASS,4)
	for i in 10:
		var axis := Vector2.from_angle(i*TAU/10)
		var n := axis.orthogonal()
		var x := axis*65
		p([axis*19-n*4,axis*42-n*10,axis*54,axis*39+n*10,axis*19+n*4],IRON)
		p([axis*23,axis*40-n*8,axis*51,axis*40+n*8],REED)
		p([axis*23,axis*40+n*8,axis*51],WOOD)
		dot(x,4.,IRON)
		dot(x,2.1,SUN)
	dot(at,31,WOOD)
	ring(at,28,SUN,2.3)
	ring(at,24,IRON,5.)
	dot(at,19,REED)
	dot(at,13,"986f5a")
	beam(Vector2(-12,-7),Vector2(4,-19),3.,SUN)
