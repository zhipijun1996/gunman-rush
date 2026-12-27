extends "paint.gd"
## A deterministic pass shared by both halves of the cache.

var flags: Array[Vector2] = []
var cables: Array = []
var _blades := preload("faces.gd").new()

func beam(a,b,w,c):
	var n: Vector2 = (a-b).normalized().orthogonal()*w
	_blades.triangle(a-n,a+n,b,co(c))

func _draw() -> void:
	rng.seed = 3119
	workings()
	terrain()

func workings():
	for path in cables:
		line(path,"44354cb0",1.45)
		var highlight := PackedVector2Array()
		for point in path: highlight.append(point - Vector2(0,.8))
		line(highlight,"ffe6a762",.7)
	# Nest legs have patina and one rim of lit brass. Recede toward the valley.
	for a in [Vector2(1090,573),Vector2(1250,573),Vector2(2209,719),Vector2(2400,719),Vector2(1647,1032),Vector2(1450,1310),Vector2(1998,1014)]:
		var h=1630-a.y
		for i in range(0,int(h),72):
			var b=a+Vector2(-48*i/h,i)
			var w=16+86*i/h
			var alpha=.24+.37*exp(-i/174.)
			var c=fade("233950",alpha)
			var end=b+Vector2(w,0)
			l(b,b+Vector2(-48*72/h,72),c,7)
			l(end,end+Vector2(38*72/h,72),c,6)
			l(b,b+Vector2(w+3,66),c,3)
			l(b+Vector2(-3,66),end,c,3)
			l(b,end,c,6)
			l(b,end,fade(GOLD,alpha*.76),1.4)
			dot(end,1.4,fade(LIGHT,alpha))
	for x in [865,1003]:
		for d in [-4,4]:
			box(x+d-1,286,1.5,1148,"463a5480")
		line([Vector2(x,290),Vector2(1051,180)],"45375399",2)
		wheel(Vector2(x,290),19)
	for side in ["L","R"]:
		var a=pt(g[side].bell)
		var d=-1 if side=="L" else 1
		place(a.x,a.y)
		# Offset the foot outside the strike area so the clapper reads against the sky.
		var elbow=Vector2(47*d,17 if side=="L" else 39)
		var beams=[[elbow,Vector2(47*d,-90)],[Vector2(0,-53),Vector2(42*d,-89)],[Vector2(0,-84),Vector2(72*d,-96)],[Vector2(72*d,-96),Vector2(98*d,-71)]]
		if side=="L": beams.append([elbow,Vector2(-4,37)])
		for pair in beams:
			var u=pair[0]
			var v=pair[1]
			var normal=(v-u).normalized().orthogonal()*3
			if normal.x-normal.y<0: normal=-normal
			l(u,v,DEEP,10)
			l(u,v,TIDE,5)
			l(u+normal,v+normal,GOLD,1.7)
			slash(u+normal,u.lerp(v,.55)+normal,.8,LIGHT)
		for y in [-88,-62,elbow.y-8]:
			box(47*d-8,y,16,8,DEEP)
			box(47*d-7,y+1,14,1.5,EDGE)
			dot(Vector2(47*d,y+4),1.5,GOLD)
		if side=="L":
			box(-13,33,18,7,DEEP)
			box(-12,34,16,1.8,GOLD)
		wheel(Vector2(0,-84),12)
		reset()
	for a in [Vector2(1050,137),Vector2(1447,56)]:
		l(a,a+Vector2(0,-168),DEEP,4)
		l(a+Vector2(-64,-92),a+Vector2(48,-92),DEEP,7)

