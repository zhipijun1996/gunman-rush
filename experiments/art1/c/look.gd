extends Node2D

# 燕剪金
const INK = Color("11152b")
const LIN = Color("222944")
const SEA = Color("374562")
const BLUE = Color("526485")
const GOLD = Color("eba043")
const SUN = Color("ffda70")
const PAPER = Color("fff5cd")
const WHITE = Color("fffef3")
const FIRE = Color("fa3925")
const WINE = Color("972339")
const MINT = Color("49f8ef")
const TEAL = Color("127787")
const COP = Color("b45130")
var c: Node2D
var g: Dictionary
var s: Dictionary
var t: float
var rng = RandomNumberGenerator.new()
var fiber: ImageTexture
var mills = [
	[504,508,270,1],[2300,398,335,-1],[1230,1030,234,-1],
	[2858,700,123,1],[238,812,109,1],[1780,704,142,1],
	[628,1230,142,1],[2180,1112,159,-1],[2630,1078,76,1]
]
var live = []

func present(geom: Dictionary, state: Dictionary) -> void:
	g = geom
	s = state
	t = s.time
	if live.is_empty():
		make_paper()
		for act in [dawn, wheels, valley, land, motion, patina]:
			var layer = Node2D.new()
			add_child(layer)
			layer.draw.connect(paint.bind(act,layer))
			if act == wheels or act == motion:
				live.append(layer)
	for layer in live:
		layer.queue_redraw()

func paint(act: Callable, layer: Node2D):
	c = layer
	rng.seed = 57962
	act.call()
	at(0,0)

func rnd(a=0.,b=1.):
	return rng.randf_range(a,b)

func v(x,y):
	return Vector2(x,y)

func at(x,y,r=0.,sx=1.,sy=1.):
	c.draw_set_transform(v(x,y),r,v(sx,sy))

func box(x,y,w,h,col):
	c.draw_rect(Rect2(x,y,w,h),col)

func disk(x,y,r,col):
	c.draw_circle(v(x,y),r,col,true,-1,true)

func ring(x,y,r,col,w=1.,a=0.,b=TAU):
	c.draw_arc(v(x,y),r,a,b,clampi(int(r*1.2),20,120),col,w,true)

func line(x,y,u,z,col,w=1.):
	c.draw_line(v(x,y),v(u,z),col,w,true)

func pts(coords):
	var arr = PackedVector2Array()
	for i in range(0,coords.size(),2):
		arr.append(v(coords[i],coords[i+1]))
	return arr

func poly(col,coords):
	var shape=pts(coords)
	if coords.size()>6 and Geometry2D.triangulate_polygon(shape).is_empty():
		shape=Geometry2D.convex_hull(shape)
		shape.resize(shape.size()-1)
	if shape.size()>=3:
		c.draw_colored_polygon(shape,col)

func stroke(col,w,coords):
	c.draw_polyline(pts(coords),col,w,true)

func wash(y,end,a,b):
	c.draw_polygon(pts([-100,y,3050,y,3050,end,-100,end]),PackedColorArray([a,a,b,b]))

func make_paper():
	rng.seed = 48913
	var img = Image.create(384,384,false,Image.FORMAT_RGBA8)
	for x in 384:
		for y in 384:
			var k = rnd(-1,1)
			img.set_pixel(x,y, Color(.08,.02,.13,.077*k) if k>0 else Color(1,.85,.54,-.057*k))
	for i in 250:
		var x = rng.randi_range(0,360)
		var y = rng.randi_range(0,364)
		var a = rnd(-.5,.5)
		for j in rng.randi_range(2,18):
			img.set_pixel(x+j,y+int(10+j*a),Color("fffed61a") if i%2 else Color("55192712"))
	fiber = ImageTexture.create_from_image(img)

func patina():
	c.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	c.draw_texture_rect(fiber, Rect2(0,0,2950,1700),true)

