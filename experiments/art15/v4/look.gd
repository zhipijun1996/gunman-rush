extends Node2D


var g:Dictionary
var s:Dictionary
var t:float
var layer=0
var scenery
var rng=RandomNumberGenerator.new()
var halo
var grain
var art={}

func load_art(path):
	var pixels = Image.load_from_file("res://art15/v4/"+path+".png")
	pixels.generate_mipmaps()
	return ImageTexture.create_from_image(pixels)

func sprite(key,source,target,tint=Color.WHITE):
	draw_texture_rect_region(art[key],target,source,tint)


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
		texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		for path in ["meadows", "basalt", "props/meadow", "props/mill", "crest"]:
			art[path]=load_art(path)
		scenery=get_script().new()
		scenery.art=art
		scenery.halo=halo
		scenery.layer=1
		scenery.g=g
		scenery.s=s
		scenery.show_behind_parent=true
		add_child(scenery)
		var im=Image.create(384,384,false,Image.FORMAT_RGBA8)
		rng.seed=760
		for y in 384:
			for x in 384:
				im.set_pixel(x,y,Color(1,0.93,0.69,r(0,0.041)) if chance(.54) else Color(0.11,.04,.2,r(.0,.046)))
		grain=ImageTexture.create_from_image(im)
	queue_redraw()

func _draw():
	if g.is_empty(): return
	if layer:
		rng.seed=3119
		draw_texture_rect(art.meadows,Rect2(-8,-5,2966,1710),false)
		for m in MILLS:
			mill(m,false)
		ring(Vector2(1878,466),96,"fffbcb70",1)
		ring(Vector2(1878,466),111,"fffbcb36",.7)
		glow(Vector2(1870,484),950,"ffcc94",.25)
		glow(Vector2(1870,484),370,"ffffe2",.48)
		for i in 12:
			var origin=Vector2(1840+i*8,410)
			var q=Vector2(120+i*230,1650)
			var z=Vector2(64+48*cos(i),0)
			draw_polygon([origin,origin+Vector2(14,0),q+z,q-z],[Color("ffefd324"),Color("ffefd31a"),Color("ffd28f00"),Color("ffdcab00")])
		# Keep the turquoise grass sea luminous behind dark mechanics.
		draw_polygon([Vector2(0,1000),Vector2(2950,1000),Vector2(2950,1700),Vector2(0,1700)],[Color("05243900"),Color("05243900"),Color("09294566"),Color("09294566")])
		workings()
		terrain()
		for q in [Vector2(170,760),Vector2(1350,553),Vector2(2774,830),Vector2(370,1530),Vector2(2296,1219),Vector2(1010,1610),Vector2(804,1290)]:
			glow(q,290,"ffb47e",.37)
			glow(q,66,"fff3bb",.56)
		return
	rng.seed=4096
	for m in MILLS:
		mill(m,true)
	sunlight()
	breeze()
	machines()
	creatures()
	draw_set_transform(Vector2.ZERO)
	for j in 5:
		for i in 8:
			draw_texture(grain,Vector2(i,j)*384)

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

# Each tower is grounded on a particular hill, with room around the hub for turning canvas.
const MILLS = [[336,444,.468,.79], [708,570,.263,.58], [2568,431,.473,.75], [2830,711,.172,.52], [1186,813,.275,.47], [1800,1170,.186,.45]]
func mill(m,blades):
	var k=m[2]
	var tint=Color(1,1,1,m[3])
	if not blades:
		place(m[0],m[1],0,k)
		var clear=fade(tint,0.)
		sprite("props/mill",Rect2(96,25,350,731),Rect2(-207,-250,350,731),tint)
		var uv=PackedVector2Array([Vector2(96,756),Vector2(446,756),Vector2(446,1003),Vector2(96,1003)])
		for i in 4: uv[i]/=Vector2(1536,1024)
		draw_polygon([Vector2(-207,481),Vector2(143,481),Vector2(143,728),Vector2(-207,728)],[tint,tint,clear,clear],uv,art["props/mill"])
		glow(Vector2(0,730),302,"ffd2ae",.72)
		glow(Vector2(112,390),238,"ffe7a7",.47)
		reset()
	else:
		place(m[0],m[1],m[0]*.12-t*(.12+.025/k)-.05*sin(t*1.3+m[0]),k*.86)
		sprite("props/mill",Rect2(504,10,976,976),Rect2(-488,-488,976,976),tint)
		glow(Vector2.ZERO,180,"ffcc8e",.3)
		reset()

