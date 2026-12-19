extends Node2D
## The stationary bank and the moving parts use the same atlas cuts.
const ART := {
	"basalt": preload("res://rooms/plains/dawn/basalt.png"),
	"crest": preload("res://rooms/plains/dawn/crest.png"),
	"props/meadow": preload("res://rooms/plains/dawn/props/meadow.png"),
}
var t: float
var rng := RandomNumberGenerator.new()
const DEEP="14172c"
const ROCK="282642"
const TIDE="134050"
const WET="176369"
const GOLD="e58e54"
const EDGE="ffefab"
const ROSE="e76176"
const LIGHT="fff7d6"
var job := "bank"
var span := 0.
var rocks: Array[PackedVector2Array] = []
var heads: Array[Rect2] = []
var tufts: Array[Vector3] = []

func _draw():
	rng.seed = 7109
	call(job)

func bank():
	for outline in rocks:
		if outline.size() == 4:
			eave(outline)
			continue
		var uv := PackedVector2Array()
		for a in outline: uv.append((a-Vector2(800,465))/676.)
		draw_colored_polygon(outline,Color.WHITE,uv,ART.basalt)
		for i in outline.size():
			var a := outline[i]
			var b := outline[(i+1)%outline.size()]
			if a.x == b.x:
				face(a,b)
			elif a.y == b.y and b.x > a.x:
				if a.y == 646 or a.y == 700:
					socket(a,b)
				else:
					turf(a,b)
	for v in [Vector3(44,502,.95),Vector3(183,502,.66),Vector3(475,514,.59),Vector3(623,514,.44),Vector3(696,622,.85),Vector3(815,622,.74),Vector3(989,622,.6),Vector3(1335,622,.74),Vector3(1476,622,.89),Vector3(1599,622,.56),Vector3(1696,566,.9),Vector3(2064,518,.76),Vector3(2222,518,.85)]:
		vine(v)
	for box_rect in heads:
		head(box_rect)
	rim(52,Vector2(368,622))

func face(a,b):
	var d = sign(b.y-a.y)
	l(a,b,DEEP,3)
	for j in int(a.distance_to(b)/3.):
		var u = a.lerp(b,r(.1,.97))
		var v = u + Vector2(-d*r(7,24),r(2,18))
		beam(u,v,r(.5,3.5),pick([TIDE,"222843","19394b","195562"]))
	if d < 0: l(a,b,"dda86e",1)

func socket(a,b):
	# One-unit running clearance at each jamb, in shadow only below
	# that lip. The uphill and downhill sides need different lengths.
	var left = {280:558,1030:622,1745:566}[int(a.x)]
	var right = {368:622,1270:622,2012:518}[int(b.x)]
	box(a.x,left,1,a.y-left,DEEP)
	box(b.x-1,right,1,b.y-right,DEEP)
	var w = b.x-a.x
	box(a.x,a.y,w,26,DEEP)
	for i in range(int(a.x+8),int(b.x-6),16):
		slash(Vector2(i,a.y+4),Vector2(i-5,a.y+21),2,"26384e")
	l(a,b,"0b0f22",5)
	l(a+Vector2(0,5),b+Vector2(0,5),"385161",1.2)
	for x in [a.x,b.x]:
		wheel(Vector2(x,a.y+6),9)

func turf(a,b):
	if a.x == 368: a.x = 420
	var w = int(b.x-a.x)
	for i in w:
		var q = a+Vector2(i,1)
		var h = r(10,29)+6*sin(q.x*.074)+4*cos(q.x*.041)
		beam(q,q+Vector2(-r(1,8),h+2),r(1,6),pick([TIDE,ROCK,"1f3751","122534"]))
		beam(q,q+Vector2(-r(0,6),h*.62),r(1,4),pick([TIDE,WET,"345755","15565d"]))
	l(a+Vector2.DOWN*2,b+Vector2.DOWN*2,"df8575",5)
	for i in range(0,w,2):
		var q = a+Vector2(i,r(1,4))
		beam(q,q+Vector2(r(-7,2),r(2,11)),r(.5,2.2),pick(["df7776","a25468","ffc98a","ffe89c","3d6566"]))
	l(a,b,"ffe1a1",2.6)
	for i in range(0,w,13):
		var q = a+Vector2(i,0)
		l(q,q+Vector2(r(4,12),0),LIGHT,1.4)