func dawn():
	wash(-100,500,Color("74a9b4"),Color("fff4d1"))
	wash(500,980,Color("fff4d1"),Color("ffcf7f"))
	wash(980,1800,Color("ffcf7f"),Color("fff2ba"))
	for i in 50:
		at(rnd(-300,2950),rnd(0,920),0,rnd(.6,2.4),rnd(.4,1.7))
		cloud(Color("fffadd77"))
	at(0,0)
	for r in range(355,180,-14):
		disk(1160,392,r,Color("ffdc840b"))
	disk(1160,392,180,Color("ff5228"))
	for r in [191,195,224]:
		ring(1160,392,r,Color("fffcdfaa"),1)
	for i in 22:
		at(rnd(860,1200),rnd(415,590),0,rnd(.2,1.15),rnd(.12,.6))
		cloud(Color("fff4ce"))
	for i in 22:
		at(rnd(-320,2950),rnd(230,690),0,rnd(.4,1.8),rnd(.5,2.1))
		cloud(Color("fff9dc"))
	at(0,0)
	peaks(575,207,Color("eeb786"),Color("ffd799"))
	peaks(745,262,Color("d89a72"),Color("f7c889"))
	for i in 95:
		var x = rnd(-180,2900)
		var y = rnd(490,808)
		line(x,y,x+rnd(17,220),y,Color("ffefb392"),rnd(.8,5.3))
	for m in mills:
		if m[1]>=900: continue
		var scale_m = m[2]/240.
		at(m[0],m[1],0,scale_m,scale_m)
		mill_body(m[2]>180)
	at(0,0)
	wash(630,912,Color("ffedaa00"),Color("ffe9a6"))
	wash(912,938,Color("ffe9a6"),Color("ffe9a6"))
	wash(937,1710,Color("ffe9a6"),Color("ffd391"))
	for i in 40:
		at(rnd(-100,2800),rnd(910,1390),0,rnd(.7,2.5),rnd(.25,1.6))
		cloud(Color("fff9d29a"))
	at(0,0)
	peaks(1185,188,Color("ebb577"), Color("fad589"))
	peaks(1310,226,Color("d89463"), Color("f4c271"))
	for m in mills:
		if m[1]<900: continue
		var scale_m = m[2]/240.
		at(m[0],m[1],0,scale_m,scale_m)
		mill_body(m[2]>180)
	at(0,0)

func cloud(col):
	poly(col,[0,0,45,-4,67,-15,82,-14,117,-32,147,-27,164,-15,199,-12,190,-9,253,-7,218,-3,309,0,154,3,128,8,168,9,104,11,89,9,118,4])
	line(-62,3,47,3,col)
	line(155,6,241,6,col,2)

func peaks(y,h,dark,lit):
	var x = -360.
	while x<3120:
		var w = rnd(132,550)
		var top = y-h*rnd(.23,1.2)
		var p = x+w*rnd(.27,.66)
		poly(dark,[x,y+52,x+w*.2,lerpf(y,top,.46),p,top,p+w*.13,top+16,x+w,y+52])
		poly(lit,[p,top,p+w*.13,top+16,x+w,y+52,lerpf(p,x+w,.21),lerpf(top,y+52,.35),lerpf(p,x+w,.45),lerpf(top,y+52,.67),p-10,top+42])
		for i in 12:
			var u = rnd(.1,.7)
			var a = lerpf(p,x+w*.2,u)
			var b = lerpf(top,y,.54*u)
			line(a,b,a-rnd(8,48),b+57,Color("ffeac02d"),rnd(.6,4))
		x+=w*rnd(.31,.78)

