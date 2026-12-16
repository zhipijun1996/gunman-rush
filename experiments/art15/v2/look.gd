extends Node2D


var g:Dictionary
var s:Dictionary
var t:float
var layer=0
var scenery
var canopy
var mill_info=[]
var windmills=[]
var view
var rng=RandomNumberGenerator.new()
var halo
var grain

func present(geom:Dictionary,state:Dictionary)->void:
	g=geom
	s=state
	t=s.time
	if not scenery:
		var radial=Image.create(192,192,false,Image.FORMAT_RGBA8)
		for y in 192:
			for x in 192:
				var a=Vector2(x-95.5,y-95.5).length()/96.
				radial.set_pixel(x,y,Color(1,1,1,pow(max(0.,1.-a),2.45)))
		halo=ImageTexture.create_from_image(radial)
		scenery=add_plane(1)
		rng.seed=3140
		for j in [3]:
			var mills=[]
			mills=[[344,hill(j,344)+22,1.26,"3d5464",.22],[744,hill(j,744)+24,.57,"70637b",.43],[2560,hill(j,2560)+40,1.46,"475564",.24],[2850,hill(j,2850)+20,.69,"6a647d",.38]]
			for m in mills:
				if j>1:
					var sail=add_plane(3)
					sail.mill_info=m
					sail.position=Vector2(m[0],m[1]-249*m[2])
					sail.scale=Vector2.ONE*m[2]
					windmills.append([sail,r(.1,1.2),r(.19,.34)/sqrt(m[2])])
			scenery.mill_info=mills
		canopy=add_plane(5)
		var im=Image.create(384,384,false,Image.FORMAT_RGBA8)
		rng.seed=760
		for y in 384:
			for x in 384:
				im.set_pixel(x,y,Color(1,0.93,0.69,r(0,0.07)) if chance(.54) else Color(0.11,.04,.2,r(.0,.09)))
		grain=ImageTexture.create_from_image(im)
	view=Rect2(-500,-500,4000,3000) if s.atlas else Rect2(s.center-Vector2(402,227),Vector2(804,454))
	for m in windmills:
		m[0].rotation=m[1]+m[2]*(t+sin(t*.9)*.17)
	queue_redraw()
	if not s.atlas and not has_meta("v2_cache"): load("res://art15/v2/bake.gd").attach(self, canopy)

func add_plane(n):
	var plane=get_script().new()
	plane.halo=halo
	plane.layer=n
	plane.g=g
	plane.show_behind_parent=true
	add_child(plane)
	return plane

func _draw():
	if g.is_empty(): return
	if layer==1:
		rng.seed=3119
		sky()
		for j in 3: distance_land(j)
		for m in mill_info: mill.callv(m)
		return
	if layer==3:
		rng.seed=roundi(157*position.x)
		mill.callv(mill_info)
		return
	if layer==5:
		for j in range(3,8): distance_land(j)
		rng.seed=4580
		glow(Vector2(1870,484),970,"ffcc94",.43)
		glow(Vector2(1870,484),482,"fff9b3",.67)
		for i in 12:
			var origin=Vector2(1840+i*8,410)
			var q=Vector2(120+i*230,1650)
			var z=Vector2(64+48*cos(i),0)
			draw_polygon([origin,origin+Vector2(14,0),q+z,q-z],[Color("ffefd324"),Color("ffefd31a"),Color("ffd28f00"),Color("ffdcab00")])
		workings()
		terrain()
		for q in [Vector2(170,760),Vector2(1350,553),Vector2(2774,830),Vector2(370,1530),Vector2(2296,1219),Vector2(1010,1610),Vector2(804,1290)]:
			glow(q,290,"ffb47e",.37)
			glow(q,66,"fff3bb",.56)
		return
	rng.seed=4096
	breeze()
	posies()
	rng.seed=815
	machines()
	creatures()
	draw_set_transform(Vector2.ZERO)
	for j in 5:
		for i in 8:
			if view.intersects(Rect2(i*384,j*384,384,384)): draw_texture(grain,Vector2(i,j)*384)

func r(a,b): return rng.randf_range(a,b)
func chance(n): return rng.randf()<n
func pick(options): return options[rng.randi_range(0,options.size()-1)]
func pt(a): return Vector2(a[0],a[1])
func co(c): return c if c is Color else Color(c)
func mix(c,d,f): return co(c).lerp(co(d),clampf(f,0,1))
func fade(c,a): return Color(co(c),a)
func place(x,y,angle=0.0,size=1.0): draw_set_transform(Vector2(x,y),angle,Vector2.ONE*size)
func reset(): draw_set_transform(Vector2.ZERO)
func l(a,b,c,w=1.0): draw_line(a,b,co(c),w,true)
func line(points,c,w=1.0): draw_polyline(PackedVector2Array(points),co(c),w,true)
func p(points,c): draw_colored_polygon(PackedVector2Array(points),co(c))
func box(x,y,w,h,c): draw_rect(Rect2(x,y,w,h),co(c))
func dot(a,d,c): draw_circle(a,d,co(c),true,-1,true)
func ring(a,d,c,w=1.0): draw_arc(a,d,0,TAU,48,co(c),w,true)
func glow(a,d,c,o):
	draw_texture_rect(halo,Rect2(a-Vector2.ONE*d,Vector2.ONE*d*2),false,fade(c,min(1.,o)))

func oval(a,w,h,c):
	var pts=PackedVector2Array()
	for i in range(22): pts.append(a+Vector2.from_angle(i*TAU/22.0)*Vector2(w,h))
	p(pts,c)

func beam(a,b,w,c):
	var n=(a-b).normalized().orthogonal()*w
	p([a-n,a+n,b],c)

func slash(a,b,w,c,bend=0.0):
	var n=(a-b).normalized().orthogonal()
	var m=a.lerp(b,.4)+n*bend
	p([a,m+n*w,b,m-n*w],c)