func vine(v):
	place(v.x,v.y,r(-.1,.1),v.z)
	sprite("props/meadow",Rect2(885,60,342,444),Rect2(-27,-2,56,73))
	reset()

func eave(outline):
	p(outline,DEEP)
	for x in [443,587]:
		var q = Vector2(x,532)
		l(q,q+Vector2(0,90),"22334d77",6)
		l(q,q+Vector2(0,90),"17636988",2)
		l(q+Vector2(0,38),q+Vector2(33,0),"1a384888",4)
	sprite("props/meadow",Rect2(32,1044,1190,128),Rect2(420,514,214,20))
	l(Vector2(633,531),Vector2(662,515),WET,2)
	l(Vector2(420,514),Vector2(666,514),EDGE,2)
	wheel(Vector2(633,524),6)

func head(rect):
	var c = rect.get_center().x
	var dir = -1 if c < 1150 else 1
	place(c,rect.position.y)
	for dx in [-11,11]:
		l(Vector2(dx,-33),Vector2(dx,-470),DEEP,2)
		l(Vector2(dx-1,-33),Vector2(dx-1,-470),"ffebabbd",.8)
	# A short cantilever points out of the arena. No lintel across the sky.
	var brace = [Vector2(0,-14),Vector2(dir*64,-79),Vector2(dir*76,-173)]
	line(brace,DEEP,10)
	line(brace,"20505a",6)
	line(brace,GOLD,1.5)
	l(Vector2(dir*11,-98),Vector2(dir*64,-79),DEEP,4)
	l(Vector2(dir*11,-99),Vector2(dir*64,-80),GOLD,1)
	wheel(Vector2(dir*11,-98),5)
	l(brace[1],Vector2(dir*385,-468),"392b41",1.7)
	l(brace[2],Vector2(dir*76,-468),DEEP,2)
	l(brace[2],Vector2(dir*11,-98),DEEP,2)
	wheel(brace[2],8)
	wheel(brace[1],12)
	box(-16,-71,32,71,DEEP)
	for x in range(-13,13,7):
		box(x,-68,5,65,pick([TIDE,WET,"294354"]))
	for y in [-71,-43,-10]:
		collar(-19,y,38)
	for x in [-15,13]:
		box(x,-68,2,67,GOLD)
	wheel(Vector2(0,-28),20)
	box(-20,-5,40,5,DEEP)
	box(-19,-4,38,1.5,GOLD)
	reset()
	for x in [rect.position.x,rect.end.x]:
		wheel(Vector2(x,rect.end.y+7),7)
	box(rect.position.x,rect.end.y,rect.size.x,10,DEEP)
	box(rect.position.x,rect.end.y,rect.size.x,2,"b27150")

func collar(x,y,w):
	box(x,y,w,9,DEEP)
	box(x+1,y+1,w-2,5,"965447")
	box(x+1,y+1,w-2,2,GOLD)
	box(x+2,y+1,w*.5,1,EDGE)
	for dx in [4,w-4]:
		dot(Vector2(x+dx,y+4),1.6,DEEP)
		dot(Vector2(x+dx-.3,y+3.5),1,EDGE)

func shutter():
	box(0,0,32,span,DEEP)
	for x in [2,12,22]:
		box(x,0,8,span,"593746")
		box(x+1,0,4,span,"8d4f49")
		box(x+1,0,1,span,GOLD)
	for y in range(4,int(span-18),22):
		var a = Vector2(3,y+14)
		var b = Vector2(29,y)
		l(a,b,DEEP,9)
		l(a,b,TIDE,5)
		l(a,b,"995246",2)
		l(a-Vector2(0,2),b-Vector2(0,2),GOLD,1)
	for x in [1,27]:
		box(x,0,4,span,DEEP)
		box(x+1,0,1,span,"f9c578")
	for y in [0,span*.5-28,span*.5+20,span-9]:
		collar(0,y,32)
	var c = Vector2(16,span*.5)
	wheel(c,16)
	dot(c,9,DEEP)
	for d in [-1,1]:
		var axis = Vector2(5,5*d)
		l(c-axis,c+axis,"ff9658",3)
		l(c-axis,c+axis,EDGE,1.2)