func sunlight():
	for i in 11:
		var origin=Vector2(1880,461)
		var b=Vector2(240*i+sin(t*.45+i)*84,1700)
		var n=Vector2(60+32*sin(i),0)
		var a=origin.lerp(b,.08)
		var c=fade("fff6ba",.043+.032*sin(t*1.3+i))
		var end=fade("ffe890",.0)
		draw_polygon([a,a+n*.08,b+n,b-n],[c,c,end,end])
	for a in [Vector2(376,814), Vector2(2284,714),Vector2(814,1308),Vector2(1037,572),Vector2(1050,1658)]:
		var q=a+Vector2(60*sin(t*.78+a.x),-5)
		glow(q,120,"ffcd77",.22+.13*sin(t+a.x))
		glow(q,29,"fffbc8",.4+.3*sin(t+a.x))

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
		line([Vector2(69*d,-91),Vector2(69*d,-81),Vector2(-11*d,-65),Vector2(-11*d,39)],DEEP,9)
		line([Vector2(69*d,-92),Vector2(69*d,-83),Vector2(-12*d,-67),Vector2(-12*d,39)],WET,4)
		line([Vector2(-16*d,39),Vector2(-16*d,-65)],GOLD,2)
		box(-11*d-10,30,20,10,DEEP)
		box(-11*d-9,32,18,2,GOLD)
		line([Vector2(0,-8),Vector2(0,-82),Vector2(72*d,-93),Vector2(100*d,-65)],DEEP,10)
		line([Vector2(-3,-8),Vector2(-3,-85),Vector2(72*d,-96),Vector2(100*d,-68)],GOLD,2.5)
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
	dot(a,d*.95,DEEP)
	sprite("props/meadow",Rect2(534,126,328,332),Rect2(a-Vector2.ONE*d,Vector2.ONE*d*2))

func terrain():
	for j in len(g.poly):
		var pts=PackedVector2Array()
		for a in g.poly[j]: pts.append(pt(a))
		if j in [2,3,4,5]:
			var bounds=Rect2(pts[0],Vector2.ZERO)
			for a in pts: bounds=bounds.expand(a)
			var uv=PackedVector2Array()
			for a in pts: uv.append((a-bounds.position)/maxf(655,maxf(bounds.size.x,bounds.size.y)))
			draw_colored_polygon(pts,Color.WHITE,uv,art.basalt)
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
		tuft(a,46,1.07)
	for a in [Vector2(1034,376),Vector2(1430,446),Vector2(1460,1060),Vector2(2262,752),Vector2(2303,752),Vector2(1220,1338),Vector2(1484,1338),Vector2(2102,1040),Vector2(142,575),Vector2(2855,550)]:
		vine(a)
	for a in [Vector2(1088,1656),Vector2(717,1656),Vector2(2718,1260),Vector2(308,1554),Vector2(2934,859),Vector2(2320,1262),Vector2(62,780)]:
		tuft(a,96,2.1)
	for a in [Vector2(879,1675),Vector2(919,1675),Vector2(959,1675),Vector2(1222,116),Vector2(1262,116)]:
		line([a-Vector2(8,5),a+Vector2(0,2),a+Vector2(8,-5)],LIGHT,2)