func mill_body(big):
	var dark = Color("856071") if big else Color("bf8368")
	var light = Color("d68253") if big else Color("e89b5e")
	poly(dark,[-25,0,26,0,38,158,90,482,-91,482,-37,160])
	poly(light,[-25,0,-5,1,-22,286,-90,482,-37,160])
	for j in 8:
		var y=52+j*42
		var w=34+j*5
		line(-w,y,w,y,dark,6)
		line(-w-4,y-4,w+4,y-4,light,1.3)
		for i in 3:
			box(-11+i*14,y+8,5,16,Color("ffcf80"))
	for y in [40,166]:
		line(-73,y,73,y,dark,7)
		line(-73,y-17,73,y-17,dark,2)
		for i in 13:
			line(-72+i*12,y,-72+i*12,y-17,dark,1.5)
		for d in [-1,1]:
			line(68*d,y,28*d,y+41,dark,4)
			line(68*d,y,68*d,y+216,dark,1)
			poly(light,[68*d,y+79,157*d,y+73,128*d,y+88,68*d,y+97])
	poly(dark,[-58,13,-24,-23,0,-66,26,-22,60,14])
	poly(light,[-58,13,-24,-23,0,-66,-11,-19,-26,12])
	line(0,-65,0,-94,dark,2)
	poly(light,[0,-94,103,-108,53,-93,74,-91,0,-82])

func wheels():
	for m in mills:
		var scale_m=m[2]/240.
		var big = m[2]>180
		var ink = Color("805568") if big else Color("ad6d60")
		var fabric = Color("d04c32") if big else Color("cf784e")
		at(m[0],m[1],0,scale_m,scale_m)
		for r in [52,196,201]:
			ring(0,0,r,ink,2)
		for i in 6:
			at(m[0],m[1],m[3]*(t*.084+.22)+i*PI/3,scale_m,scale_m)
			line(0,0,0,-241,ink,5)
			line(0,-57,63,-220,ink,2)
			line(0,-42,0,-231,PAPER,1.2)
			line(0,-124,-112,-64,ink,1)
			poly(fabric,[2,-230,74,-210,37,-141,2,-148])
			poly(fabric,[2,-144,35,-137,14,-85,2,-87])
			poly(ink,[2,-230,16,-226,9,-147,2,-148])
			for j in 8:
				var y=-227+j*19
				line(0,y,76-j*9,y+19-j*2,ink,1.8)
			line(0,-217,63,-200,SUN,4)
			line(0,-211,59,-195,PAPER,1.2)
			poly(fabric,[0,-239,32,-248+3*sin(t),9,-239,23,-236,0,-232])
		disk(0,0,26,ink)
		ring(0,0,19,GOLD,3)
		disk(0,0,7,PAPER)
	at(0,0)


func valley():
	wash(554,908,Color("ffdf9900"),Color("ffdf9971"))
	wash(908,954,Color("ffdf9971"),Color("ffdf9900"))
	wash(1090,1384,Color("fff1ac00"),Color("ffec9a"))
	wash(1384,1701,Color("ffec9a"),Color("ffa940"))
	for i in 4:
		var data = [
			[1480,Color("ec9440"),Color("fff8af")],
			[1555,Color("cb6640"),Color("ffb33e")],
			[1615,Color("ac4940"),Color("e36b2f")],
			[1748,LIN,Color("863244")]
		][i]
		meadow(data[0],i*1.8,data[1],data[2])
	for i in 110:
		var x=rnd(-120,2950)
		var y=rnd(720,1500)
		poly(Color("fff8cd98"),[x,y,x+153,y-1,x+32,y+2])
	for a in [[146,471],[721,718],[1658,290],[2094,834],[996,829],[2682,556],[2619,1237]]:
		for i in 8:
			var k=rnd(.35,1.1)
			at(a[0]+i*23,a[1]+sin(.7*i)*16+rnd(-13,13)-i*5,rnd(-.3,.18),k,k)
			var h=rnd(-10,-3)
			poly(Color("373350"),[-15,h,0,0,8,h-5,4,0,0,3,-5,0])
	at(0,0)