func rim(w,origin):
	place(origin.x,origin.y)
	box(0,0,w,16,DEEP)
	var n = ceili(w/168.)
	for i in n:
		var width = w/n
		sprite("crest",Rect2(39,880,1458,58),Rect2(i*width,0,width,15))
	box(2,0,w-4,1.8,LIGHT)
	for x in [6,w-6]:
		dot(Vector2(x,8),3.6,DEEP)
		dot(Vector2(x,8),2,EDGE)
	reset()

func skirt():
	# Sliding struts and bearing travel as one body. The front wall of
	# each well occludes the unused stroke below the physical socket.
	var w = span
	var h = 145
	var c = w*.5
	box(0,0,w,h,"11182c")
	for x in range(2,int(w-6),7):
		box(x,12,6,h-12,pick(["183147","18283e","172239","1e3448"]))
		for j in 4:
			var a = Vector2(x+r(1,5),r(14,h-15))
			slash(a,a+Vector2(r(-.5,.5),r(5,25)),r(.3,1.15),pick(["115d683c","05071d61","90a29326"]))
	# The top flange casts a cool shadow. A second falls from each crossbar.
	for y in [12,72]:
		draw_polygon([Vector2(0,y),Vector2(w,y),Vector2(w,y+39),Vector2(0,y+22)],
			[Color("090827c7"),Color("090827df"),Color("06112400"),Color("06112400")])
	for y in [13,80]:
		for d in [-1,1]:
			var q = Vector2(c+d*5,y+56)
			var b = Vector2(c+(c-6)*d,y)
			l(q,b,DEEP,13)
			l(q,b,"235763",7)
			var offset = Vector2(0,2.6)
			l(q-offset,b-offset,"739683",1)
			l(q+offset,b+offset,"102842",1.4)
			for j in 5:
				var knurl = q.lerp(b,r(.22,.96))-offset
				slash(knurl,knurl+q.direction_to(b)*r(2,8),.55,"e5c49192")
			var end = q.lerp(b,.85)
			dot(end,3.4,DEEP)
			dot(end,2.2,"874337")
			dot(end-Vector2(.5,.5),1.35,"ffc371")
	for x in [0,w-11]:
		box(x,0,11,h,DEEP)
		box(x+2,0,6,h,"266369")
		box(x+2,0,1.5,h,GOLD)
		for y in range(20,h,15):
			box(x+3,y,5,4,DEEP)
	for y in [66,126]:
		box(0,y,w,8,DEEP)
		box(1,y+1,w-2,2,TIDE)
		for x in range(18,int(w-15),14):
			box(x,y+4,9,1.6,"263e4f")
		collar(c-7,y,14)
		for x in [0,w-14]:
			collar(x,y,14)
	for side in [-1,1]:
		for j in 3:
			var a = Vector2(c+side*10,21+8*j)
			var b = Vector2(c+side*(minf(c-9,67)-j*7),15+j*10)
			slash(a,b,5,DEEP,-side*2)
			slash(a,b,3,"398780",-side*2)
			slash(a,b,1.3,GOLD,-side*2)
	rim(w,Vector2.ZERO)

func bearing():
	var radius = 20 if span > 100 else 14
	dot(Vector2.ZERO,radius+3,DEEP)
	for j in 12:
		var d = Vector2.from_angle(j*TAU/12)
		l(d*(radius+1),d*(radius+3),GOLD,2.3)
	wheel(Vector2.ZERO,radius)