func garden(a,b):
	var w=int(b.x-a.x)
	for i in range(w):
		var q=a+Vector2(i,0)
		var h=r(12,34)+sin(i*.042)*7
		beam(q,q+Vector2(-r(1,11),h),r(2,8),pick([TIDE,TIDE,ROCK,WET]))
		beam(q,q+Vector2(-r(1,9),h*.5),r(2,7),pick(["247165","337d67","18505a"]))
	for i in range(0,w,33):
		var q=a+Vector2(i+r(-8,8),0)
		tuft(q,r(31,52),r(.24,.7))
		if chance(.22): vine(q)
	l(a,b,"f69582",6)
	l(a,b,"fff4be",2.8)
	for i in w:
		var q=a+Vector2(i,0)
		beam(q+Vector2(0,r(-3,5)),q+Vector2(-r(0,9),r(5,14)),r(.8,2.4),pick(["ff8279","b35569","ffbc84","ffe89c"]))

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

func plank(a,w):
	var n=ceili(w/245.)
	for i in n:
		var width=w/n
		var start=a+Vector2(width*i,0)
		sprite("crest",Rect2(39,880,1458,58),Rect2(start-Vector2(0,1),Vector2(width,15)))
		l(start+Vector2(5,1),start+Vector2(width-5,1),LIGHT,1.4)
	for x in [7,w-7]:
		dot(a+Vector2(x,7),3,DEEP)
		dot(a+Vector2(x,7),1.8,LIGHT)

func trestle(a,w):
	var n=ceili(w/282.)
	for i in n:
		var width=w/n
		var start=a+Vector2(width*i,0)
		sprite("crest",Rect2(36,559,1465,188),Rect2(start-Vector2(0,1),Vector2(width,33)))
		l(start+Vector2(6,1),start+Vector2(width-6,1),EDGE,1.75)
func breeze():
	for i in 58:
		var pos=Vector2(fposmod(186*i-t*85,3100)-75,960+fposmod(i*137,725)+sin(i+t*2.4)*19)
		var tip=pos+Vector2(-8-3*sin(i*16.),2+6*cos(t*3.+i))
		slash(pos,tip,1.2+sin(t*4.+i),fade(ROSE if i%3 else EDGE,.85),.9)
	for i in 650:
		var a=Vector2(fposmod(r(0,3190)-r(26,72)*t,3190)-120,r(0,1700)+sin(i*2+t*2)*9)
		var d=r(.7,3.3)
		slash(a,a+Vector2(-d*2,d*sin(i+t*5)),d*.53,fade(pick([LIGHT,"ffa7a1","fff4b2"]),r(.35,.97)))
		if i%5==1:glow(a,24,"ffeda3",.6)
	for i in 28:
		var a=Vector2(fposmod(i*311-t*83,3580)-330,r(60,1560))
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
					var q=a+Vector2(k,3)
					var wind=sin(t*3+q.x*.045)
					var h=r(4,13)
					var v=q+Vector2(-h*(1.15+.49*wind),-h)
					slash(q,v,r(.75,1.52),pick([WET,TIDE,"477d6d","ea746c"]),wind*1.5)
					if chance(.49):slash(v,v+Vector2(-6,-2+wind),r(.6,2.),pick([LIGHT,"ffb28a","ff9293"]))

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
		sprite("props/meadow",Rect2(44,40,468,472),Rect2(-37,-2,74,74))
		if info.state:
			for i in [-1,0,1]:
				var q=Vector2(i*12,39.5)
				slash(q-Vector2(0,6),q+Vector2(0,6),3.6,c)
				glow(q,17,c,.74)
		if info.age<1.2 and info.state:
			for j in 3:
				var u=clampf((info.age-j*.13)*1.2,0,1)
				ring(Vector2(0,53),22+u*126,fade("fffbcd",sin(u*PI)),3.-u*2.6)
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
			var x=j*14*d if d==1 else -(j+1)*14
			box(x,0,12,9,DEEP)
			box(x+1,1,10,5,WET)
			dot(Vector2(x+6,4),1.55,GOLD)
		reset()
		if info.state==2: plank(pt(dock),88)
		wheel(base,9)
		var q=deck.position+Vector2(13 if d==1 else 147,8)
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
			box(x+2,15,12,2,GOLD)
			dot(Vector2(x+8,9.5),2,GOLD)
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
	wheel(a+Vector2(80,25),18)
	if s.phase!="bound":
		glow(a+Vector2(80,25),55,"5beed2",.55)
		dot(a+Vector2(80,25),7,LIGHT)