func sky():
	var dawn=Vector2(1870,486)
	for i in 200:
		var v=i/100.0
		box(0,i*5,2950,6,mix("055961","67cebd",v*1.43) if v<.7 else mix("67cebd","ffd0bd",pow(min(1.,(v-.7)*2.05),.64)))
	box(0,1000,2950,700,"ffd0bd")
	for i in 170:
		var a=Vector2(r(-500,2950),r(-30,500))
		slash(a,a+Vector2(r(90,690),r(-170,-5)),r(.3,4),fade("fffbe1",r(.025,.15)),r(-6,13))
	for i in 20:
		cloud(Vector2(r(-620,2900),r(35,550)),r(.19,.95),r(.08,.38))
	glow(dawn,720,"ffbaa2",.88)
	glow(dawn,340,"ffdfa8",.8)
	glow(dawn,184,"ffffbc",1)
	dot(dawn,95,"ffffdc")
	ring(dawn,105,"fffac584",1.4)
	ring(dawn,124,"fffac53a")
	cloud(Vector2(608,316),1.17,.92)
	cloud(Vector2(-230,545),1.5,.9)
	cloud(Vector2(2050,434),1.45,.97)
	cloud(Vector2(1130,588),.91,.93)
	cloud(Vector2(2580,235),.97,.72)
	for i in 54:
		var a=Vector2(r(1240,2250),r(436,660))
		slash(a,a+Vector2(r(34,324),r(-24,0)),r(.6,3.6),fade("fffbd3",r(.28,.82)))
	for i in 34:
		var a=Vector2(r(1660,2390),0)
		a.y=335+sin(a.x/195.)*79+r(-50,50)
		var k=r(2,11)
		var c=pick(["577187","f9fae3","f9fae3"])
		slash(a,a+Vector2(-k,-k*r(.1,.83)),k*.12,c,k*.2)
		slash(a,a+Vector2(k*1.35,-k*r(.1,.98)),k*.155,c,-k*.18)

func cloud(a,k,o):
	var body=mix("aaacc4","ffc4c4",.38+o*.32)
	var shade=mix("6c9ba8","ffc2c0",a.y/700.)
	for j in 22:
		var x=r(0,720)
		var q=a+Vector2(x,-pow(sin(x/720.*PI),2)*r(0,105)-x*.18)*k
		var h=r(19,54)*k
		oval(q-Vector2(1,h*.18),h*1.65,h*1.08,fade("fffddd",o))
		oval(q,h*1.65,h,fade(body,o))
		slash(q-Vector2(h*3,-h*.63),q+Vector2(h*3,h*.45),h*.4,fade(shade,o*.53))
	for j in 45:
		var q=a+Vector2(r(0,750),r(-18,60))*k
		q.y-=(q.x-a.x)*.18
		slash(q-Vector2(r(40,174),-10)*k,q+Vector2(r(33,230),-25)*k,k*r(1,16),fade(pick([shade,"ffe1cc",body]),o*r(.14,.65)))

func hill(j,x):
	match j:
		0:return 606-118*cos((x-560)/355.)-41*sin(x/129.)
		1:return 653+80*sin((x+130)/258.)-44*sin(x/142.)
		2:return 735+92*sin((x-340)/226.)+63*sin(x/438.)
		3:return 884-115*sin(x/349.)+48*sin(x/154.)
		4:return 1037+132*sin(x/270.)+61*sin(x/159.)
		5:return 1220+145*sin((x+210)/288.)+47*sin(x/155.)
		6:return 1400-90*sin(x/243.)-55*sin(x/135.)
	return 1550+85*cos(x/259.)+36*sin(x/99.)

func distance_land(depth):
	var top=["ffd1b8","ffe9cd","ffcdbe","ffe49f","ffb6ac","ffd9c3","ffa09a","ff97a3"]
	var mid=["c79bbc","c4aabc","b67e9a","747692","569b96","36888c","2c7777","13505e"]
	var low=["ffd0c8","fcd7c0","ffbaa3","fec6af","e1c7b1","b4c4ab","83bcad","327877"]
	rng.seed=5321+depth
	for j in [depth]:
		if j==1:
			for i in 15:
				var x=r(-60,3000)
				mill(x,hill(j,x)+6,r(.10,.36),"b69790",.74)
		if j==4:
			mill(1234,hill(j,1234)+71,.87,"546077",.35)
		if j==6:
			for x in [774,1660,1840,2270]:
				mill(x,hill(j,x)+36,r(.38,.68),"487687",.47)
		orchard(j,mid[j],low[j],top[j])
		for i in 245:
			var x=r(-80,3050)
			var a=Vector2(x,hill(j,x)+8)
			var h=r(12,92)*(.3+.13*j)
			if sin(x/65.+j)>.18:
				beam(a,a+Vector2(-h*.23,-h),h*.11,mix(mid[j],low[j],r(.05,.5)))
		var contour=PackedVector2Array()
		var noise=[]
		for i in 154:
			var x=i*20-40
			contour.append(Vector2(x,hill(j,x)+r(-1,2)))
			noise.append(50+sin(x/79.)*20+cos(x/37.)*6)
		var ground=contour.duplicate()
		ground.append(Vector2(3020,2450))
		ground.append(Vector2(-40,2450))
		p(ground,low[j])
		for i in 153:
			var a=contour[i]
			var b=contour[i+1]
			var qa=a+Vector2(0,noise[i]*.81+24)
			var qb=b+Vector2(0,noise[i+1]*.81+24)
			var lit=mix(top[j],mid[j],.51)
			var shade=co(mid[j])
			draw_polygon([a,b,qb,qa],[lit,lit,shade,shade])
			draw_polygon([qa,qb,qb+Vector2(0,234),qa+Vector2(0,234)],[shade,shade,co(low[j]),co(low[j])])
		var ribbon=contour.slice(0,154)
		for i in range(153,-1,-1):
			ribbon.append(contour[i]+Vector2(0,noise[i]*.16))
		p(ribbon,mix(top[j],mid[j],.1))
		for i in range(520+j*120):
			var x=r(-86,3040)
			var h=pow(r(0,1),2)*179
			var a=Vector2(x,hill(j,x)+h)
			var dx=r(6,81)
			var b=Vector2(x+dx,hill(j,x+dx)+h-r(-4,7))
			var c=top[j] if h<14 or chance(.09) else pick([mid[j],low[j],"185861"])
			slash(a,b,r(.4,3.8),fade(c,r(.08,.68)),r(-1,3))
		for i in 600:
			var x=r(-20,3000)
			var a=Vector2(x,hill(j,x)+r(0,12))
			var h=r(2,14)
			beam(a,a+Vector2(-h,-h*.75),r(.6,2.7),fade(top[j],.71))
		for i in 51:
			var x=60*i
			var v=Vector2(x,hill(j,x))
			glow(v,149,top[j],.19+.116*cos(i*.73+j))
			glow(v,42,top[j],.33)
		for i in 4:
			var a=Vector2(r(0,2950),0)
			a.y=hill(j,a.x)-15
			glow(a,r(120,293),"ffc6ab",.27)

