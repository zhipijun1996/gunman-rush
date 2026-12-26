extends "res://rooms/plains/p06/visual/paint.gd"
## Folded dock leaves. The crease at y=0 is the one-way surface. Veins fan
## out from one socket underneath, the pale stalk is a background element.
const ROOTS := {
	"gate_leaf": Vector2(483,582),
	"west_frond": Vector2(1080,486),
	"west_leaf": Vector2(1396,830),
	"east_leaf": Vector2(1823,974),
	"east_frond": Vector2(2492,660),
}

func _draw() -> void:
	for id in ROOTS:
		var blade := FixedWorldProvider.rect(g.entities[id].properties.rect)
		var foot: Vector2 = ROOTS[id]
		rng.seed = int(foot.x*31)
		var a := blade.position
		var length := blade.size.x
		var side := signf(blade.get_center().x-foot.x)
		var k := clampf(length/147.,.69,1.)
		var neck := a+Vector2(length*(.5-.126*side),_depth(.374)*k-3.)
		var elbow := foot+Vector2(-33*side*k,-(foot.y-neck.y)*.68)
		var shoulder := neck+Vector2(-52*side*k,12)
		_stem(foot,elbow,shoulder,neck,k)
		draw_set_transform(a+Vector2(length if side<0 else 0,0),0,Vector2(side,1))
		_blade(length,k)
		reset()

func _stem(a: Vector2,b: Vector2,c: Vector2,d: Vector2,k: float) -> void:
	var spine := PackedVector2Array()
	var edge := PackedVector2Array()
	for i in 27:
		var t := i/26.
		var pos := a.bezier_interpolate(b,c,d,t)
		var n := a.bezier_derivative(b,c,d,t).normalized().orthogonal()
		var width := k*(3.96+3.6*pow(t,4)+2.6*pow(1-t,5))
		var near := pos+n*width
		var far := pos-n*width
		if i:
			var shadow := Color("43746cba")
			var core := Color("8eb06ecf")
			var glint := Color("fff0b39a")
			draw_polygon([edge[-2],near,far,edge[-1]],[shadow,shadow,core,core])
			l(edge[-1],far,glint,1.2*k)
			if i%3:
				slash(spine[-1]+n*width*.52,pos+n*width*.65,.72,"416c6383")
		edge.append_array([near,far])
		spine.append(pos)
	# The last sheath wraps around the junction. The roots sit well behind
	# the bank even in the small coin recess.
	for i in [16,22]:
		var pos := spine[i]
		var heading := (spine[i+1]-spine[i]).normalized()
		var cross := heading.orthogonal()*4.8*k
		var torn := pos+heading*11.+cross*2.2
		p([pos-cross,pos+cross,torn],"527e66c8")
		beam(pos+cross,torn,1.26,"b7c385")
		l(pos-cross,pos+cross,"375e60a9",1.17)
		l(pos+heading-cross,pos+heading+cross,"f8d898a6",1.05)

func _depth(t: float) -> float:
	return 4.+pow(maxf(0.,sin(t*PI)),.74)*(18.+6*cos(3.65*t))+2.*(1.-t)

func _blade(w: float,k: float) -> void:
	var socket := Vector2(w*.374,_depth(.374)*k-3.)
	var rim := PackedVector2Array()
	for i in 41:
		var t := i/40.
		var next := Vector2(w*t,_depth(t)*k)
		if i:
			var u := rim[-1]
			var low := Color("194052")
			var green: Color = mix("63ae6c","becd69",.42+.5*cos(t*5))
			draw_polygon([Vector2(u.x,0),Vector2(next.x,0),next,u],[green,green,low,low])
		rim.append(next)
	# Countershading and deep curved cuts between the subsidiary veins.
	for i in range(0,40,3):
		var t := i/40.
		var tip := Vector2(w*t,2.65)
		var adj := Vector2(w*minf(1.,t+.073),2.65)
		var turn := 1. if t>.374 else -1.
		var base := socket.lerp(rim[i],.45)
		var rib := base.lerp(tip,.49)+Vector2(1.2*turn,0)
		draw_polygon([base,tip,adj],[Color("083e49ab"),Color("e1e68086"),Color("24505e85")])
		beam(rib,base,1.36,"326455")
		beam(rib,tip,1.13,"a3c265")
		slash(base+Vector2(1,0),tip,.91,"dfdd81",.84)
	# The rolled blade has a dark underside and a continuous golden contact.
	line(rim,"13293c",3.2)
	for i in range(1,41):
		var a := rim[i-1]
		var b := rim[i]
		l(a-Vector2(0,1.8),b-Vector2(0,1.8),"236363",1.62)
		if i%4: beam(a-Vector2(0,2.47),b-Vector2(0,2.47),.78,"6ba373")
	beam(socket-Vector2(8,1),socket+Vector2(3,4),2.3,"17384a")
	beam(socket+Vector2(10,-2),socket+Vector2(3,4),2.3,"40786a")
	box(0,0,w,4.5,"223844")
	box(.5,.6,w-1,2.34,"c4ce65")
	l(Vector2(.6,.73),Vector2(w-.6,.73),LIGHT,1.6)
	for i in range(4,int(w)-2,4):
		var start := Vector2(i+1,.77)
		beam(start,start+Vector2(-r(2,5),r(2,4)),r(.7,1.71),pick(["ffdaa0","f5f69d","c4d669","bef094"]))
	for x in [1,w-1]:
		l(Vector2(x,1),Vector2(x,4),"324352",1.67)
		dot(Vector2(x,.81),1,EDGE)