func terrain():
	for j in len(g.poly):
		var pts=PackedVector2Array()
		for a in g.poly[j]: pts.append(pt(a))
		if j in [2,3,4,5]:
			var bounds=Rect2(pts[0],Vector2.ZERO)
			for a in pts: bounds=bounds.expand(a)
			var uv=PackedVector2Array()
			for a in pts: uv.append((a-bounds.position)/maxf(655,maxf(bounds.size.x,bounds.size.y)))
			draw_colored_polygon(pts,Color.WHITE,uv,ART.basalt)
			for i in len(pts):
				var a=pts[i]
				var b=pts[(i+1)%pts.size()]
				if a.x==b.x and a.x>0 and a.x<2950:
					var dir=sign(b.y-a.y)
					l(a,b,WET,2.5)
					for k in int(abs(a.y-b.y)/5):
						var q=a.lerp(b,r(0,1))
						beam(q,q+Vector2(-dir*r(4,23),r(-21,4)),r(1,6),pick([WET,TIDE,ROCK]))
					_blades.submit(self)
				if b.x>a.x and b.y==a.y: garden(a,b)
		elif j in [0,1,10]:
			var a=pts[0]
			var h=pts[2].y-a.y
			var w=pts[1].x-a.x
			place(a.x,a.y)
			box(0,0,w,h,DEEP)
			for i in range(3,int(w-3),6):
				box(i,0,5,h,pick([ROCK,WET,TIDE]))
			for i in range(10,int(h-32),52):
				box(1,i,w-2,14,DEEP)
				box(1,i,w-2,2,GOLD)
				l(Vector2(2,i+13),Vector2(w-2,i+50),DEEP,5)
				l(Vector2(2,i+16),Vector2(w-2,i+53),WET,2)
			for x in [0,w-5]:
				box(x,0,5,h,DEEP)
				box(x+1,0,1,h,EDGE)
			for y in [19,h-20]:
				wheel(Vector2(w*.5,y),19)
			reset()
		else:
			p(pts,DEEP)
			if j==6:
				trestle(Vector2(1048,1308),558)
				trestle(Vector2(1606,1004),122)
				for i in range(0,282,47):
					var a=Vector2(1606,1038+i)
					l(a,a+Vector2(78,38),WET,8)
					l(a+Vector2(2,39),a+Vector2(74,0),ROCK,4)
				for x in [1607,1680]:
					box(x,1040,8,288,TIDE)
					box(x,1040,2,288,GOLD)
				for y in [1068,1260]:
					wheel(Vector2(1647,y),30)
			elif j in [7,11]: trestle(pts[0],pts[1].x-pts[0].x)
			else:
				trestle(pts[2] if j==8 else pts[4],150)
	_lower_door()
	_upper_door()
	for a in g.oneway:
		plank(Vector2(a[0],a[1]),a[2])
	plank(Vector2(1036,572),256)
	# A pair of recessed brass chevrons below the bottom threshold.
	var drop: Array = g.oneway[0]
	var centre := Vector2(drop[0]+drop[2]*.5, drop[1])
	for y in [15,25]:
		var notch=[centre+Vector2(-11,y),centre+Vector2(0,y+7),centre+Vector2(11,y)]
		line(notch,DEEP,5.0)
		line(notch,GOLD,3.3)
		line(notch,LIGHT,1.65)
	for a in [Vector2(1045,572),Vector2(1276,572),Vector2(182,940),Vector2(2575,1050),Vector2(1468,526),Vector2(1980,1004),Vector2(2170,716),Vector2(536,810),Vector2(2453,716),Vector2(1114,1308),Vector2(1310,1308)]:
		tuft(a,39,.77)
	for a in [Vector2(1034,376),Vector2(1430,446),Vector2(1460,1060),Vector2(2262,752),Vector2(2303,752),Vector2(1220,1338),Vector2(1484,1338),Vector2(2102,1040),Vector2(142,575),Vector2(2855,550)]:
		vine(a)
	for a in [Vector2(1088,1656),Vector2(717,1656),Vector2(2718,1260),Vector2(308,1554),Vector2(2934,859),Vector2(2320,1262),Vector2(62,780)]:
		tuft(a,73,1.52)