func creatures():
	var a=Vector2(1174,572)
	var fall=s.phase=="joining"
	var u=min(1.,s.age/1.4) if fall else (1. if s.saved else 0.)
	var chick=(s.deck.position+Vector2(44,1)).lerp(a+Vector2(-8,-8),u)+Vector2(0,-sin(u*PI)*105)
	glow(a+Vector2(0,-26),95,"ffcb82",.55)
	sprite("props/meadow",Rect2(20,644,612,284),Rect2(a-Vector2(75,46),Vector2(150,66)))
	bird(a+Vector2(19,-7),false,false)
	if not fall:
		oval(chick,12,1.8,"25143893")
	bird(chick,true,fall)
	if s.saved:
		for i in 19:
			var phase=fposmod(t*.36+i*.719,1.)
			var m=a+Vector2(38*sin(i*43.)+22*sin(i-phase*3),-30-86*phase)
			var c=fade("fffbd8",sin(PI*phase))
			if i%3==1:
				glow(m,22,"ffd965",c.a*.72)
				slash(m-Vector2(0,6),m+Vector2(0,6),1.7,c)
				slash(m-Vector2(4,0),m+Vector2(4,0),.94,c)
			else:
				slash(m,m+Vector2(-6,3*sin(phase*12+i)),1.25,fade("ff7989",c.a))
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

func bird(a,small,fly):
	var angle=sin(t*2.3)*.045
	if fly: angle=-.36*cos(PI*s.age/1.4)
	place(a.x,a.y,angle)
	var h=sin(t*3)*1.1
	if small:
		sprite("crest",Rect2(1178,168,302,280),Rect2(-18,-30+h,34,31-h))
		if fly:
			var y=sin(t*24)*14
			for i in 3:
				var target=Vector2(-24+4*i,-18+4*i+y)
				slash(Vector2(-1,-13),target,4,DEEP)
				slash(Vector2(-3,-13),target+Vector2(2,1),2.6,"7ac3b2")
	else:
		sprite("crest",Rect2(530,91,575,359),Rect2(-25,-53-h,88,55+h))
	reset()

func hero():
	var h=s.hero
	var d=s.face
	var run=clamp(abs(s.velocity.x)/150.,0.,1.)
	var step=sin(t*20)*run if s.floor else 0.7
	var bob=abs(step)*1.8 if s.floor else 0.
	glow(h,73,"ffb866",.55)
	if s.floor: oval(h+Vector2(0,18),12,1.75,"29142ca6")
	draw_set_transform(h,0,Vector2(d,1))
	for i in [-1,1]:
		var foot=Vector2(i*4+i*step*5,17-max(0.,i*step*4))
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
	var y=-bob
	var cloak=[Vector2(-6,y),Vector2(6,y),Vector2(10,y+10),Vector2(2,y+8),Vector2(-11,y+11)]
	p(cloak,"672454")
	line(cloak+[cloak[0]],DEEP,3)
	slash(Vector2(-1,y-1),Vector2(-5,y+10),5,"e63b63")
	sprite("crest",Rect2(76,73,340,366),Rect2(-18,y-26,31,31))
	l(Vector2(-8,y+2),Vector2(8,y+2),DEEP,6)
	l(Vector2(-8,y+2),Vector2(7,y+2),"fc3650",4)
	dot(Vector2(-4,y+2),2.3,EDGE)
	dot(Vector2(8,y+6),3.8,DEEP)
	dot(Vector2(8,y+6),2.2,LIGHT)
	reset()