func mill(x,y,k,ink,haze):
	var angle=r(.12,1.3)
	var fog="ffd5bf"
	var dark=mix(ink,fog,haze)
	var sun=mix("d06a67",fog,haze)
	var cloth=mix("fff5d5",fog,haze)
	var pale=mix("a88879",fog,haze)
	if layer!=3:
		place(x,y,0,k)
		p([Vector2(-51,0),Vector2(-18,-246),Vector2(18,-246),Vector2(46,0)],dark)
		p([Vector2(0,-246),Vector2(18,-246),Vector2(46,0),Vector2(9,0)],pale)
		p([Vector2(13,-246),Vector2(18,-246),Vector2(46,0),Vector2(36,0)],cloth)
		for i in 6:
			var h=-20-i*37
			var w=44-i*5
			box(-w,h,w*2,5,dark)
			box(-5,h-25,6,15,sun)
			box(17-i*1.5,h-25,4,15,dark)
		for h in [-164,-74]:
			box(-56,h,112,6,dark)
			line([Vector2(-52,h),Vector2(-21,h+32),Vector2(20,h+32),Vector2(52,h)],dark,3)
			l(Vector2(-56,h-15),Vector2(56,h-15),dark,2)
			for i in 12: box(-56+i*10,h-15,2,16,dark)
		p([Vector2(-40,-232),Vector2(0,-299),Vector2(40,-232)],dark)
		p([Vector2(10,-232),Vector2(0,-299),Vector2(40,-232)],sun)
		box(-1,-330,2,55,dark)
		line([Vector2(0,-325),Vector2(-21,-330),Vector2(-41,-327),Vector2(-78,-349)],sun,4)
		if haze<.7:
			masonry(dark,pale,sun,cloth)
		if layer==1 and haze<.7:
			reset()
			return
	else:
		angle=0
	for i in 4:
		if layer==3: place(0,0,i*PI/2+angle)
		else: place(x,y-249*k,i*PI/2+angle,k)
		l(Vector2.ZERO,Vector2(0,-172),dark,4)
		p([Vector2(2,-38),Vector2(16,-46),Vector2(44,-169),Vector2(2,-166)],cloth)
		p([Vector2(9,-56),Vector2(14,-58),Vector2(37,-149),Vector2(31,-149)],sun)
		p([Vector2(0,-140),Vector2(41,-152),Vector2(44,-169),Vector2(0,-166)],sun)
		for h in range(46,170,20):
			l(Vector2(0,-h),Vector2(10+h*.22,-h-4),pale,1)
		l(Vector2(45,-170),Vector2(9,-15),dark,1)
		l(Vector2(0,-170),Vector2(50,-170),dark,2)
		if layer==3:
			p([Vector2(3,-132),Vector2(4,-64),Vector2(28,-133)],fade(pale,.26))
			p([Vector2(8,-147),Vector2(38,-155),Vector2(39,-160),Vector2(8,-153)],cloth)
			l(Vector2(-2,-160),Vector2(-2,-27),cloth,1)
			l(Vector2(0,-169),Vector2(75,0),fade(dark,.6),.8)
			for n in [29,63,107,159]:
				l(Vector2(-3,-n),Vector2(5,-n-1),sun,2.5)
			for n in 18:
				var a=Vector2(r(4,25),r(-146,-108))
				slash(a,a+Vector2(-r(0,4),r(3,14)),r(.4,2),fade(sun,.3))
	dot(Vector2.ZERO,19,dark)
	dot(Vector2.ZERO,12,sun)
	dot(Vector2.ZERO,5,cloth)
	reset()

const DEEP="14172c"
const ROCK="282642"
const TIDE="134050"
const WET="176369"
const GOLD="e58e54"
const EDGE="ffefab"
const ROSE="e76176"
const LIGHT="fff7d6"

func workings():
	for a in [Vector2(1090,573),Vector2(1250,573),Vector2(2209,719),Vector2(2400,719),Vector2(1647,1032),Vector2(1450,1310),Vector2(1998,1014)]:
		var h=1630-a.y
		var c="38506554"
		l(a,a+Vector2(-48,h),c,8)
		l(a+Vector2(16,0),a+Vector2(38,h),c,6)
		for i in range(0,int(h),72):
			var b=a+Vector2(-48*i/h,i)
			var w=16+86*i/h
			l(b,b+Vector2(w,60),c,3)
			l(b+Vector2(-4,60),b+Vector2(w,0),c,3)
			l(b,b+Vector2(w,0),c,3)
	for pair in [[Vector2(132,570),Vector2(382,739)],[Vector2(382,705),Vector2(1044,356)],[Vector2(1460,413),Vector2(2400,652)],[Vector2(2388,620),Vector2(2810,548)],[Vector2(1050,370),Vector2(1140,572)],[Vector2(1450,443),Vector2(1208,572)],[Vector2(1612,1038),Vector2(2120,1035)]]:
		var a=pair[0]
		var b=pair[1]
		var last=a
		for i in range(1,51):
			var k=i/50.
			var v=a.lerp(b,k)+Vector2(0,a.distance_to(b)*.13*sin(PI*k))
			l(last,v,"42334ac7",1.45)
			if i%5==0:
				var q=v+Vector2(-r(10,28),r(14,42))
				beam(v,q,4,pick([ROSE,EDGE,"337e78"]))
				l(q,v,fade(LIGHT,.48),.75)
			last=v
	for x in [865,1003]:
		for d in [-4,4]:
			box(x+d-1,286,1.5,1148,"463a5480")
		line([Vector2(x,290),Vector2(1051,180)],"45375399",2)
		wheel(Vector2(x,290),19)
	for a in [Vector2(382,770),Vector2(2388,676)]:
		place(a.x,a.y)
		var d=-1 if a.x<500 else 1
		line([Vector2(0,18),Vector2(0,-82),Vector2(72*d,-93),Vector2(100*d,-65)],DEEP,10)
		line([Vector2(-3,15),Vector2(-3,-85),Vector2(72*d,-96),Vector2(100*d,-68)],GOLD,2.5)
		l(Vector2(0,-23),Vector2(52*d,-87),DEEP,8)
		l(Vector2(0,-22),Vector2(52*d,-86),WET,4)
		for j in range(1,4):
			var x=(53+12*j)*d
			var h=34+j*13
			l(Vector2(x,-83),Vector2(x,-83+h),DEEP,1.5)
			l(Vector2(x,-83+h),Vector2(x,-51+h),DEEP,6)
			l(Vector2(x,-83+h),Vector2(x,-52+h),GOLD,3)
		wheel(Vector2(0,-84),12)
		reset()
	for a in [Vector2(1050,137),Vector2(1447,56)]:
		l(a,a+Vector2(0,-168),DEEP,4)
		l(a+Vector2(-64,-92),a+Vector2(48,-92),DEEP,7)

