extends "res://rooms/plains/p06/visual/paint.gd"
## Two banks of speaking pipes turn into the wind. Work in bell radii:
## the sections turn from a tilted ellipse to a straight upright sleeve.
const Strokes = preload("../causeway_dawn/strokes.gd")
const PROFILE := [-1.,-.96,-.83,-.74,-.69,-.62,-.53,-.4,-.27,-.14,.08,.31,.54,.67,.78,.83,.92,.97,1.]
const ENAMEL := [
	"5b5459","b08665","757564","849281","b0a078","87a08a","799783","537973",
	"41696b","3f6467","2f5260","294456","293b52","2a354c","2c364e","37445a","344259","463d51","242e44"
]
const BRASS := [
	"996649","ffe59d","d89b65","e6a465","ffcf7b","deac66","c38b56","ba7850",
	"a96d50","96594a","824b44","71464b","604051","564254","735257","995c4d","694654","503f51","38364c"
]
const DEEP_BORE := Color("202f43")
const MIST := Color("4b7885")
var stamp := Strokes.new()
var angles: Array[Vector2] = []
var facing := 1.
var tint: Color

func _draw() -> void:
	rng.seed = 4181
	angles.clear()
	for c: int in 57:
		angles.append(Vector2.from_angle(TAU*c/56.))
	_back()
	# The two ranks have different voices. The smaller trebles are
	# set into the shadow of the folded brass shoulder.
	_horn(Vector2(3,171),53,-1,.31)
	_horn(Vector2(126,252),100,-1,.34)
	_horn(Vector2(223,344),41,-1,.51)
	_horn(Vector2(1012,163),128,1,.21)
	_horn(Vector2(862,237),129,1,.19)
	_horn(Vector2(789,362),68,1,.31)
	_horn(Vector2(709,411),26,1,.49)
	_bloom()

func _back() -> void:
	for i in 27:
		var x := 8+i*15 if i<12 else 814+(i-12)*22
		var t := 149+.95*x if x<500 else 317.-.59*(x-890)
		var y: float = t+r(-6,12)
		var col: Color = mix("3d6370","7e665d",r(.07,.66))
		box(x,y,24,560,col.darkened(.37))
		box(x+2,y,3,563,"70655c")
		box(x+5,y,7,560,col.darkened(.21))
		box(x+12,y,6,560,col.darkened(.39))
		box(x+18,y,4,560,"303a53")
		l(Vector2(x,y),Vector2(x+21,y),"cda36e",1.4)
		for j in 4:
			box(x,y+22+j*75,24,4,"27384b")
			box(x+3,y+22+j*75,7,2,"806252")

func _bloom() -> void:
	for side in [-1,1]:
		var q := Vector2(115,312) if side<0 else Vector2(760,260)
		glow(q,220,"ffc479",.22)
		glow(q+Vector2(48*side,199),349,"82b5ac",.18)
	# Cool air obscures the feet of the instruments.
	var top := Color(MIST,0)
	var dim := Color("3b677bc9")
	var deep := Color("233751")
	draw_polygon([Vector2(-75,239),Vector2(1150,396),Vector2(1150,624),Vector2(-75,513)],[top,top,dim,dim])
	draw_polygon([Vector2(-75,513),Vector2(1150,624),Vector2(1150,810),Vector2(-75,810)],[dim,dim,deep,deep])
	glow(Vector2(347,398),280,"ffd699",.31)
	glow(Vector2(844,530),316,"97d1c9",.16)

func _horn(center: Vector2, radius: float, side: int, haze: float) -> void:
	facing = side
	tint = Color(MIST,haze)
	draw_set_transform(center,0,Vector2(side,1)*radius/100.)
	var neck := Vector2(46,215)
	var base := Vector2(0,(670-center.y)*100./radius)
	# The section colour follows the plane normal and a narrow specular run.
	for i in range(1,PROFILE.size()):
		var a: float = PROFILE[i-1]
		var b: float = PROFILE[i]
		var u := neck+Vector2(24*a,0)
		var v := neck+Vector2(24*b,0)
		stamp.face([u,v,v+base,u+base],[_metal(i-1),_metal(i),MIST,MIST])
	_sleeve(216,8,26)
	_sleeve(239,25,28)
	_sleeve(272,6,26)
	_sleeve(411,21,28)
	_sleeve(439,4,25)
	# The lower cylinders intersect the mouth in a continuous flare.
	for j in 21:
		var t := float(j)/21.
		var u := float(j+1)/21.
		var shadow := .38*exp(-t*11.)+.12*sin(PI*t)
		var other := .38*exp(-u*11.)+.12*sin(PI*u)
		for i in range(1,PROFILE.size()):
			var a: float = PROFILE[i-1]
			var b: float = PROFILE[i]
			var ca := _metal(i-1)
			var cb := _metal(i)
			stamp.face([_point(a,t),_point(b,t),_point(b,u),_point(a,u)],
				[ca.lerp(DEEP_BORE,shadow),cb.lerp(DEEP_BORE,shadow),cb.lerp(DEEP_BORE,other),ca.lerp(DEEP_BORE,other)])
	stamp.finish(self)
	for s in [-1,1]:
		var contour := PackedVector2Array()
		for j in 26:
			contour.append(_point(s,j/25.))
		line(contour,"2130489e",1.9)
	for j in 87:
		var a: float = r(-.97,.97)
		var t: float = r(.02,.91)
		var width: float = r(.3,1.6)
		var shade: Color = pick([Color("fff8c429"),Color("f0a86a30"),Color("1d244434"),Color("3c7c753b")])
		beam(_point(a,t),_point(a,r(t,minf(1,t+.19))),width,shade)
	for pair in [Vector2(.056,.075),Vector2(.11,.12),Vector2(.54,.553),Vector2(.585,.64),Vector2(.91,.928)]:
		_band(pair.x,pair.y)
	_wheat()
	_mouth()
	reset()