func _upper_door() -> void:
	# The top exit is narrower than the grate. Keep its clear width visible.
	var west: Array = g.crown[0]
	var east: Array = g.crown[1]
	for piece in g.crown:
		var origin := Vector2(piece[0],piece[1])
		var w: float = piece[2]
		var h: float = piece[3]
		place(origin.x,origin.y)
		box(0,0,w,h,DEEP)
		trestle(Vector2(0,h-33),w)
		box(0,h-3,w,3,GOLD)
		box(0,h-3,w,1,LIGHT)
		for x in [0,w-8]:
			box(x,0,8,h,DEEP)
			box(x+2,0,2,h,GOLD)
			dot(Vector2(x+4,h-6),2,EDGE)
		reset()
	var centre := Vector2((west[0]+west[2]+east[0])*.5,west[1])
	for y in [16,26]:
		var notch := [centre+Vector2(-11,y),centre+Vector2(0,y-7),centre+Vector2(11,y)]
		line(notch,DEEP,5.0)
		line(notch,GOLD,3.3)
		line(notch,LIGHT,1.65)

func _lower_door() -> void:
	# The through-platform spans only the real P05 opening. Both solid lips
	# and the landing are read from the same entities as the session collision.
	for poly in g.lips:
		var points := PackedVector2Array()
		var uv := PackedVector2Array()
		for a in poly:
			points.append(pt(a))
			uv.append((pt(a)-pt(poly[0]))/655.)
		draw_colored_polygon(points,Color.WHITE,uv,ART.basalt)
		for i in points.size():
			var a := points[i-1]
			var b := points[i]
			if a.y == b.y and a.x < b.x:
				garden(a,b)
			elif a.x == b.x:
				l(a,b,WET,2.5)
	var bearer: Array = g.bearer
	var cap: Array = g.cap
	box(bearer[0],bearer[1],bearer[2],bearer[3],DEEP)
	trestle(pt(bearer),bearer[2])
	plank(pt(cap),cap[2])

func garden(a,b):
	var w=int(b.x-a.x)
	for i in range(w):
		var q=a+Vector2(i,0)
		var h=r(12,34)+sin(i*.042)*7
		beam(q,q+Vector2(-r(1,11),h),r(2,8),pick([TIDE,TIDE,ROCK,WET]))
		beam(q,q+Vector2(-r(1,9),h*.5),r(2,7),pick(["247165","337d67","18505a"]))
	_blades.submit(self)
	for i in range(0,w,33):
		var q=a+Vector2(i+r(-8,8),0)
		tuft(q,r(26,48),r(.21,.44))
		if chance(.22): vine(q)
	l(a,b,"f69582",6)
	l(a,b,"fff4be",2.0)
	for i in range(0,w,3):
		var q=a+Vector2(i+r(-1.4,1.4),0)
		beam(q+Vector2(0,r(1,5)),q+Vector2(-r(-3,10),r(5,14)),r(.8,2.4),pick(["ff8279","b35569","ffbc84","ffe89c"]))
	_blades.submit(self)

func tuft(a,w,scale):
	var sz=Vector2(w*1.04+scale*21,scale*45)*r(.82,1.03)
	var c=Color(1,1,1)
	sprite("props/meadow",Rect2(648,545,584,372),Rect2(a-sz*Vector2(.62,.95),sz),c)
	glow(a-Vector2(sz.x*.22,sz.y*.5),sz.y*.74,"ff9a74",.24)

func vine(a):
	var k=r(.55,1.5)
	place(a.x,a.y,r(-.16,.15),k)
	sprite("props/meadow",Rect2(885,60,342,444),Rect2(-41,-7,61,79))
	reset()

func _init() -> void:
	for pair in [[Vector2(132,570),Vector2(382,705)],[Vector2(382,705),Vector2(1044,356)],[Vector2(1460,413),Vector2(2388,598)],[Vector2(2388,598),Vector2(2810,548)],[Vector2(1050,370),Vector2(1140,572)],[Vector2(1450,443),Vector2(1208,572)],[Vector2(1612,1038),Vector2(2120,1035)]]:
		var a=pair[0]
		var b=pair[1]
		var path=[a]
		for i in range(1,51):
			var k=i/50.
			var v=a.lerp(b,k)+Vector2(0,a.distance_to(b)*.11*sin(PI*k))
			path.append(v)
			if i%5==0 and i<50:
				if v.x>2080 and v.x<2530: continue
				if v.x>266 and v.x<625: continue
				if v.y>462 and v.x>1000 and v.x<1320: continue
				if v.x<1740 and v.y>1000: continue
				flags.append(v)
		cables.append(path)