func load_mark():
	box(2,0,span-4,5,"ffcc5470")
	box(2,0,span-4,2,"fff9b6")
	for x in [6,span-6]:
		dot(Vector2(x,8),3,"ffab54")
		dot(Vector2(x,8),2,LIGHT)
	for d in [-1,0,1]:
		var x = span*.5+d*8
		var a = Vector2(x-3,6)
		var b = Vector2(x,10)
		var end = Vector2(x+3,6)
		line([a,b,end],DEEP,4)
		line([a,b,end],EDGE,1.7)

# A west-to-east gust from the far meadow reaches the grass 0.8 s later.
func gust(x):
	var phase = (t-x/200.+.7)*TAU/5.5
	return .11+.84*pow(.5+.5*cos(phase),5.)+.05*sin(t*4.-x*.12)

func blades():
	for v in tufts:
		var f = gust(v.x)
		var q = Vector2(v.x,v.y+1)
		var tip = q + Vector2(v.z*(.15+f),-v.z*(1.-.31*f))
		var mid = q.lerp(tip,.56)+Vector2(-1,-.25)
		beam(q,mid,1.2,TIDE)
		l(mid,tip,"2f6667",.9)
		if sin(v.x) > -.14:
			slash(mid,tip+Vector2(1,-.2),1.15,ROSE if v.z>8 else GOLD)
	for v in [Vector3(35,502,.85),Vector3(164,502,.54),Vector3(444,514,.49),Vector3(604,514,.47),Vector3(684,622,.82),Vector3(786,622,.53),Vector3(926,622,.22),Vector3(985,622,.31),Vector3(1348,622,.25),Vector3(1471,622,.42),Vector3(1494,622,.58),Vector3(1558,622,.52),Vector3(1656,566,.56),Vector3(1702,566,.35),Vector3(2056,518,.79),Vector3(2148,518,.46),Vector3(2220,518,.9)]:
		var f = gust(v.x)
		draw_set_transform(Vector2(v.x,v.y+2),.17*f,Vector2(-v.z,v.z*(1.-f*.09)))
		sprite("props/meadow",Rect2(648,545,584,372),Rect2(-31,-51,86,55))
	reset()
	for rect in heads:
		var x = rect.get_center().x
		var f = gust(x)
		var pin = Vector2(x+8,rect.position.y-65)
		var prev = pin
		for j in range(1,14):
			var k = j/13.
			var tip = pin + Vector2(k*(19+32*f),k*(40-29*f)+k*4*sin(t*5-k*7))
			l(prev,tip,"a2474d",8-6*k)
			l(prev-Vector2(0,2),tip-Vector2(0,2),"ffb170",1)
			prev = tip
		dot(pin,2.2,EDGE)

func sprite(key,source,target,tint=Color.WHITE):
	draw_texture_rect_region(ART[key],target,source,tint)

func r(a,b): return rng.randf_range(a,b)

func pick(options): return options[rng.randi_range(0,options.size()-1)]

func co(c): return c if c is Color else Color(c)

func place(x,y,angle=0.0,size=1.0): draw_set_transform(Vector2(x,y),angle,Vector2.ONE*size)

func reset(): draw_set_transform(Vector2.ZERO)

func l(a,b,c,w=1.0): draw_line(a,b,co(c),w,true)

func line(points,c,w=1.0): draw_polyline(PackedVector2Array(points),co(c),w,true)

func p(points,c): draw_colored_polygon(PackedVector2Array(points),co(c))

func box(x,y,w,h,c): draw_rect(Rect2(x,y,w,h),co(c))

func dot(a,d,c): draw_circle(a,d,co(c),true,-1,true)

func beam(a,b,w,c):
	var n=(a-b).normalized().orthogonal()*w
	p([a-n,a+n,b],c)

func slash(a,b,w,c,bend=0.0):
	var n=(a-b).normalized().orthogonal()
	var m=a.lerp(b,.4)+n*bend
	p([a,m+n*w,b,m-n*w],c)

func wheel(a,d):
	dot(a,d*.95,DEEP)
	sprite("props/meadow",Rect2(534,126,328,332),Rect2(a-Vector2.ONE*d,Vector2.ONE*d*2))