func wheel(a,d):
	dot(a,d,DEEP)
	ring(a,d*.9,GOLD,2.)
	ring(a,d*.72,WET,2.5)
	draw_arc(a,d*.89,3.44,5.25,15,co(EDGE),1.35,true)
	if d>12:
		for j in 12:
			var tip=a+Vector2.from_angle(j*PI/6.)*d*.92
			dot(tip,1,EDGE)
	for i in 8:
		l(a,a+Vector2.from_angle(i*PI/4)*d*.72,"815355",2)
	dot(a,d*.39,GOLD)
	dot(a,d*.24,DEEP)
	dot(a-Vector2(2,2),d*.11,LIGHT)

func terrain():
	for j in len(g.poly):
		var pts=PackedVector2Array()
		for a in g.poly[j]: pts.append(pt(a))
		if j in [2,3,4,5]:
			p(pts,DEEP)
			var bounds=Rect2(pts[0],Vector2.ZERO)
			for a in pts: bounds=bounds.expand(a)
			for i in int(bounds.get_area()/420):
				var a=bounds.position+Vector2(r(0,bounds.size.x),r(0,bounds.size.y))
				var d=r(9,44)
				var q=a+Vector2(d*.39,-d)
				if Geometry2D.is_point_in_polygon(a,pts) and Geometry2D.is_point_in_polygon(q,pts) and Geometry2D.is_point_in_polygon(q+Vector2(-d*.33,0),pts):
					beam(q,a+Vector2(-4,6),d*.28,pick([ROCK,"1c233a","1b1931","162337"]))
			for i in len(pts):
				var a=pts[i]
				var b=pts[(i+1)%pts.size()]
				if a.x==b.x and a.x>0 and a.x<2950:
					var dir=sign(b.y-a.y)
					l(a,b,WET,2.5)
					for k in int(abs(a.y-b.y)/5):
						var q=a.lerp(b,r(0,1))
						beam(q,q+Vector2(-dir*r(4,23),r(-21,4)),r(1,6),pick([WET,TIDE,ROCK]))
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
				for i in range(0,293,47):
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
	for a in g.oneway:
		plank(Vector2(a[0],a[1]),a[2])
	plank(Vector2(1036,572),256)
	for a in [Vector2(1045,572),Vector2(1276,572),Vector2(182,940),Vector2(2575,1050),Vector2(1468,526),Vector2(1980,1004),Vector2(2180,716),Vector2(2460,716),Vector2(1114,1308),Vector2(1310,1308)]:
		tuft(a,38,1.25)
	for a in [Vector2(1034,376),Vector2(1430,446),Vector2(1460,1060),Vector2(2262,752),Vector2(2303,752),Vector2(1220,1338),Vector2(1484,1338),Vector2(2102,1040),Vector2(142,575),Vector2(2855,550)]:
		vine(a)
	for a in [Vector2(1088,1656),Vector2(717,1656),Vector2(2718,1260),Vector2(308,1554),Vector2(2934,859),Vector2(2320,1262),Vector2(62,780)]:
		tuft(a,96,2.3)
	for a in [Vector2(879,1675),Vector2(919,1675),Vector2(959,1675),Vector2(1222,116),Vector2(1262,116)]:
		line([a-Vector2(8,5),a+Vector2(0,2),a+Vector2(8,-5)],LIGHT,2)

func garden(a,b):
	var w=int(b.x-a.x)
	for i in range(w):
		var q=a+Vector2(i,0)
		var h=r(20,56)+sin(i*.042)*11
		beam(q,q+Vector2(-r(1,11),h),r(2,8),pick([TIDE,TIDE,ROCK,WET]))
		beam(q,q+Vector2(-r(1,9),h*.5),r(2,7),pick(["247165","337d67","18505a"]))
	for i in range(0,w,37):
		var q=a+Vector2(i,0)
		tuft(q,38,r(.29,1.17))
		if chance(.2): vine(q)
	l(a,b,"f69582",6)
	l(a,b,"fff4be",2.8)
	for i in w:
		var q=a+Vector2(i,0)
		beam(q+Vector2(0,r(-3,5)),q+Vector2(-r(0,9),r(5,14)),r(.8,2.4),pick(["ff8279","b35569","ffbc84","ffe89c"]))

func tuft(a,w,scale):
	for i in range(int(w*1.6)):
		var q=a+Vector2(r(-.5,.5)*w,1)
		var k=r(.18,1.18)*scale
		var end=q+Vector2(r(-28,6),-r(12,38))*k
		var c=pick([DEEP,TIDE,TIDE,WET,"458b68","e76679","c74d69"])
		slash(q+Vector2(0,3),end,r(1.2,4.4)*k,c,-3*k)
		if chance(.18):
			var tip=end+Vector2(-12,-6)*k
			slash(end,tip,r(1.,3.)*k,pick([ROSE,"ff997c","ffded0",EDGE]),-k)
			if chance(.48):
				dot(tip,k,LIGHT)
				glow(tip,k*14,"ffbf7b",.58)
	for i in int(w*.35):
		var q=a+Vector2(r(-.5,.5)*w,-r(3,17)*scale)
		dot(q,r(.5,2.25)*scale,pick([ROSE,"ffc093",LIGHT]))