func meadow(y,phase,dark,lit):

	for x in range(-18,2980,3):
		var h = y + 39*sin(x*.009+phase)+13*sin(x*.028+phase)-170*clamp(abs(x-1480)/1300.,0.,1.)
		var d=rnd(9,48)
		box(x,h,4,1705-h,dark)
		poly(dark,[x,h+9,x+d,h-d*.86,x+5,h+9])
		if rnd()>.5:
			poly(lit,[x+d*.42,h-d*.42,x+d*1.4,h-d,x+d*.65,h-d*.44])


func land():
	for i in g.poly.size():
		var raw = g.poly[i]
		if i in [0,1,10]:
			pillar(raw)
		elif i in [7,11]:
			plank(raw[0][0],raw[0][1],raw[1][0]-raw[0][0],36)
		elif i == 6:
			plank(1048,1308,640,30)
			pillar([[1606,1004],[1688,1004],[1688,1310],[1606,1310]])
			plank(1606,1004,122,36)
		else:
			crag(raw)
	for p in g.oneway:
		plank(p[0],p[1],p[2],p[3])
	var n = g.ferry.nest
	plank(n[0],n[1],n[2],n[3])
	for q in [[0,768,1],[2950,852,-1],[1100,1656,1],[700,1656,-1],[1075,100,-1],[1425,100,1]]:
		at(q[0],q[1],0,q[2],1)
		box(0,-132,7,132,INK)
		box(7,-132,2,132,GOLD)
		poly(INK,[0,-144,23,-143,43,-152,28,-134,0,-125])
		box(24,-136,1,43,INK)
		disk(24,-91,6,WINE)
		disk(23,-92,4,FIRE)
		line(24,-90,24,-73,FIRE,3)
	at(0,0)

func crag(raw):
	var a=PackedVector2Array()
	for p in raw:
		a.append(v(p[0],p[1]))
	c.draw_colored_polygon(a,INK)
	for i in a.size():
		var p=a[i]
		var q=a[(i+1)%a.size()]
		if p.y==q.y and p.x<q.x:
			var w=q.x-p.x
			var h= min(92.,max(20.,a[(i+2)%a.size()].y-p.y))
			at(p.x,p.y)
			box(0,0,w,min(29.,h),LIN)
			for j in range(1,int(w)-13,12):
				var k=rnd(14,h)
				poly(LIN,[j,7,j+14,8,j+14,6+k*.51,j+7,k,j,k*.79])
				line(j+3,9,j+3,k*.78,SEA)
				poly(SEA,[j,5,j+12,8,j+3,k*.47])
				if rnd()>.6:
					line(j+12,9,j+4,17,GOLD)
			box(0,0,w,7,COP)
			box(0,0,w,4,GOLD)
			box(0,0,w,1.7,PAPER)
			grass(w)
			at(0,0)
		elif q.x==p.x and abs(q.y-p.y)>83:
			var d=signf(p.y-q.y)
			line(p.x+d,p.y,q.x+d,q.y,SEA,2)
			for j in range(14,int(abs(p.y-q.y))-25,19):
				var y=min(p.y,q.y)+j
				var u=rnd(1,17)*d
				poly(LIN,[p.x,y,p.x+u,y+11,p.x+u,y+57,p.x,y+21])
				line(p.x,y,p.x+u,y+11,SEA)

func grass(w):
	for x in range(0,int(w),2):
		var h=rnd(2,16)*(1.+sin(x*.055)*.5)
		var u=x+rnd(.5,1.2)*h
		var color=[COP,GOLD,GOLD,INK,LIN][rng.randi_range(0,4)]
		poly(color,[x,2,u,-h,x+2,1])
		if rnd()>.72:
			line(x,0,u+6,-h-5,COP)
			poly(GOLD,[u,-h+1,u+16,-h-11,u+7,-h])
	for x in range(3,int(w),10):
		if rnd()>.7:
			var h=rnd(4,29)
			poly(INK,[x,6,x+6,6,x+1,6+h])
			line(x,6,x+1,h+5,GOLD)

