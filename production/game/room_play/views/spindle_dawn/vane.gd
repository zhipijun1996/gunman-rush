extends "brass.gd"
## The wheel turns as a rigid assembly. The long seam bows from the spar
## to the clew. Two reef bands hold the hem where it meets the outer hoop.
var radius: float
var count: int

func _draw() -> void:
	rng.seed = 92291
	var step := TAU/count
	for i in count:
		place(0,0,i*step,radius/480.)
		_sail(i)
		_spar()
	reset()
	for d in [radius,radius-30]:
		var w := 10.0 if d==radius else 5.0
		arc(Vector2.ZERO,d,0,TAU,"56536a",w)
		arc(Vector2.ZERO,d,0,TAU,"9b7461",w*.57)
		arc(Vector2.ZERO,d+1,0,TAU,"deb883",1.6)
	for i in count*4:
		var angle := step*.25*i
		place(0,0,angle)
		var slant := 15 if i%2 else -15
		if i%4:
			l(Vector2(radius-30,slant),Vector2(radius,0),"6d5961",4.2)
			l(Vector2(radius-30,slant-1),Vector2(radius,-1),"d0ad7b",1.2)
			for v: Vector2 in [Vector2(radius-30,slant),Vector2(radius,0)]:
				dot(v,4.7,"635366")
				dot(v,2.7,"dfad7d")
				dot(v-Vector2(1,1),1.1,SUN)
		if i%4==2:
			# Scarf over the joint in the bent oak.
			shape([radius-7,-21,radius+6,-15,radius+6,14,radius-6,21],"655161")
			box(radius-3,-15,6,29,"bc7a54")
			for y in [-10,9]: dot(Vector2(radius,y),2,"f4d88e")
	reset()
	_bearing()

# A shallow scallop along the lee edge and a deeper notch at the foot
# keep each piece of canvas distinct against the plain and the sky.
func _cloth(u: float,v: float) -> Vector2:
	var edge := Vector2(108+u*331,6)
	var outer := Vector2(164,60).bezier_interpolate(
		Vector2(217,62),Vector2(311,112),Vector2(394,190),u)
	var fullness := sin(v*PI)
	return edge.lerp(outer,v)+Vector2(12*fullness,fullness*(5+sin(6*u)*4))

func _sail(index: int) -> void:
	var tip := _cloth(1,1)
	l(tip,Vector2(450,0).rotated(.45),"8c6a62",2.8)
	l(tip,Vector2(450,0).rotated(.45),"f5cf88",1.)
	l(tip,Vector2(443,1),"846a65",1.8)
	l(_cloth(0,1),Vector2(63,24),"775564",2.4)
	var seams := [0.,.12,.33,.55,.774,.8,.846,.951,1.]
	for j in seams.size()-1:
		var reef := j in [4,6]
		var lip := j==0 or j==7
		var high := Color("ec9a73") if reef else Color("fff2bf")
		var low := Color("ad6660") if reef else Color("be906d")
		if index%3==1: high = high.lerp(Color("ffdab3"),.26)
		var u: float = seams[j]
		var v: float = seams[j+1]
		for row in 6:
			var k := row/6.
			var a := _cloth(u,k)
			var b := _cloth(v,k)
			var c := _cloth(v,k+1./6.)
			var d := _cloth(u,k+1./6.)
			var shade := .28+.24*cos(k*TAU+.5)+(.19 if lip else 0.)
			var next := .28+.24*cos((k+1./6.)*TAU+.5)+(.19 if lip else 0.)
			var near := high.lerp(low,shade)
			var far := high.lerp(low,next)
			draw_polygon([a,b,c,d],[near.lerp(low,.23),near,far,far.lerp(low,.23)])
			if row in [1,4]: l(a,b,"ab70585e",1.)
			if not lip and j in [1,2,3]:
				beam(a,a.lerp(c,.75),1.5,"ffefb880")
				beam(c,c.lerp(a,.73),1.4,"9c535530")
				for s in 3:
					var f: float = r(0,.97)
					slash(a.lerp(b,f),d.lerp(c,f+.02),r(.7,1.6),pick(["fffbd54c","af755633"]))
			l(a,d,"9f705979" if not reef else "ad6655",1.15)
		var mark := _cloth(v,1)
		l(_cloth(u,1),mark,"996f61",3.)
		l(_cloth(u,1)-Vector2.UP,mark-Vector2.UP,"f8dc98",1.)
		if j in [0,1,2,3,6,7]:
			dot(mark,2.6,"946462")
			dot(mark,1.25,"ffdfa2")
			beam(mark,_cloth(v-.04,.49),3.7,"bd886340")
			beam(mark-Vector2(4,0),_cloth(v-.08,.42),2.2,"fffcd999")
	# A wreath of cut wheat on the ochre band, angled with the weave.
	for k in 5:
		var v := .14+k*.176
		var a := _cloth(.866,v)
		var b := _cloth(.935,v+.089)
		slash(a,b,3.9,"ffd392",2.)
		beam(a,b,1.6,"ed9c6e")
	for u in [0.,1.]:
		var path := PackedVector2Array()
		for j in 7: path.append(_cloth(u,j/6.))
		line(path,"8a6261",3.)
		line(path,"f3d2a0",1.35)

func _spar() -> void:
	shape([50,-13,252,-8,481,-5,481,6,188,10,50,14],"565468")
	shape([57,-10,271,-5,480,-3,480,3,204,6,59,11],"9b6260")
	shape([60,-9,417,-4,480,-2,468,0,198,0,60,3],"d49468")
	slash(Vector2(78,-7),Vector2(426,-4),1.6,"ffe8a6",1.1)
	for i in 13:
		var x: float = r(104,413)
		var y: float = r(-5,4)
		beam(Vector2(x,y),Vector2(x+r(8,34),y+.6),.86,"734c543c")
	for x in [82,126,219,291,376,438]:
		var w := 12 if x<187 else 9
		shape([x-5,-w,x+6,-w,x+8,w,x-4,w],"755465")
		l(Vector2(x-1,-w),Vector2(x+1,w),"edb875",4.)
		l(Vector2(x-3,-w),Vector2(x-1,w),"ffdf95",1.2)
	shape([403,-7,455,-28,454,-19,431,-5,433,7,454,21,453,29,406,7],"645569")
	l(Vector2(415,-6),Vector2(450,-22),"c1946a",2.)
	l(Vector2(415,6),Vector2(451,24),"c1946a",2.)
	dot(Vector2(450,0),11,"635267")
	dot(Vector2(450,0),8.5,"b28363")
	dot(Vector2(450,0),4.4,"675065")
	dot(Vector2(450,0),2.7,"ffda8f")

func _bearing() -> void:
	var center := Vector2.ZERO
	dot(center,76,"434359")
	dot(center,68,"7d5862")
	ring(center,70,"df925a",5.)
	ring(center,72,"efc98b",1.4)
	dot(center,60,"364959")
	ring(center,54,"a8654f",4.)
	for j in count*2:
		var d := Vector2.from_angle(TAU*j/(count*2))
		dot(d*65,3.5,"544358")
		dot(d*65,2.1,"e0b278")
		slash(d*31,d*53,5,"d49265",3.)
		beam(d*49,d*37,2.1,SUN)