func vine(a):
	for i in 7:
		var q=a+Vector2(r(-16,16),2)
		var h=r(20,88)
		for j in int(h*.24):
			var b=q+Vector2(-r(-1,2),4)
			l(q,b,TIDE,1.25)
			slash(q,b+Vector2(pick([-8,7]),r(0,7)),r(1.2,3.6),pick([WET,TIDE,"327864"]))
			q=b
		dot(q,2,pick([ROSE,EDGE]))

func plank(a,w):
	place(a.x,a.y)
	p([Vector2(0,0),Vector2(w,0),Vector2(w-11,13),Vector2(11,13)],DEEP)
	box(0,0,w,4,EDGE)
	box(5,4,w-10,3,GOLD)
	for i in range(18,int(w-8),25):
		box(i,1,3,9,"854548")
		l(Vector2(i+2,1),Vector2(i+2,6),DEEP,1.25)
		dot(Vector2(i+1,5),1.2,LIGHT)
		if i<w-23:
			slash(Vector2(i+4,5),Vector2(i+17,4),1.1,"ba644b")
			l(Vector2(i+5,9),Vector2(i+13,9),WET,1.5)
	for x in [10,w-10]:
		box(x-4,-2,9,15,DEEP)
		box(x-3,1,7,9,WET)
		dot(Vector2(x,5),2,LIGHT)
	reset()

func trestle(a,w):
	place(a.x,a.y)
	for i in range(0,int(w-10),25):
		l(Vector2(i,6),Vector2(i+13,22),WET,5)
		l(Vector2(i+13,22),Vector2(i+22,7),TIDE,5)
	box(0,24,w,4,WET)
	box(0,2,w,7,TIDE)
	box(0,0,w,3,EDGE)
	for i in range(4,int(w),42):
		box(i,0,5,27,DEEP)
		dot(Vector2(i+2,4),2,GOLD)
		dot(Vector2(i+2,24),1.45,GOLD)
		if i<w-42:
			slash(Vector2(i+5,24),Vector2(i+36,24),1.4,"70c398")
			slash(Vector2(i+5,5),Vector2(i+36,5),1.4,"d68159")
			for j in 5:
				var q=Vector2(i+r(7,33),r(7,20))
				slash(q,q+Vector2(-4,3),1.2,fade(WET,.45))
	reset()

func breeze():
	for i in 650:
		var a=Vector2(fposmod(r(0,3190)-r(26,72)*t,3190)-120,r(0,1700)+sin(i*2+t*2)*9)
		var d=r(.7,3.3)
		var tint=fade(pick([LIGHT,"ffa7a1","fff4b2"]),r(.35,.97))
		if not view.grow(24).has_point(a): continue
		slash(a,a+Vector2(-d*2,d*sin(i+t*5)),d*.53,tint)
		if i%5==1:glow(a,24,"ffeda3",.6)
	for i in 28:
		var a=Vector2(fposmod(i*311-t*83,3580)-330,r(60,1560))
		if not view.intersects(Rect2(a-Vector2(0,60),Vector2(320,125))): continue
		for j in 3:
			var last=a+Vector2(0,j*6)
			for k in 23:
				var q=a+Vector2(k*13,j*6+sin(k*.19)*19-k*.82)
				l(last,q,fade(LIGHT,sin(k*PI/23.)*(.24-j*.07)),1.1)
				last=q
	for i in range(g.poly.size()):
		var poly=g.poly[i]
		for j in poly.size():
			var a=pt(poly[j])
			var b=pt(poly[(j+1)%poly.size()])
			if b.x>a.x+70 and a.y==b.y and a.y>700:
				for k in range(6,int(b.x-a.x),6):
					var q=a+Vector2(k,1)
					if not view.grow(45).has_point(q): continue
					rng.seed=roundi(q.x*2301+q.y*7)
					var wind=gust(q)
					var h=r(4,17)
					var v=q+Vector2(-h*(1.15+.49*wind),-h)
					slash(q,v,r(.6,1.6),pick([ROSE,WET,TIDE,"ea746c"]))
					if chance(.62):slash(v,v+Vector2(-6,-2+wind),r(.6,2.),pick([LIGHT,"ffb28a","ff9293"]))