func pillar(raw):
	var x=raw[0][0]
	var y=raw[0][1]
	var w=raw[1][0]-x
	var h=raw[2][1]-y
	at(x,y)
	box(0,0,w,h,INK)
	box(6,0,w-12,h,LIN)
	box(4,0,2,h,GOLD)
	box(w-6,0,2,h,SEA)
	var count=int(h/58)
	for i in count:
		var u=h*i/count
		var z=h*(i+1)/count
		poly(INK,[8,u,w-8,u,w-8,z-18,w*.5,z-6,8,z-18])
		stroke(SEA,2,[6,u+9,w*.5,u+22,w-6,u+9])
		stroke(GOLD,1,[8,u+5,w*.5,u+17,w-8,u+5])
		disk(w*.5,u+30,4,SEA)
		disk(w*.5,u+29,2,GOLD)
		box(0,u,w,4,INK)
	box(0,0,w,4,GOLD)
	box(0,h-5,w,3,COP)
	at(0,0)

func plank(x,y,w,h):
	at(x,y)
	box(0,0,w,h,INK)
	var n=maxi(1,int(w/26))
	var k=w/n
	for i in n:
		var j=i*k
		box(j+1,1,k-2,6,COP)
		box(j+1,1,k-2,3,GOLD)
		disk(j+5,5,1.4,PAPER)
		if h>20:
			poly(SEA,[j,9,j+6,9,j+k,h-3,j+k-7,h-3])
			line(j,9,j+k-1,h-4,GOLD,1.3)
			line(j+k,9,j,h-6,LIN,4)
	if h>20:
		box(0,h-5,w,2,SEA)
		for i in range(4,int(w)-20,95):
			var d=rnd(24,73)
			line(i,h,i,h+d,INK,1.5)
			poly(FIRE,[i-3,h+d-18,i+4,h+d-18,i+10,h+d+7,i+3,h+d+1,i+1,h+d+9])
			disk(i,h+d-17,3,GOLD)
	for j in [0,w-12]:
		box(j,0,12,h,LIN)
		box(j+2,0,2,h,COP)
		disk(j+7,h*.47,2,SUN)
	box(0,0,w,1.7,PAPER)
	at(0,0)


func motion():
	for i in 370:
		var x=fposmod(rnd(0,3000)+t*rnd(22,84),3000)-20
		var y=rnd(0,1710)+sin(x*.015+i)*9
		var k=rnd(1.,6.)
		poly([PAPER,FIRE,WHITE,GOLD][i%4],[x,y,x+k*1.9,y-k*.73,x+k*.6,y+1])
	for i in 62:
		var x=fposmod(rnd(0,3500)+t*97.,3500)-380
		var y=rnd(0,1670)
		var a=rnd(38,150)
		var h=sin(t+i)*9
		stroke(Color("ffffdb90"),1.0,[x,y,x+a*.4,y+h,x+a*.7,y+h+1,x+a,y+1])
	latch()
	if s.bridge<3:
		plank(1728,1004,216,36)
		var edge=FIRE if s.bridge>0 else GOLD
		for x in range(1736,1940,24):
			poly(edge,[x,1014,x+7,1020,x+14,1014,x+7,1029])
		if s.bridge>0:
			box(1728,1004,216,36,Color(1,.2,.05,.5+.2*sin(t*30)))
	if s.shortcut:
		for p in g.shortcut:
			plank(p[0],p[1],p[2],p[3])
			box(p[0],p[1],p[2],3,MINT)
	for side in ["L","R"]:
		bell(side)
		dock(side)
	ferry()
	birds()
	bug()
	traveler()
	at(0,0)

func latch():
	at(134,575)
	if !s.latch:
		box(-9,0,18,193,INK)
		for y in range(8,193,21):
			box(-9,y,18,4,COP)
			box(-8,y,16,1,GOLD)
		disk(0,91,21,INK)
		ring(0,91,15,GOLD,3)
		ring(0,91,9,MINT,4)
		poly(TEAL,[28,84,43,91,28,98])
	else:
		ring(0,14,11,INK,7)
		ring(0,14,10,MINT,3)
	at(0,0)