func _metal(i: int, gold:=false) -> Color:
	if facing<0: i = PROFILE.size()-i-1
	var col := Color(BRASS[i] if gold else ENAMEL[i])
	return col.lerp(MIST,tint.a)

func _point(x: float,t: float) -> Vector2:
	var u := 1.-t
	var local := Vector2(46*(1.-u*u),215*t)
	var radius := 24.+76.*pow(u,4.1)
	var depth := sqrt(maxf(0,1.-x*x))
	return local+Vector2(x,(.29-.19*t)*depth).rotated(-.45*u)*radius

func _band(t: float,u: float) -> void:
	for i in range(1,PROFILE.size()):
		var a: float = PROFILE[i-1]
		var b: float = PROFILE[i]
		var ca := _metal(i-1,true)
		var cb := _metal(i,true)
		stamp.face([_point(a,t),_point(b,t),_point(b,u),_point(a,u)],[ca,cb,cb.darkened(.05),ca.darkened(.05)])
	stamp.finish(self)
	var rim := PackedVector2Array()
	var foot := PackedVector2Array()
	for j in 25:
		rim.append(_point(2.*j/24.-1,t))
		foot.append(_point(2.*j/24.-1,u))
	line(rim,"ffdd8b9a",1.35)
	line(foot,"272944b5",1.6)

func _sleeve(y: float,h: float,radius: float) -> void:
	for i in range(1,PROFILE.size()):
		var a: float = PROFILE[i-1]
		var b: float = PROFILE[i]
		var u := Vector2(46+a*radius,y+2*sqrt(maxf(0.,1.-a*a)))
		var v := Vector2(46+b*radius,y+2*sqrt(maxf(0.,1.-b*b)))
		var ca := _metal(i-1,true)
		var cb := _metal(i,true)
		stamp.face([u,v,v+Vector2(0,h),u+Vector2(0,h)],[ca,cb,cb.darkened(.12),ca.darkened(.12)])
		stamp.face([u,v,v+Vector2(0,2),u+Vector2(0,2)],[ca.lightened(.46),cb.lightened(.36),cb,ca])
		var low := Vector2.DOWN*h
		stamp.mark([u+low,v+low,v+low+Vector2(0,4),u+low+Vector2(0,4)],Color("24273c93"))
	stamp.finish(self)

func _wheat() -> void:
	# Chased wheat, inset between the first two raised collars.
	for row in 5:
		var x := (row-2)*.38
		var root := _point(x,.535)
		var head := _point(x,.155)
		var color := mix("ffc877","a9624e",(x+1)*.5) as Color
		var base := Color(color,.67)
		l(root,head,"252536ab",2.1)
		l(root+Vector2(0,-.8),head,base,1.1)
		for j in 3:
			var t := .5-.084*j
			var a := _point(x,t)
			for signum in [-1,1]:
				var b := _point(x+.152*signum,t-.099)
				slash(a+Vector2(0,2),b+Vector2(0,2),1.93,"302b3ebd")
				slash(a,b,1.83,base)
				beam(a-Vector2(0,1),b,.8,"ffe7ac65")
		slash(_point(x,.30),head,2.16,base)

func _mouth() -> void:
	var last: Vector2
	var old: Color
	var gold := Color("f5b968")
	var center := Vector2(4,8)
	for unit in angles:
		var spot := .5-.49*unit.x*facing
		var col := Color("7b4945").lerp(gold,spot).lerp(MIST,tint.a*.7)
		var bore := Color("26354a").lerp(Color("9c7157"),.28+.47*unit.y+.13*unit.x*facing)
		var pos := (unit*Vector2(100,29)).rotated(-.45)
		if last!=Vector2.ZERO:
			var a := last
			var b := pos
			var u := a*.36+center
			var v := b*.36+center
			stamp.face([a,b,v,u],[old,bore,DEEP_BORE,DEEP_BORE])
			stamp.mark([u,v,center],DEEP_BORE)
			for lip in [Vector3(.883,.921,.63), Vector3(.921,.983,.76),Vector3(.983,1.028,1.),Vector3(1.028,1.083,.45)]:
				var c0 := Color("3b3144").lerp(col,lip.z)
				var c1 := c0.lightened(.28) if lip.z>.9 else c0.darkened(.08)
				stamp.face([a*lip.x,b*lip.x,b*lip.y,a*lip.y],[c0,c0,c1,c1])
		old = bore
		last = pos
	stamp.finish(self)
	for rail in [Vector2(.883,1.5),Vector2(.93,1.35),Vector2(1.076,2.15)]:
		var outline := PackedVector2Array()
		for q in angles:
			outline.append((q*Vector2(100,29)).rotated(-.45)*rail.x)
		line(outline,"343049b9",rail.y)
	var rim := PackedVector2Array()
	for tick in 25:
		var u := PI*(1.11+tick*.0265) if facing>0 else PI*(1.29+tick*.0263)
		rim.append((Vector2.from_angle(u)*Vector2(101,30)).rotated(-.45))
	line(rim,"ffefb9cc",1.9)
	for i in 19:
		var theta := TAU*(i+.35)/19.
		var unit := Vector2.from_angle(theta)
		var q := (unit*Vector2(100,29)).rotated(-.45)
		beam(q*.88,q*.67+center*.5,1.1,"fac07b23")