func machines():
	var deck=s.deck
	for side in ["L","R"]:
		var info=s[side]
		var a=pt(g[side].bell)
		var d=1 if side=="L" else -1
		place(a.x,a.y-84,(-.035*sin(t*2)+sin(info.age*11)*.54*exp(-info.age*2) if info.state else .042*sin(t*2))*d)
		var c="72ffed" if info.state else "ffb553"
		glow(Vector2(0,77),91,c,.8)
		line([Vector2(0,0),Vector2(0,84)],DEEP,6)
		line([Vector2(0,0),Vector2(0,84)],GOLD,3)
		oval(Vector2(0,64),35,9,DEEP)
		ring(Vector2(0,16),9,DEEP,8)
		ring(Vector2(0,16),9,GOLD,4)
		var pts=[Vector2(-34,65),Vector2(-24,55),Vector2(-19,30),Vector2(-10,21),Vector2(10,21),Vector2(19,30),Vector2(24,55),Vector2(34,65),Vector2(0,68)]
		p(pts,"954154")
		line(pts+[pts[0]],DEEP,4)
		p([Vector2(-30,62),Vector2(-22,55),Vector2(-18,31),Vector2(-8,23),Vector2(8,23),Vector2(11,32),Vector2(10,55),Vector2(17,62)],GOLD)
		p([Vector2(-19,54),Vector2(-15,33),Vector2(-4,23),Vector2(-6,53)],c)
		slash(Vector2(-18,56),Vector2(-9,26),3,LIGHT)
		line([Vector2(-20,34),Vector2(0,31),Vector2(19,34)],DEEP,2)
		line([Vector2(-24,54),Vector2(0,52),Vector2(24,54)],DEEP,3)
		line([Vector2(-29,60),Vector2(0,58),Vector2(29,60)],EDGE,3)
		line([Vector2(-32,65),Vector2(0,63),Vector2(32,65)],c,2)
		for i in [-1,0,1]:
			var q=Vector2(i*12,43)
			slash(q-Vector2(0,9),q+Vector2(0,9),5,DEEP)
			dot(q,2,c)
		for x in [-22,22]:
			var start=Vector2(x,54)
			l(start,start-Vector2(x*.21,22),DEEP,2)
			l(start+Vector2(1,0),start-Vector2(x*.21-1,22),EDGE,.9)
		for j in 13:
			dot(Vector2(-24+j*4,56+abs(j-6)*.32),1,LIGHT)
		slash(Vector2(-8,29),Vector2(7,26),1.6,LIGHT)
		dot(Vector2(0,84),12,DEEP)
		dot(Vector2(0,84),8,c)
		dot(Vector2(-2,82),4,LIGHT)
		glow(Vector2(-12,38),32,EDGE,.42)
		glow(Vector2(0,84),32,c,.49)
		if not info.state:
			ring(Vector2(0,84),15+sin(t*4)*2,LIGHT,1.5)
			for i in 2:
				var q=Vector2(d*(22+i*8+sin(t*4)*3),84)
				line([q+Vector2(5*d,-5),q,q+Vector2(5*d,5)],DEEP,4)
				line([q+Vector2(5*d,-5),q,q+Vector2(5*d,5)],LIGHT,2)
		reset()
		if info.state==1:
			glow(info.wave,110,"59ffe6",1.0)
			for i in 3:
				ring(info.wave,13+fposmod(info.age*72+i*16,49),LIGHT,1.6)
			dot(info.wave,11,LIGHT)
		var dock=g[side].dock
		var base=pt(dock)+Vector2(44-44*d,0)
		place(base.x,base.y,d*(1.-info.hoist)*1.35)
		var delta=Vector2(88*d,0)
		l(Vector2.ZERO,delta,DEEP,9)
		l(Vector2.ZERO,delta,"67ffee" if info.state==2 else WET,3)
		for j in 6:
			box(j*14*d if d==1 else -(j+1)*14,0,12,9,TIDE)
		reset()
		if info.state==2: plank(pt(dock),88)
		wheel(base,9)
		var q=deck.position+Vector2(13 if d==1 else 147,8)
		if info.state==2:
			for j in 3:
				var u=fposmod(t*.75+j/3.,1.)
				var e=q+Vector2(-1,-u*135.)
				glow(e,20,"91ffe3",.55*sin(u*PI))
				slash(e,e+Vector2.DOWN*15,1.5,fade(LIGHT,sin(u*PI)))
		wheel(q,13)
		dot(q,6,"52fce2" if info.state==2 else ROSE)
		if info.state!=2:
			for i in 6:
				var v=q.lerp(base,(i+.5)/6.)
				ring(v,6,DEEP,3)
				ring(v,6,GOLD)
	var bridgecolor="ff533d" if s.bridge else EDGE
	for i in 2:
		place(1728+i*216,1004,(PI*.5-.07)*(1-2*i) if s.bridge==3 else 0)
		for j in 6:
			var x=j*18 if i==0 else -(j+1)*18
			box(x,0,17,21,DEEP)
			box(x,0,17,4,bridgecolor)
			box(x+2,6,12,8,WET)
		wheel(Vector2.ZERO,11)
		reset()
	if s.shortcut: plank(Vector2(1944,1237),308)
	else:
		for x in [1944,2252]: wheel(Vector2(x,1241),10)
	for x in [119,134,149]:
		box(x-4,575,9,28 if s.latch else 193,DEEP)
		box(x-2,575,3,28 if s.latch else 193,GOLD)
	if not s.latch:
		wheel(Vector2(134,666),25)
		ring(Vector2(134,666),14,LIGHT,3)
	plank(deck.position,160)
	var a=deck.position
	line([a+Vector2(14,12),a+Vector2(46,40),a+Vector2(116,40),a+Vector2(146,12)],DEEP,8)
	line([a+Vector2(14,11),a+Vector2(46,39),a+Vector2(116,39),a+Vector2(146,11)],GOLD,2)
	feather_lift(a+Vector2(80,0))

func creatures():
	var a=Vector2(1159,572)
	var fall=s.phase=="joining"
	var u=min(1.,s.age/1.4) if fall else (1. if s.saved else 0.)
	var chick=(s.deck.position+Vector2(44,-2)).lerp(a+Vector2(3,-11),u)+Vector2(0,-sin(u*PI)*105)
	for side in [-1,1]: frond(a+Vector2(side*23,-9),side,DEEP,"62a994")
	oval(a+Vector2(0,4),54,15,DEEP)
	for i in 48:
		var q=a+Vector2(r(-57,57),r(-12,14))
		slash(q,q+Vector2(r(-47,47),r(-10,15)),r(2,4),pick([DEEP,GOLD,TIDE,"863f41"]),3)
	bird(a+Vector2(35,-10),1.13,-1,false)
	bird(chick,.61,1,fall)
	for i in 5:
		var q=a+Vector2(0,i*4-5)
		var arc=[q+Vector2(-49+i*4,-6),q+Vector2(-21,0),q+Vector2(21,0),q+Vector2(49-i*4,-6)]
		line(arc,DEEP,5)
		line(arc,[GOLD,EDGE,"905049",GOLD,"732b44"][i],2)
		for j in 9:
			l(q+Vector2(j*8-31,-3),q+Vector2(j*8-33,2),DEEP,1)
	for i in 17:
		var q=a+Vector2(r(-44,44),r(-7,1))
		slash(q,q+Vector2(r(-34,34),r(-4,7)),r(1,3),pick([DEEP,GOLD,EDGE]),3)
	var bug=s.bug
	place(bug.x,bug.y)
	if s.bug_state==1: glow(Vector2(0,-19),54,"ff281d",.85)
	for i in range(-2,3):
		var q=Vector2(i*7,-8)
		line([q,q+Vector2(i*2,-1),q+Vector2(i*1.8,7-(3*sin(t*27+i*3) if s.bug_state>=2 else 0))],DEEP,4)
	oval(Vector2(0,-19),22,16,DEEP)
	oval(Vector2(0,-26),22,15,DEEP)
	oval(Vector2(0,-27),20,13,"a83e42")
	oval(Vector2(-2,-30),17,9,"ffaa34" if s.bug_state==0 else "ff591d")
	oval(Vector2(-7,-34),8,3,EDGE)
	for x in [-11,1,12]:
		dot(Vector2(x,-26),3,DEEP)
		dot(Vector2(x,-26),1,ROSE)
	l(Vector2(-23,-21),Vector2(23,-21),DEEP,5)
	l(Vector2(-23,-22),Vector2(23,-22),GOLD,2)
	for x in [-13,-6]:
		oval(Vector2(x,-15),2,3,EDGE)
	reset()
	hero()