func bell(side):
	var x=g[side].bell[0]
	var y=g[side].bell[1]
	var d=1 if side=="L" else -1
	var b=s[side]
	var lit=b.state>0
	var pulse=sin(t*3)
	var swing=sin(b.age*8)*exp(-b.age*1.8) if lit else 0.
	var light=MINT if lit else SUN
	at(x,y,0,d,1)
	for r in range(95,31,-8):
		disk(0,-24,r,Color("fffecc0e"))
	ring(0,-24,62,Color("fff7cbca"),1.5)
	ring(0,-24,58,COP,1,.4,4.4)
	for i in 12:
		var u=Vector2.from_angle(i*PI/6)
		c.draw_line(v(0,-24)+u*55,v(0,-24)+u*67,PAPER,2.)
	poly(INK,[-47,40,-41,-72,-36,-92,-30,-71,-28,40])
	poly(SEA,[-41,-68,-36,37,-45,37])
	line(-32,-71,-30,40,GOLD,2)
	poly(INK,[-55,-81,29,-81,52,-96,43,-76,31,-70,-54,-70])
	line(-52,-77,43,-77,GOLD,2)
	poly(INK,[-39,-49,-10,-74,-23,-74,-39,-64])
	for j in [-67,-63,22,29]:
		box(-44,j,17,3,COP)
	line(29,-74,29,-43,INK,1)
	var end=sin(t*3)*5
	poly(FIRE,[25,-57,33,-57,44,-38+end,68,-31+end,38,-33+end,30,-45])
	disk(29,-58,5,GOLD)
	at(x,y-69,swing*.34*d,d,1)
	ring(0,7,7,INK,4)
	poly(INK,[-30,58,-29,50,-23,45,-19,24,-15,15,-6,10,6,10,16,15,19,24,23,45,30,51,31,59])
	poly(COP,[-26,52,-20,45,-16,21,-7,14,7,14,15,21,20,45,26,52])
	poly(GOLD,[-16,21,-7,14,7,14,12,21,13,39,6,46,-20,46])
	poly(PAPER,[-13,21,-7,16,-10,39,-15,44])
	poly(INK,[-19,26,18,26,18,31,-19,31])
	poly(INK,[-21,41,20,41,22,46,-22,46])
	disk(0,35,8,INK)
	poly(light,[0,28,5,35,0,42,-5,35])
	box(-28,51,56,4,SUN)
	box(-28,51,56,1,WHITE)
	box(-2,56,4,14,INK)
	disk(0,69,11,INK)
	disk(0,69,8,TEAL if lit else FIRE)
	disk(-2,67,4,WHITE)
	poly(TEAL if lit else WINE,[-3,78,3,78,10,99,1,92,-4,98])
	at(x,y,0,d,1)
	ring(0,0,14+pulse,PAPER,2)
	if !lit:
		for j in [24,32]:
			stroke(INK,4,[j+pulse*2,-5,j-5+pulse*2,0,j+pulse*2,5])
			stroke(PAPER,2,[j+pulse*2,-5,j-5+pulse*2,0,j+pulse*2,5])
	at(0,0)
	if lit and b.age<1.2:
		for i in [12,43,87]:
			ring(x,y,i+b.age*108,Color(.92,1,.99,1.-b.age/1.2),2)
	if b.state==1:
		var p:Vector2=b.wave
		at(p.x,p.y,0,d,1)
		for i in 8:
			var a=sin(t*9+i)*17
			stroke(TEAL,5,[-84,a,-36,-a*.4,0,0])
			stroke(MINT,3,[-84,a,-36,-a*.4,0,0])
		disk(0,0,14,WHITE)
		ring(0,0,26,MINT,4)
		at(0,0)

func dock(side):
	var p=g[side].dock
	var done=s[side].state==2
	var x=p[0]+44
	var u=s[side].hoist
	var joint=p[1]+47*(1-u)
	for d in [-1,1]:
		line(x+21*d,1656,x,joint,WINE,1.3)
		line(x+21*d,1656,x+12*d,1642,INK,3)
	line(x,1656,x,joint,LIN,3)
	for i in 4:
		var k=joint+15+i*24
		poly(FIRE,[x-5,k,x,k-6,x+5,k,x,k+6])
	disk(x,1650,9,INK)
	ring(x,1650,5,GOLD,2)
	if done:
		plank(p[0],p[1],88,10)
		box(p[0],p[1],88,3,MINT)
		ring(x,p[1]+10,12,TEAL,5,0,PI)
	else:
		at(x,joint)
		for d in [-1,1]:
			line(0,0,d*(9+35*u),46*(1-u),INK,7)
			line(0,0,d*(9+35*u),46*(1-u),GOLD,2)
		disk(0,0,10,INK)
		ring(0,0,6,GOLD,1.5)
		disk(0,0,3,FIRE)
		at(0,0)

func ferry():
	var r:Rect2=s.deck
	var x=r.get_center().x
	var y=r.position.y
	for d in [-1,1]:
		var u=x+70*d
		line(u,0,u,y,INK,1.5)
		line(u+4,0,u+4,y,COP,1)
		for i in range(20,int(y),126):
			poly(WINE,[u-4,i,u,i-9,u+4,i,u,i+9])
		at(u,y)
		var ready = (s.L.state==2 if d==-1 else s.R.state==2)
		disk(0,5,13,INK)
		ring(0,5,9,MINT if ready else GOLD,3)
		if !ready:
			line(0,-2,0,11,FIRE,4)
		at(0,0)
	at(x,y)
	poly(INK,[-80,0,80,0,66,21,36,39,13,39,0,51,-13,39,-36,39,-66,21])
	poly(WINE,[-70,9,70,9,49,25,28,34,-28,34,-49,25])
	for d in [-1,1]:
		for i in 5:
			var u=(i*10+5)*d
			poly(FIRE,[u,12,u+d*8,12,u+d*2,28-i*2,u-d*4,32-i*2])
		stroke(GOLD,2,[70*d,15,34*d,36,0,36])
	disk(0,24,15,INK)
	ring(0,24,10,GOLD if s.phase=="bound" else MINT,2)
	poly(PAPER,[0,14,7,26,0,22,-7,26])
	box(-80,0,160,4,GOLD if s.phase=="bound" else MINT)
	box(-80,0,160,2,PAPER)
	at(0,0)


func birds():
	var n:Rect2=s.nest
	var x=n.get_center().x+58
	var y=n.position.y
	var k=sin(t*1.8)
	at(x,y)
	# The keeper
	poly(INK,[-17,-7,-25,-39,2,-51,68,-48,44,-37,71,-40,28,-13])
	poly(WHITE,[-14,-7,-24,-42,13,-53,51,-50,24,-33,-6,-14])
	poly(SEA,[-9,-25,3,-41,24,-46,60,-48,25,-37,53,-40,9,-23])
	stroke(INK,18,[-13,-23,-32,-49,-29,-76+k])
	stroke(WHITE,13,[-13,-23,-32,-49,-29,-76+k])
	at(x-30,y-75+k)
	poly(INK,[-7,12,-42,17,-7,1])
	disk(0,0,14,INK)
	disk(-1,-1,12,WHITE)
	poly(INK,[0,-2,32,-10,16,-2,33,-4,0,5])
	disk(-6,1,3,INK)
	disk(-7,0,1,PAPER)
	poly(FIRE,[-12,-6,-6,-13,4,-13,12,-6])
	var r:Rect2=s.deck
	var p=r.position+v(38,1)
	if s.saved:
		var u=clampf(s.age/1.4,0.,1.) if s.phase=="joining" else 1.
		p=p.lerp(v(x-30,y-10),u)-v(0,72*sin(u*PI))
	at(p.x,p.y-13+k)
	poly(INK,[-4,-4,-22,-8,-15,3,-2,11])
	disk(0,0,13,INK)
	disk(0,0,11,WHITE)
	poly(INK,[9,-4,19,-2,10,1])
	disk(5,-4,2.5,INK)
	poly(FIRE,[-7,-9,-10,-17,1,-13,3,-10])
	poly(SEA,[0,2,-15,1+sin(t*22)*12 if s.phase=="joining" else 0,-6,8])
	at(x,y)
	for i in 28:
		var u=rnd(-83,44)
		var h=rnd(-13,2)
		var d=rnd(17,54)
		line(u,h,u+d,h+rnd(-11,12),[INK,COP,GOLD,LIN][i%4],rnd(1.,4.))
	at(0,0)