func bird(a,k,d,fly):
	draw_set_transform(a,0,Vector2(d,1)*k)
	var y=sin(t*3)*1.4
	for i in 3:
		beam(Vector2(-7,-6),Vector2(-36-i*7,-8-i*6),5,DEEP)
		beam(Vector2(-7,-6),Vector2(-33-i*7,-8-i*6),3,"66aab0")
	oval(Vector2(0,-12),22,16,DEEP)
	oval(Vector2(1,-13),20,14,LIGHT)
	beam(Vector2(12,-29+y),Vector2(40,-24+y),7,DEEP)
	beam(Vector2(15,-29+y),Vector2(36,-24+y),5,GOLD)
	dot(Vector2(10,-28+y),14,DEEP)
	dot(Vector2(10,-28+y),12,LIGHT)
	var blink=fposmod(t+(1.5 if d<0 else 0),3.9)<.18
	if blink:
		draw_arc(Vector2(15,-30+y),3,0,PI,6,co(DEEP),1.8,true)
	else:
		dot(Vector2(15,-29+y),3.5,DEEP)
		dot(Vector2(16,-30+y),1,LIGHT)
	slash(Vector2(6,-33+y),Vector2(-19,-46+sin(t*4)*4),3,DEEP)
	slash(Vector2(6,-33+y),Vector2(-16,-45+sin(t*4)*4),2,"72b7a1")
	slash(Vector2(6,-34+y),Vector2(-15,-52),4,ROSE)
	dot(Vector2(13,-23+y),2.5,ROSE)
	for i in 3:
		var b=Vector2(-26+3*i,-19+6*i+(-19+20*sin(t*23) if fly else 0))
		slash(Vector2(11,-12),b,8,DEEP)
		slash(Vector2(7,-12),b+Vector2(2,1),5,["338997","7ac3b2","389292"][i])
		slash(Vector2(6,-12),b+Vector2(4,1),1,EDGE)
	reset()

func hero():
	var h=s.hero
	var d=s.face
	var run=clamp(abs(s.velocity.x)/150.,0.,1.)
	var step=sin(t*20)*run if s.floor else 0.7
	var bob=abs(step)*1.8 if s.floor else 0.
	if s.floor:
		oval(h+Vector2(1,17),16,3,"10122287")
	glow(h,72,"ffb866",.52)
	draw_set_transform(h,0,Vector2(d,1))
	for i in [-1,1]:
		var foot=Vector2(i*4+i*step*5,16-max(0.,i*step*4))
		l(Vector2(i*3,5),foot,DEEP,5)
		l(foot-Vector2(1,0),foot+Vector2(3,0),DEEP,4)
		l(foot-Vector2(1,1),foot+Vector2(2,-1),GOLD,1.8)
	for i in 2:
		var last=Vector2(-5,1-bob)
		for j in range(1,19):
			var q=Vector2(-5-j*(1.55+.75*run),1-bob+sin(t*6+j*.38+i*.8)*j*.26+(i-.5)*j*.43-j*clamp(s.velocity.y/340.,-.65,.76))
			l(last,q,"762243",6-j*.24)
			l(last,q,"ff515e" if i else "ffba44",4.6-j*.21)
			last=q
	var y=-bob-.58*sin(t*5.)
	var cloak=[Vector2(-6,y),Vector2(6,y),Vector2(10,y+10),Vector2(2,y+8),Vector2(-11,y+11)]
	p(cloak,"672454")
	line(cloak+[cloak[0]],DEEP,3)
	slash(Vector2(-1,y-1),Vector2(-5,y+10),5,"e63b63")
	oval(Vector2(0,y-6),13,12,DEEP)
	oval(Vector2(0,y-6),11,10,LIGHT)
	for i in [-1,1]:
		var b=Vector2(i*10-4,y-22+sin(t*4+i)*2)
		slash(Vector2(0,y-6),b,5.5,DEEP)
		slash(Vector2(0,y-6),b+Vector2(0,2),4,LIGHT)
		slash(Vector2(0,y-8),b+Vector2(0,4),1.5,"ff9f84")
	oval(Vector2(3,y-5),8,7,DEEP)
	for x in [1,7]:
		oval(Vector2(x,y-5),1.45,3.1,"fffbb7")
	l(Vector2(-8,y+2),Vector2(8,y+2),DEEP,6)
	l(Vector2(-8,y+2),Vector2(7,y+2),"fc3650",4)
	dot(Vector2(-4,y+2),2.3,EDGE)
	dot(Vector2(8,y+6),3.8,DEEP)
	dot(Vector2(8,y+6),2.2,LIGHT)
	reset()

func masonry(dark,pale,sun,cloth):
	for i in 130:
		var y=r(-214,-14)
		var w=43+y*.12
		var x=r(-w,w-7)
		box(x,y,r(2,9),r(1,4),fade(pick([dark,cloth,sun]),r(.07,.2)))
	for y in [-164,-74]:
		l(Vector2(-55,y),Vector2(56,y),cloth,1)
		for x in [-49,-39,41,51]:
			dot(Vector2(x,y-16),1.65,cloth)
	for y in range(-206,-12,37):
		box(-5,y-18,2,9,cloth)
	for x in [-25,-17,17,25]:
		beam(Vector2(x,-233),Vector2(0,-293),1.5,sun)
	for i in 5:
		var w=7+i*6
		l(Vector2(-w,-288+12*i),Vector2(w,-288+12*i),pale,2)
	dot(Vector2(0,-333),4,cloth)
	glow(Vector2(0,-333),30,cloth,.6)
	glow(Vector2(24,-180),63,cloth,.46)