func bug():
	var p:Vector2=s.bug
	var a=sin(t*18)
	var warn=s.bug_state==1
	at(p.x,p.y)
	for i in [-1,1]:
		for j in [0,1]:
			var q=i*(12+j*8)
			stroke(INK,4,[q*.7,-14,q,-9,q+a*2,0])
		stroke(INK,2,[i*5,-28,i*14,-42,i*22,-44+a*2])
		disk(i*22,-44+a*2,3,FIRE)
	disk(0,-20,21,INK)
	poly(WINE,[-21,-19,-14,-35,0,-40,14,-35,21,-19])
	poly(FIRE,[-20,-20,-11,-35,0,-38,11,-35,20,-20,0,-24])
	poly(INK,[-9,-37,0,-27,9,-37,0,-40])
	for d in [-1,1]:
		poly(PAPER if warn else SUN,[3*d,-14,16*d,-19,13*d,-12,5*d,-10])
		disk(13*d,-26,3,INK)
	stroke(PAPER,2,[-16,-32,-9,-38,0,-40,9,-38,16,-32])
	if warn:
		ring(0,-19,31+3*a,FIRE,2)
	at(0,0)

func traveler():
	var p:Vector2=s.hero
	var vel:Vector2=s.velocity
	var air=!s.floor
	var f=sin(t*21) if s.floor and abs(vel.x)>10. else .12
	var bob=abs(f)*1.8+sin(t*5)*.58
	at(p.x,p.y,0,s.face,1)
	if p.y>1520:
		for r in range(62,12,-6):
			disk(0,-5,r,Color("ffe49409"))
	var end=sin(t*7)*4-clamp(vel.y*.025,-8.,13.)
	poly(WINE,[-4,-6,-20,-3,-38,end,-25,end+4,-37,end+9,-13,4])
	poly(FIRE,[-3,-5,-16,-4,-25,-7+end*.5,-44,-9+end,-30,-3+end,-36,-1+end,-22,end,-11,2])
	for d in [-1,1]:
		var u=d*(f*6+3.3)
		var h=18-abs(u)*.38 if air else 18.
		stroke(INK,4,[d*3,5,u,h-2,u+4,h-2])
	poly(INK,[-6,-5,6,-5,10,9,4,12,-2,8,-14,12])
	poly(SEA,[-5,-2,2,0,-11,9])
	stroke(INK,5,[4,3,10,6,14,2])
	poly(INK,[10,-1,21,-3,21,4,10,4])
	box(18,-3,2,7,SUN)
	at(p.x,p.y-bob,0,s.face,1)
	poly(INK,[-11,-11,-14,-24,-4,-18,6,-18,13,-22,11,-8,7,-1,-6,0])
	disk(0,-10,11,INK)
	poly(WHITE,[-8,-10,-11,-20,-4,-16,6,-16,11,-19,9,-8,4,-3,-4,-4])
	poly(INK,[0,-12,4,-11,3,-6,1,-7])
	poly(INK,[7,-11,9,-12,8,-7,7,-7])
	poly(FIRE,[-10,-5,0,-3,9,-5,7,0,-9,1])
	disk(-7,-2,2,SUN)
	at(0,0)