func orchard(j,mid,low,top):
	var sites=[[340,860,1210,2080],[455,1020,2180],[515,1470,2000,2630],[120,625,1150,2150,2642],[815,1286,1890,2700],[462,1490,2200],[720,1260,1820,2620],[424,712,1305,2000]]
	var dark=mix(mid,"253154",.23)
	var dawn=mix(top,low,.55)
	for x0 in sites[j]:
		var k=.55+.072*j
		if j in [1,2,4,5]:
			for i in 5:
				var x=x0+i*51
				var y=hill(j,x)+29
				place(x,y,0,k*r(.55,1.4))
				var shade=mix(mid,low,.3)
				box(-22,-45,44,56,shade)
				box(3,-44,19,56,dawn)
				p([Vector2(-32,-42),Vector2(-8,-74),Vector2(29,-42)],mid)
				p([Vector2(-8,-74),Vector2(29,-42),Vector2(7,-42)],mix(top,mid,.5))
				box(9,-71,5,24,mid)
				for h in [-36,-25,-14]:
					for w in [-13,-5,13]: box(w,h,4,6,top if w<0 else mid)
				reset()
		for i in 5:
			var x=x0+r(-108,145)
			var h=r(32,87)*k
			var root=Vector2(x,hill(j,x)+9)
			var peak=root-Vector2(.27,1)*h
			var c=mix(dark,low,r(.27,.53))
			slash(root,peak,h*r(.058,.132),c,h*.04)
			for u in 21:
				var f=r(.17,.99)
				var q=root.lerp(peak,f)
				q.x+=h*.08*r(-1,1)*sin(f*PI)
				slash(q,q-Vector2(r(-.07,.24),r(.04,.24))*h,h*r(.018,.086),mix(c,top,.2 if u>16 else .05),-2.)
			slash(peak,peak-Vector2(.15,.05)*h,1.1,dawn)
	for i in 12:
		var x0=r(100,2900)
		var h=r(15,53)
		for n in 11:
			var x=x0+r(-53,53)
			var a=Vector2(x,hill(j,x)+6)
			var b=a-Vector2(.38,1)*r(.3,1.3)*h
			l(a,b,fade(mid,.8),1.2)
			slash(b,b-Vector2(12,6),2,dawn,2)

func gust(q):
	return .56*sin(t*2.9+q.x*.031+q.y*.017)+.44*sin(t*1.7+q.x*.014+q.y*.022)

func posies():
	for clump in [[712,1656,1.12],[1094,1656,.97],[1526,1521,.55],[675,1308,.6],[298,1554,.95],[1275,572,.8],[1047,572,.6],[2455,716,.5],[2163,716,.7],[396,810,.35],[2346,1247,.82],[2740,852,.95],[164,768,.77],[1120,1308,.55],[2005,1004,.63]]:
		var origin=pt(clump)
		for poly in g.poly:
			for idx in poly.size():
				var p0=pt(poly[idx])
				var p1=pt(poly[(idx+1)%poly.size()])
				if p0.y==p1.y and origin.x>=p0.x and origin.x<=p1.x and abs(p0.y-origin.y)<34:
					origin.y=p0.y
		if not view.grow(148).has_point(origin): continue
		rng.seed=roundi(origin.x*811)
		for i in 6:
			var a=origin+Vector2(r(-29,24),0)
			var h=r(44,97)*clump[2]
			var drift=gust(a)
			var b=a+Vector2(r(-.66,.13)-drift*.14,-1+drift*.06)*h
			var m=a.lerp(b,.57)+Vector2(8+drift*3,-2)
			line([a,m,b],TIDE,2)
			l(m+Vector2.RIGHT,b+Vector2.RIGHT,EDGE,.8)
			for side in [-1,1]:
				var end=m+Vector2(13*side-11,-19)
				slash(m+Vector2(1,10),end,4,WET,3)
				slash(m+Vector2(1,10),end,1.1,"82baa4",3)
			place(b.x,b.y,-.6-drift*.31,r(.65,1.18)*clump[2])
			if i%2:
				for j in range(6):
					var q=Vector2(0,-j*4)
					var end=q+Vector2(-7 if j%2 else 6,-10)
					slash(q,end,3.8,"f78079" if j<3 else "ffca83",2)
					l(q,end,EDGE,.85)
				slash(Vector2.ZERO,Vector2(-2,-37),1,LIGHT)
			else:
				glow(Vector2.ZERO,38,"ffaf69",.49)
				for j in 5:
					var e=Vector2.from_angle(TAU*j/5.)
					var c=["fc826c","ffcf96","fff5c7","ffedaa","ff9682"][j]
					oval(e*6,6,5,c)
					slash(e*3,e*10,1.5,EDGE)
				dot(Vector2.ZERO,4,"ad3849")
				dot(Vector2(-1,-1),2,LIGHT)
				for j in 5: dot(Vector2.from_angle(TAU*j/5.)*4.3,.9,GOLD)
			reset()

func feather_lift(a):
	var engaged=s.phase!="bound"
	var c="7cf9dd" if engaged else "e99f60"
	for d in [-1,1]:
		for i in 3:
			var pos=a+Vector2(d*16,17+i*7)
			var tooth=a+Vector2(d*(59-8*i),13+i*9)
			slash(pos,tooth,6,DEEP,-d*2)
			slash(pos,tooth,3,WET,-d*2)
			slash(pos,tooth,1.3,c,-d*2)
		for j in 3:
			var pos=a+Vector2(d*(15+9*j),38)
			dot(pos,2.3,DEEP)
			dot(pos,1.3,EDGE)
	var centre=a+Vector2(0,24)
	oval(centre,24,23,DEEP)
	for i in 12:
		var e=Vector2.from_angle(i*TAU/12+t*.4)
		l(centre+e*19,centre+e*22,c,3)
	wheel(centre,19)
	if engaged:
		glow(centre,48,c,.67)
		ring(centre,11,c,1.6)
		dot(centre,7,LIGHT)
	if s.phase=="rising":
		for j in 18:
			var f=fposmod(j*.174+t*.95,1)
			var q=centre+Vector2(cos(j*4.)*(22+41*f),f*124)
			slash(q,q+Vector2(6,18),1.6,fade(c,sin(f*PI)))
			dot(q,2,fade(LIGHT,sin(f*PI)))

func frond(a,d,shade,shine):
	for i in range(5):
		var q=a+Vector2(d*i*6,i*2.5)
		var tip=a+Vector2(d*(42+i*5),5-i*7)
		slash(q,tip,5,shade,d*4)
		slash(q,tip,2,shine,d*4)
