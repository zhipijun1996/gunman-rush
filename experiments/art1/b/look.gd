extends Node2D
# 候鸟的织风谷 · hand sewn silhouettes
var g: Dictionary
var s: Dictionary
var t = 0.0
var fixed = false
var rnd = RandomNumberGenerator.new()
var glow
var weave
const INK = "361d42"
const SOIL = "623052"
const YARN = "ffdc7b"
const MILK = "fff8d5"
const TEAL = "137770"
const PETAL = "f85470"
const LEAF = "6ea33b"
const LIME = "d1e651"

func present(geo:Dictionary,frame:Dictionary):
	g = geo
	s = frame
	t = frame.time
	if not glow:
		prepare()
		var paper = get_script().new()
		paper.fixed = true
		paper.g = geo
		paper.s = frame
		paper.glow = glow
		paper.z_index = -1
		add_child(paper)
	queue_redraw()

func prepare():
	var grad = Gradient.new()
	grad.offsets = PackedFloat32Array([0.,0.20,0.55,1.])
	grad.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.6),Color(1,1,1,.16),Color(1,1,1,0)])
	glow = GradientTexture2D.new()
	glow.gradient = grad
	glow.width = 256
	glow.height = 256
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(.5,.5)
	glow.fill_to = Vector2(1,.5)
	var img = Image.create(384,384,false,Image.FORMAT_RGBA8)
	rnd.seed = 29
	for x in 384:
		for y in 384:
			var k = cos(x*TAU/6.0)*cos((y+x*0.25)*TAU/6.0)
			var a = k*.082 + sin((y-x)*TAU/4.)*.03 + r(-.072,.072)
			img.set_pixel(x,y,Color(1,1,.85,a) if a>0 else Color(.18,.02,.10,-a))
	weave = ImageTexture.create_from_image(img)
	texture_repeat = TEXTURE_REPEAT_ENABLED

func _draw():
	if g.is_empty(): return
	rnd.seed = 78
	if fixed:
		vista()
		return
	for a in [[287,604,154],[1760,496,194],[2660,833,222],[1139,1048,141],[1836,1434,94],[509,1216,107]]:
		if near(a[0],a[1],a[2]+90):
			sails(a[0],a[1],a[2])
	wind()
	lift_cords()
	for k in g.poly.size():
		var ps = points(g.poly[k])
		var bounds = Rect2(ps[0],Vector2.ZERO)
		for p in ps: bounds = bounds.expand(p)
		if near(bounds.get_center().x,bounds.get_center().y,bounds.size/2+Vector2(220,220)):
			rnd.seed = 191+k
			if k in [2,3,4,5]: bluff(ps,k)
			elif k == 6:
				trellis(1606,1004,82,334)
				beam(1048,1308,640)
				beam(1606,1004,122)
			elif k in [0,1,10]: trellis(bounds.position.x,bounds.position.y,bounds.size.x,bounds.size.y)
			elif k == 8:
				trellis(0,0,30,538)
				beam(0,538,180)
			elif k == 9:
				trellis(2920,0,30,513)
				beam(2770,513,180)
			else: beam(bounds.position.x,bounds.position.y,bounds.size.x)
	for a in g.oneway:
		if near(a[0]+a[2]/2,a[1],a[2]/2+120):
			sill(a[0],a[1],a[2])
	if near(1944,1050,490): crossing()
	if near(820,930,870): lift()
	if near(134,666,180): latch()
	for key in ["L","R"]:
		var f = g[key].bell
		if near(f[0],f[1],300): bell(Vector2(f[0],f[1]),s[key],1 if key=="L" else -1)
		if s[key].state == 1: wave(s[key],g[key].path)
	if near(s.bug.x,s.bug.y,110): beetle()
	mouse()
	dust()
	var tile = Rect2(-96,-96,3264,1920) if s.atlas else Rect2((s.center/Vector2(192,192)).floor()*192-Vector2(576,384),Vector2(1152,864))
	draw_texture_rect(weave,tile,true,Color.WHITE,false)

func near(x,y,rad):
	if s.atlas: return true
	var d = (s.center-Vector2(x,y)).abs()-Vector2(410,235)
	return d.x<(rad.x if rad is Vector2 else rad) and d.y<(rad.y if rad is Vector2 else rad)
func r(a,b): return rnd.randf_range(a,b)
func points(a):
	var out = PackedVector2Array()
	for p in a: out.append(Vector2(p[0],p[1]))
	return out
func c(v,a=1.0):
	var col = v if v is Color else Color(v)
	col.a *= a
	return col
func wash(o,rad,col,amount=1.0):
	draw_texture_rect(glow,Rect2(o-Vector2.ONE*rad,Vector2.ONE*rad*2),false,c(col,amount))
func dot(o,rad,col): draw_circle(o,rad,c(col),true,-1,true)
func box(x,y,w,h,col): draw_rect(Rect2(x,y,w,h),c(col))
func tri(ps,col):
	draw_colored_polygon(PackedVector2Array(ps),c(col))
func line(a,b,col,w=1.0):
	draw_line(a,b,c(col),w,true)
func path(ps,col,w=1.0):
	draw_polyline(PackedVector2Array(ps),c(col),w,true)
func cord(a,b,col,w):
	line(a,b,col,w)
	dot(a,w/2,col)
	dot(b,w/2,col)
func curve(a,b,d,n=18):
	var ps = PackedVector2Array()
	for i in n+1:
		var k = float(i)/n
		ps.append(a.lerp(b,k).lerp(b.lerp(d,k),k))
	return ps
func patch(ps,col,edge,w=2.0):
	tri(ps,col)
	var p = PackedVector2Array(ps)
	p.append(ps[0])
	path(p,edge,w)
func almond(a,b,width,col,bend=0.0):
	var m = (a+b)*.5
	var u = (a-b).normalized().orthogonal()
	var ps = curve(a,m+u*(width+bend),b,7)
	ps.append_array(curve(b,m+u*(bend-width),a,7).slice(1,7))
	tri(ps,col)
func argyle(o,w,h,col):
	tri([o-Vector2(w,0),o-Vector2(0,h),o+Vector2(w,0),o+Vector2(0,h)],col)
func fade(x,y,w,h,top,low):
	draw_polygon([Vector2(x,y),Vector2(x+w,y),Vector2(x+w,y+h),Vector2(x,y+h)],[c(top),c(top),c(low),c(low)])
func seam(a,b,col,w=1.3,pitch=8.,skew=0.0):
	var u = (b-a).normalized()
	var num = int(a.distance_to(b)/pitch)
	for i in num:
		var o = a.lerp(b,(i+.5)/num)
		var e = (u+u.orthogonal()*skew)*pitch*.32
		line(o-e,o+e,col,w)
func running(ps,col,w=1.2,pitch=8.):
	var d = 0.
	for i in range(1,ps.size()):
		var a = ps[i-1]
		var b = ps[i]
		var h = a.distance_to(b)
		var u = (b-a).normalized()
		while d<h:
			line(a+u*d,a+u*(d+pitch*.58),col,w)
			d += pitch
		d -= h
func reset(): draw_set_transform(Vector2.ZERO)

func vista():
	fade(-500,-500,3950,1480,"39aca3","ffedbb")
	fade(-500,980,3950,1200,"ffedbb","f6966d")
	var sun = Vector2(726,312)
	wash(sun,394,"ffe9a8",.95)
	for i in 72:
		var u = Vector2.from_angle(i*TAU/72)
		line(sun+u*106,sun+u*(129 if i%2 else 151),MILK,2.2)
	dot(sun,97,"ffcb64")
	dot(sun,90,"ffe985")
	draw_arc(sun,82,0,TAU,100,c(MILK),3,true)
	for a in [[107,46,.98],[630,354,.95],[1412,232,1.4],[2466,130,1.4],[2984,434,.65],[2214,473,.89],[41,421,.76],[1712,48,.67],[993,698,.89],[297,740,.67]]:
		cloud(Vector2(a[0],a[1]),a[2])
	for i in 23:
		var x = i*163-260
		var y = r(600,937)
		var w = r(92,220)
		dot(Vector2(x,y),w,"b3d7b5")
		box(x-w,y,w*2,840,"b3d7b5")
	fade(-400,568,3800,470,c("ffe6ae",0),"ffe6ae")
	for i in 32:
		var x = i*109-190
		var y = r(789,1120)
		var w = r(70,133)
		dot(Vector2(x,y),w,"93c9a2")
		box(x-w,y,w*2,941,"93c9a2")
		for j in 7:
			var o = Vector2(x+r(-w*.7,w*.7),y+r(-w*.64,0.))
			almond(o,o+Vector2(7,-18),5,"c1dfa6")
	fade(-400,760,3800,612,c("fff0bd",0),"fff0bd")
	for a in [[287,604,154],[1760,496,194],[2660,833,222],[1139,1048,141],[1836,1434,94],[509,1216,107]]:
		if a[1]<1000: mill(Vector2(a[0],a[1]),a[2]/155.)
	for i in 8:
		if i == 2: mill(Vector2(1139,1048),141./155.)
		if i == 4: mill(Vector2(509,1216),107./155.)
		if i == 6: mill(Vector2(1836,1434),94./155.)
		var h = 1120+i*88
		var tint = ["d2d977","f8d577","ffc073","e5ab65","bdb64b","99b24d","759c4c","508b55"][i]
		var ps = PackedVector2Array()
		for j in 127:
			var x = j*28-250
			var y = h + sin(x*.0056+i*1.83)*57+sin(x*.002+i*.57)*32
			ps.append(Vector2(x,y))
		for j in 430:
			var o = ps[rnd.randi_range(1,124)]+Vector2(r(-18,18),12)
			almond(o,o+Vector2(r(7,39),-r(30,56)),r(4,12),tint,8.)
		var body = ps.duplicate()
		body.append(Vector2(3278,2000))
		body.append(Vector2(-250,2000))
		tri(body,tint)
		running(ps,c(MILK,.67),1.7,10.)
		for j in 256:
			var o = ps[rnd.randi_range(1,124)]+Vector2(r(-17,17),r(12,93))
			line(o,o+Vector2(7,-9),c(MILK,.38),2.3)
	fade(-400,931,3800,396,c("fff6d5",0),c("fff6d5",.39))
	fade(-400,1327,3800,588,c("fff6d5",.39),c("ffe3bd",.08))
	for a in [[690,-10,46],[959,30,36],[2280,-30,83],[2310,-10,100],[1460,-120,23]]:
		var o = Vector2(a[0],a[1])
		tri([o,o+Vector2(a[2],0),o+Vector2(-936,1950),o+Vector2(-1221,1950)],c(MILK,.09))
	for i in 500:
		var o = Vector2(r(0,2950),r(0,1250))
		argyle(o,1.8,3.4,c(MILK,.53))
func cloud(pos,k):
	draw_set_transform(pos,0,Vector2(k,k))
	for j in 2:
		for a in [[-261,11,29],[-215,4,52],[-158,-33,74],[-76,-66,103],[35,-48,84],[115,-7,65],[187,2,48],[262,15,29]]:
			var o = Vector2(a[0],a[1])+Vector2(0,11-j*11)
			dot(o,a[2],["aed8be",MILK][j])
			if j == 1:
				draw_arc(o,a[2]-7,3.68,5.28,22,c("ffdc99"),1.5,true)
		cord(Vector2(-366,26),Vector2(338,26),[c("aed8be",.6),MILK][j],16.)
	cord(Vector2(-298,63),Vector2(-122,63),MILK,8.)
	seam(Vector2(-306,21),Vector2(303,21),"edc681",1.5,12.)
	reset()
func mill(o,k):
	draw_set_transform(o,0,Vector2(k,k))
	patch([Vector2(-24,0),Vector2(24,0),Vector2(67,742),Vector2(-74,742)],"86b69c","d3cd97",5.)
	for i in 11:
		var h = 60+i*63
		var w = 22+h*.063
		argyle(Vector2(0,h),w-5,32,"a3c7a2")
		argyle(Vector2(0,h),9,18,"78ae99")
		seam(Vector2(-w,h+35),Vector2(w,h+35),"ebd89b",2.)
		if i%4==0:
			cord(Vector2(-w-17,h),Vector2(w+17,h),"669d89",7)
			cord(Vector2(-w-19,h-4),Vector2(w+19,h-4),"ffe1a5",3)
	var e = Vector2(0,-89)
	tri([Vector2(-39,6),Vector2(0,-80),Vector2(39,6)],"cf8a68")
	line(Vector2(0,0),e,"b2906a",4.)
	path(curve(e,e+Vector2(53,-22),e+Vector2(101,6)),"d88a63",12.)
	reset()
func sails(x,y,h):
	for i in 4:
		draw_set_transform(Vector2(x,y),t*.24+x+i*PI/2,Vector2(h,h)/155.)
		var ps = [Vector2(12,-6),Vector2(143,-50),Vector2(152,-37),Vector2(152,1),Vector2(10,3)]
		patch(ps,"fff1c3","cba878",1.8)
		tri([Vector2(94,-33),Vector2(118,-40),Vector2(118,1)],"edc48c")
		line(Vector2(0,0),Vector2(162,0),"b28b6a",3.)
		seam(Vector2(23,-6),Vector2(146,-45),"c2a06e",1.3)
		line(Vector2(126,-44),Vector2(126,0),"eac080",6)
	reset()
	dot(Vector2(x,y),20*h/155.,"9e8669")
	dot(Vector2(x,y),15*h/155.,"ffce80")
	dot(Vector2(x,y),8*h/155.,"bb815f")
func wind():
	for i in 35:
		var x = fposmod(784*i+t*(38+i%7*19),3520)-453
		var y = 75+i*836%1529+sin(i+t*.82)*31
		if near(x,y,260):
			var o = Vector2(x,y)
			var ps = curve(o,o+Vector2(118,47),o+Vector2(212,-19))
			running(ps,c(MILK,.81),1.35,9)
			almond(ps[-1],ps[-1]+Vector2(23,-13),5,MILK)
	for i in 18:
		var x = fposmod(2738-18*t+i*114+cos(i)*48,3110)
		var y = 293+sin(i*43)*141+cos(t*.7+i)*16
		var o = Vector2(x,y)
		var h = 5+sin(t*3+i)*6
		var tint = c("318881",.58)
		path(curve(o,o+Vector2(-9,-h-4),o+Vector2(-14,-h)),tint,2.4)
		path(curve(o,o+Vector2(7,-h-3),o+Vector2(15,-h)),tint,2.4)

func bluff(ps,k):
	var sh = PackedVector2Array()
	for p in ps: sh.append(p+Vector2(4,9))
	tri(sh,c("6e3554",.21))
	patch(ps,INK,"48223f",5.)
	# Cloth panels cut to the face
	var inset = []
	match k:
		2: inset = [[-21,768,182,61]]
		3: inset = [[-44,917,120,891],[76,1108,69,612],[145,1232,133,489],[278,1552,414,161]]
		4: inset = [[1109,1666,800,68],[1509,1534,210,132],[1913,1513,54,153],[1985,1389,136,355],[2121,1538,151,206],[2262,1260,465,452],[2727,864,258,908]]
		5: inset = [[378,820,152,92],[408,910,118,207],[532,1086,112,211],[544,1295,220,62]]
	for a in inset:
		var x = a[0]
		var y = a[1]
		var w = a[2]
		var h = a[3]
		fade(x,y,w,h,"673052","311d41")
		seam(Vector2(x+5,y),Vector2(x+5,y+h),"a64a63",1.5,9)
		seam(Vector2(x+w-5,y),Vector2(x+w-5,y+h),"a64a63",1.5,9)
		for i in int(w/62):
			for j in int(h/70):
				var o = Vector2(x+(i+.5)*w/int(w/62),y+35+j*70)
				argyle(o,28,32,"47224b")
				flower(o,14.0,["80385b","5e2955","843959"][(i+j)%3],"b04d60")
				for side in [-1,1]:
					argyle(o+Vector2(0,23*side),3,6,"9e415e")
					argyle(o+Vector2(21*side,0),3,5,"9e415e")
	for i in ps.size():
		var a = ps[i]
		var b = ps[(i+1)%ps.size()]
		if a.x < b.x and a.y == b.y:
			turf(a,b)
		elif a.y != b.y:
			line(a,b,INK,5.)
			seam(a,b,"c47a77",1.7,8.,.73)
func flower(o,h,tint,middle):
	for j in 5:
		var u = Vector2.from_angle(-PI*.5+TAU*j/5)
		dot(o+u*h*.55,h*.44,tint)
	dot(o,h*.31,middle)
func turf(a,b):
	var w = b.x-a.x
	var n = int(ceil(w/30))
	for i in n:
		var o = a+Vector2((i+.5)*w/n,18)
		dot(o+Vector2(0,4),15,INK)
		dot(o,15,"116159")
		dot(o-Vector2(0,3),12,"237c56")
		argyle(o+Vector2(0,7),3,5,"77ae42")
	box(a.x,a.y,w,16,"28704f")
	for i in int(w/5.):
		var o = a+Vector2(r(2,w-2),r(1,7))
		var h = r(9,34)
		var f = sin(o.x*.022+t*3.)*.32
		var near_edge = min(o.x-a.x,b.x-o.x)<19
		if near_edge: h*=.45
		var u = Vector2(.49+f+r(-.47,.3),-1.)
		almond(o,o+u*h,r(3,8),["488939","6bac38","aacd35","e3df66"][i%4],h*.27)
	for i in int(w/65.):
		var o = a+Vector2(r(8,w-21),3)
		var u = Vector2(.37+.18*sin(t*3+o.x),-1)
		var h = r(23,50)
		line(o,o+u*h,"317341",2.)
		for j in 5:
			var p = o+u*(h-j*3)
			almond(p,p+u*9+Vector2(5*(j%2*2-1),0),5,YARN if i%2 else MILK)
	for i in int(w/34.):
		var o = a+Vector2(r(6,w-12),-r(5,16))
		flower(o,r(4,8),PETAL if i%2 else MILK,"ffab27")
	box(a.x,a.y,w,10,"77b832")
	line(a,b,INK,3.3)
	line(a+Vector2(0,1),b+Vector2(0,1),"f8f477",3.)
	seam(a+Vector2(0,6),b+Vector2(0,6),"d0e746",3.,8.,.6)
	seam(a+Vector2(0,14),b+Vector2(0,14),"8ad74b",1.3,7)
func beam(x,y,w):
	box(x,y,w,36,INK)
	box(x+3,y+4,w-6,26,"9d3b57")
	for j in int(w/25.):
		var o = Vector2(x+(j+.5)*w/int(w/25.),y+17)
		argyle(o,12,11,"ea6e56")
		argyle(o,7,6,"ffb04c")
		argyle(o,4,4,SOIL)
		seam(o+Vector2(-8,14),o+Vector2(8,14),YARN,1.,6.)
	box(x,y,w,5,"ed8a45")
	box(x,y,w,2,MILK)
	for side in [x+6,x+w-6]:
		box(side-5,y,10,36,"6b3550")
		seam(Vector2(side,y),Vector2(side,y+37),YARN,3.7,6.,1.5)
	if w>125:
		var n = int(w/56.)
		for j in n:
			var o = Vector2(x+w/n*(j+.5),y+36)
			var h = 15+12*sin(j*PI/float(n))
			tri([o-Vector2(20,0),o+Vector2(20,0),o+Vector2(0,h)],"713456")
			argyle(o+Vector2(0,7),7,7,"cc685b")
			dot(o+Vector2(0,h),2.7,YARN)
func trellis(x,y,w,h):
	box(x,y,w,h,INK)
	var n = roundi(h/49.)
	for i in n:
		var o = Vector2(x+w*.5,y+h/n*(i+.5))
		var a = w*.5-6
		argyle(o,a,h/n*.48,"205a59")
		argyle(o,a*.66,15,"428465")
		argyle(o,4,8,"ffab54")
		for u in [-1,1]:
			line(o+Vector2(-a,22*u),o+Vector2(a,-22*u),"b25b5c",3.)
	for u in [x+3,x+w-4]:
		box(u-2,y,4,h,"a34a53")
		seam(Vector2(u,y),Vector2(u,y+h),"ffb057",2.3,9.,.48)
	for v in [y,y+h-10]:
		box(x-2,v,w+4,10,"974250")
		seam(Vector2(x-2,v+5),Vector2(x+w+2,v+5),YARN,3.6,5.,1.6)
func sill(x,y,w,active=true):
	var a = Vector2(x,y)
	var b = Vector2(x+w,y)
	if not active: return
	line(a+Vector2(0,9),b+Vector2(0,9),INK,14)
	line(a+Vector2(0,7),b+Vector2(0,7),"bf5549",11)
	line(a+Vector2(0,2),b+Vector2(0,2),YARN,5)
	line(a,b,MILK,1.6)
	seam(a+Vector2(0,9),b+Vector2(0,9),"ff9945",4.,8.,1)
	for o in [a+Vector2(6,0),b-Vector2(6,0)]:
		box(o.x-5,y-1,10,18,INK)
		seam(o,o+Vector2(0,19),MILK,3.,6.,1.7)
	var arc = curve(a+Vector2(7,16),(a+b)*.5+Vector2(0,40),b+Vector2(-7,16))
	path(arc,INK,2.7)
	for j in [3,6,9,12,15]:
		var o = arc[j]
		argyle(o+Vector2(0,3),5,8,TEAL)
		dot(o+Vector2(0,11),2.1,"ed7a45")

func ribbon(origin,span,width,tint,trim,phase=0.):
	var a = origin
	var ps = PackedVector2Array()
	for i in 20:
		var k = i/19.
		var o = origin + span*k + Vector2(0,sin(k*7.-t*4.+phase)*k*abs(span.x)*.15)
		ps.append(o)
		a = o
	path(ps,INK,width+2)
	path(ps,tint,width)
	running(ps,trim,width*.22,7.)
func mouse():
	var speed = abs(s.velocity.x)
	var f = s.face
	var moving = min(1.,speed/160.)
	var run = sin(t*20.)*moving
	var air = not s.floor
	var lean = clamp(s.velocity.x*f*.0006,-.3,.3)
	if s.floor:
		almond(s.hero+Vector2(-17,18),s.hero+Vector2(17,18),6,c(INK,.56))
	draw_set_transform(s.hero,0,Vector2(f,1))
	var tail = curve(Vector2(-5,10),Vector2(-19,15-run*3),Vector2(-21,6))
	tail.append_array(curve(tail[-1],Vector2(-23,-1),Vector2(-28,3)))
	path(tail,INK,4.)
	path(tail,"ffd19c",1.8)
	for d in [-1,1]:
		var p = Vector2(d*(4+run*4),15-abs(run)*2*max(0,d*run))
		if air: p = Vector2(d*7,12+d*2)
		cord(Vector2(2*d,9),p,INK,6.2)
		cord(p,p+Vector2(2,0),INK,6.)
		line(p-Vector2(1,0),p+Vector2(3,0),YARN,2.3)
	draw_set_transform(s.hero-Vector2(0,abs(run)*1.6),lean*f,Vector2(f,1))
	dot(Vector2(0,6),9,INK)
	dot(Vector2(0,6),6.8,"087c80")
	dot(Vector2(2,7),4.8,"3adab1")
	argyle(Vector2(3,6),2,3,MILK)
	ribbon(Vector2(-6,1),Vector2(-23-moving*11,(-4 if not air else -9)),4.7,"04c3af",MILK)
	for d in [-1,1]:
		var p = Vector2(5*d+run*2.4,8-abs(run)*2)
		if air: p = Vector2(d*10,1+d*4)
		dot(p,3.9,INK)
		dot(p,2.45,MILK)
	cord(Vector2(-6,1),Vector2(5,1),INK,6)
	cord(Vector2(-6,1),Vector2(5,1),"0aaf9f",3.6)
	for d in [1,-1]:
		var p = Vector2(d*6-3,-13+run*.8)
		dot(p,6.9,INK)
		dot(p,5.1,MILK)
		dot(p,3.1,"fa8c83")
	dot(Vector2(1,-6),10,INK)
	cord(Vector2(1,-5),Vector2(10,-5),INK,9.)
	dot(Vector2(1,-6),8,MILK)
	cord(Vector2(1,-5),Vector2(10,-5),MILK,5.5)
	dot(Vector2(11,-6),2.5,INK)
	dot(Vector2(5,-7),2.,INK)
	dot(Vector2(5.5,-7.8),.66,MILK)
	dot(Vector2(0,-4),1.65,"ff947c")
	reset()
func beetle():
	var state = s.bug_state
	var cycle = t*(18 if state>1 else 2)
	var x = sin(cycle)*2.1
	draw_set_transform(s.bug,0,Vector2.ONE)
	var dark = "36152e"
	almond(Vector2(-26,0),Vector2(26,0),9,c(dark,.43))
	for d in [-1,1]:
		for j in 2:
			var p = Vector2(d*(9+j*9)+x*(j*2-1),-3+sin(cycle+j*PI))
			cord(Vector2(7*d,-12),p,dark,5.)
			cord(p,p+Vector2(d*3,0),dark,5.)
	draw_set_transform(s.bug+Vector2(0,x*.47-1),x*.035)
	for d in [-1,1]:
		var o = Vector2(20*d,-21)
		var p = Vector2(25*d,-34+x)
		path(curve(o,p+Vector2(0,8),p),dark,3.)
		dot(p,3.7,dark)
		dot(p,2.,YARN)
	dot(Vector2(0,-21),22,dark)
	dot(Vector2(0,-22),20,"ad184a")
	dot(Vector2(0,-25),17,"fe4641")
	line(Vector2(0,-41),Vector2(0,-19),dark,1.5)
	for d in [-1,1]:
		dot(Vector2(d*11,-29),4.2,dark)
		argyle(Vector2(d*5,-36),2,3,MILK)
	cord(Vector2(-8,-12),Vector2(8,-12),dark,22.)
	for d in [-1,1]:
		tri([Vector2(d*3,-11),Vector2(d*13,-17),Vector2(d*11,-9)],"ff9028" if state==0 else MILK)
		tri([Vector2(d*12,-5),Vector2(d*16,-13),Vector2(d*19,-3)],MILK)
	if state == 1:
		wash(Vector2(0,-40),52,PETAL)
		for d in range(-1,2):
			line(Vector2(d*15,-46),Vector2(d*19,-56),PETAL,3.)
	reset()

func tassel(o,h,tint):
	var e = o+Vector2(h*.22*(.5+sin(t*3+o.x)),h)
	line(o,e,INK,2)
	for i in 7:
		var p = e+Vector2((i-3)*2,cos(i*3)*2)
		line(o.lerp(e,.27),p,[INK,tint,tint,MILK,tint,tint,INK][i],1.85)
	dot(o,4.,INK)
	dot(o,2.5,YARN)
	dot(o.lerp(e,.27),3.5,INK)
	dot(o.lerp(e,.27),2.2,tint)
func handwheel(o,h,col):
	dot(o,h+2,INK)
	dot(o,h,col)
	dot(o,h*.72,SOIL)
	for i in 8:
		var u = Vector2.from_angle(PI*i/4)
		line(o,o+u*h*.72,YARN,1.7)
	dot(o,h*.39,INK)
	dot(o,h*.21,MILK)
func crossing():
	if s.shortcut:
		sill(1944,1237,308)
		for x in [1944,2252]: handwheel(Vector2(x,1240),10,TEAL)
	var state = s.bridge
	if state==3:
		for d in [-1,1]:
			draw_set_transform(Vector2(1836+108*d,1012),-PI*.5*d,Vector2(d,1))
			sill(-105,0,108)
			reset()
	else:
		sill(1728,1004,216)
		for x in range(1735,1940,17):
			var f = MILK if state>0 and sin(t*39)>0 else "e9494c"
			line(Vector2(x,1006),Vector2(x+7,1017),f,4.)
		if state>0: wash(Vector2(1836,1004),121,"ff7256",.61)
	for x in [1728,1944]: handwheel(Vector2(x,1011),11,PETAL)
func latch():
	if not s.latch:
		for x in range(117,153,12):
			line(Vector2(x,575),Vector2(x,767),INK,8.)
			seam(Vector2(x,575),Vector2(x,767),YARN,4.,7.,1.)
		handwheel(Vector2(134,666),26,"f85756")
		draw_arc(Vector2(134,666),14,0,TAU,48,c(MILK),5.,true)
		dot(Vector2(134,666),10,INK)
	else: handwheel(Vector2(134,580),14,TEAL)

func bell(o,st,d):
	var rung = st.state>0
	var h = o+Vector2(0,-85)
	var pole = h+Vector2(-d*30,-26)
	if d==1:
		cord(o+Vector2(-30,35),o+Vector2(8,74),INK,8)
		cord(o+Vector2(-30,35),o+Vector2(8,74),"946046",4)
		handwheel(o+Vector2(-13,52),9,TEAL)
	else:
		var garland = curve(o+Vector2(-242,76),o+Vector2(-103,174),o+Vector2(74,76))
		path(garland,INK,3.)
		running(garland,YARN,2.,7.)
		for j in range(2,18,2):
			var p = garland[j]
			var l = 28+13*cos(j*3.6)
			patch([p-Vector2(11,1),p+Vector2(11,1),p+Vector2(6,l)],TEAL if j%4==0 else PETAL,INK,1.4)
			argyle(p+Vector2(2,l*.32),3,5,YARN)
			dot(p+Vector2(6,l),2.7,YARN)
		for x in [2148,2456]:
			for j in range(-3,4):
				var e = Vector2(x+j*3,715)
				var tip = e+Vector2(5+3*j,-24+8*abs(j)*.5)
				almond(e,tip,7,LEAF if j%2 else TEAL)
				if j%2==0: flower(tip,5,PETAL if j==0 else MILK,YARN)
	cord(pole,o+Vector2(-d*30,38),INK,9.)
	cord(pole,o+Vector2(-d*30,38),"946046",4.)
	cord(pole+Vector2(-d*6,12),h+Vector2(d*21,-14),INK,8.)
	seam(pole+Vector2(-d*6,12),h+Vector2(d*21,-14),YARN,4.,6.,1.)
	handwheel(pole+Vector2(0,12),9,TEAL)
	line(h,h+Vector2(0,-14),INK,4)
	var cloak = "04ad99" if rung else PETAL
	ribbon(pole+Vector2(d*14,10),Vector2(73,4),8,cloak,MILK)
	var swing = (.45*sin(14*st.age)*exp(-1.6*st.age)) if rung else .035*sin(t*3)
	draw_set_transform(h,swing)
	draw_arc(Vector2(0,6),8,0,TAU,30,c(INK),5.,true)
	draw_arc(Vector2(0,6),8,0,TAU,30,c(YARN),2.,true)
	var skirt = [Vector2(-26,56),Vector2(-20,45),Vector2(-17,23),Vector2(-12,15),Vector2(0,9),Vector2(12,15),Vector2(17,23),Vector2(20,45),Vector2(26,56)]
	patch(skirt,"d46b38",INK,4.)
	tri([Vector2(-18,44),Vector2(-15,23),Vector2(-10,16),Vector2(0,12),Vector2(11,18),Vector2(3,46)],"ffa82f")
	almond(Vector2(-10,38),Vector2(-6,17),6,"fff786")
	argyle(Vector2(3,32),9,14,SOIL)
	argyle(Vector2(3,32),6,11,YARN)
	argyle(Vector2(3,32),3,6,cloak)
	cord(Vector2(-22,50),Vector2(22,50),INK,11.)
	cord(Vector2(-22,49),Vector2(22,49),YARN,6.)
	seam(Vector2(-22,50),Vector2(22,50),"c5743e",2.,6.,.75)
	cord(Vector2(-25,57),Vector2(25,57),INK,7.)
	cord(Vector2(-25,56),Vector2(25,56),"ff9820",3.)
	line(Vector2(0,59),Vector2(0,84),INK,4.)
	line(Vector2(0,59),Vector2(0,84),MILK,1.6)
	tassel(Vector2(0,90),28,cloak)
	wash(Vector2(0,86),41,"fff58c",.68+.24*sin(t*5))
	dot(Vector2(0,85),12.5,INK)
	dot(Vector2(0,85),10,MILK)
	dot(Vector2(0,85),8,cloak)
	argyle(Vector2(0,85),4,6,MILK)
	reset()
	if rung and st.age<1.1:
		for j in [0.,.3]:
			var f = fposmod(st.age+j,1.1)/1.1
			draw_arc(o,12+104*f,0,TAU,96,c(MILK,1.-f),2.2,true)
func wave(st,a):
	var o = st.wave
	var ps = points(a)
	var idx = 1
	var dist = 10000.
	for j in range(1,ps.size()):
		var q = Geometry2D.get_closest_point_to_segment(o,ps[j-1],ps[j])
		if q.distance_to(o)<dist:
			dist = q.distance_to(o)
			idx = j
	var tail = PackedVector2Array([o])
	var length = 0.
	while idx>0 and length<168:
		var to = tail[-1].move_toward(ps[idx-1],168-length)
		length += to.distance_to(tail[-1])
		tail.append(to)
		idx -= 1
	if length>1:
		path(tail,c("18c396",.57),9.)
		running(tail,MILK,3.,11.)
	wash(o,87,"fff68b")
	for i in 6:
		var u = Vector2.from_angle(i*PI/3+t*5.)
		almond(o+u*6,o+u*29,9,MILK,11)
	dot(o,9,TEAL)
	argyle(o,4,7,MILK)
func lift_cords():
	if not near(934,827,Vector2(136,730)): return
	for x in [866,1002]:
		var y = s.deck.position.y
		line(Vector2(x,397),Vector2(x,y),c(SOIL,.66),2.8)
		seam(Vector2(x,397),Vector2(x,y),MILK,1.5,9,0.4)
		for j in range(523,int(y)-60,140):
			argyle(Vector2(x,j),4,9,TEAL)
			dot(Vector2(x,j+12),2.8,"ed7a38")
	var o = Vector2(934,405)
	var lanyard = curve(o+Vector2(0,-62),o+Vector2(42,-28),Vector2(1048,323))
	path(lanyard,SOIL,3.)
	running(lanyard,YARN,1.6,7.)
	var tether = curve(o+Vector2(0,-62),o+Vector2(-19,-203),Vector2(920,-20))
	path(tether,c(SOIL,.63),2.)
	running(tether,MILK,1.2,9.)
	cord(o-Vector2(68,0),o+Vector2(68,0),INK,9.)
	seam(o-Vector2(68,0),o+Vector2(68,0),YARN,5.,9.,1)
	for d in [-1,1]:
		var p = o+Vector2(68*d,0)
		handwheel(p,15,TEAL)
		path(curve(p,o+Vector2(29*d,-17),o-Vector2(0,62)),INK,4.)
		patch([o,p,o+Vector2(40*d,-18),o-Vector2(0,62)],PETAL,INK,2.)
		argyle(o+Vector2(d*19,-18),8,14,YARN)
	handwheel(o,21,"fb9b3f")
	ribbon(o+Vector2(0,-61),Vector2(82,6),8,PETAL,MILK)
func lift():
	var deck = s.deck
	var o = Vector2(deck.position.x+80,deck.position.y)
	var nest = s.nest
	var p = nest.position
	for i in 2:
		var st = s.L if i==0 else s.R
		var a = g.L.dock if i==0 else g.R.dock
		var d = -1 if i==0 else 1
		if st.state==2:
			sill(a[0],a[1],a[2])
		else:
			var hinge = Vector2(a[0]+44+44*d,a[1])
			var width = lerpf(35,87,st.hoist)
			var brace = hinge+Vector2(d*11,27)
			cord(hinge,brace,SOIL,5.)
			cord(brace,hinge+Vector2(0,35),SOIL,5.)
			draw_set_transform(hinge,d*PI*.5*(1.-st.hoist),Vector2(d,1))
			line(Vector2.ZERO,Vector2(-width,0),SOIL,11.)
			seam(Vector2.ZERO,Vector2(-width,0),PETAL,5.,7.,1.)
			reset()
			handwheel(hinge,10,PETAL)
		if st.state==2:
			wash(o+Vector2(68*d,1),39,"40f8c0",.88)
	if near(o.x,o.y,190):
		var unlocked = s.phase!="bound"
		for d in [-1,1]:
			var h = o+Vector2(d*69,0)
			var active = (s.L if d==-1 else s.R).state==2
			cord(h+Vector2(0,5),o+Vector2(0,38),INK,6.)
			cord(h+Vector2(0,5),o+Vector2(0,38),YARN,3.)
			handwheel(h+Vector2(0,-12),12,"26eab6" if active else PETAL)
			if not active:
				cord(h+Vector2(0,-12),h+Vector2(0,31),INK,7.)
				seam(h+Vector2(0,-12),h+Vector2(0,31),YARN,3.,6.,.8)
				argyle(h+Vector2(0,34),11,16,INK)
				argyle(h+Vector2(0,34),8,12,PETAL)
				argyle(h+Vector2(0,34),3,5,MILK)
			else:
				ribbon(h+Vector2(0,-16),Vector2(d*27,4),5.,"0eca9d",MILK)
		sill(o.x-80,o.y,160)
		handwheel(o+Vector2(0,30),16,"1ad5a7" if unlocked else "fa8243")
		tassel(o+Vector2(0,44),27,TEAL)
		if unlocked:
			for i in 3:
				var a = fposmod(t*1.3+i/3.,1.)
				var e = o+Vector2(0,24-a*22)
				path([e+Vector2(-6,4),e,e+Vector2(6,4)],c(MILK,1.-a),2.)
	if near(p.x+120,p.y,280): rookery(p)
	var chick = o+Vector2(-37,-12)
	if s.saved:
		var end = p+Vector2(57,-28)
		var a = clamp(s.age/1.4,0.,1.) if s.phase=="joining" else 1.
		chick = chick.lerp(end,a)+Vector2(0,-67*sin(PI*a))
	if near(chick.x,chick.y,60): fledgling(chick)

func rookery(p):
	var o = p+Vector2(145,-39)
	var tip = o+Vector2(-53,-48+sin(t*2)*3)
	if s.saved: tip += Vector2(-9,21)
	for i in 4:
		var end = o+Vector2(97+i*16,-20+sin(t*2+i)*8-i*19)
		almond(o,end,31,SOIL,62)
		almond(o,end,25,MILK,62)
		running(curve(o,o.lerp(end,.5)+Vector2(12,58),end),"d59070",1.6,7.)
	var n = curve(o+Vector2(-9,9),o+Vector2(-53,-1),o+Vector2(-35,-33))
	n.append_array(curve(n[-1],tip+Vector2(27,0),tip))
	path(n,INK,22)
	path(n,MILK,17)
	cord(o-Vector2(14,0),o+Vector2(13,0),INK,58)
	cord(o-Vector2(14,0),o+Vector2(13,0),MILK,53)
	almond(o-Vector2(22,3),o+Vector2(59,-18),45,INK,13)
	almond(o-Vector2(20,3),o+Vector2(56,-17),40,TEAL,13)
	for i in 4:
		var e = o+Vector2(i*11-6,1-i)
		almond(e,e+Vector2(18,4-i*3),8,"7fcda7",6)
	argyle(o+Vector2(3,0),5,8,YARN)
	for i in 3:
		almond(tip,tip+Vector2(30+i*10,-18-i*7+sin(t*3)*5),10,PETAL,12)
	dot(tip,17,INK)
	dot(tip,14.5,MILK)
	patch([tip+Vector2(-10,-2),tip+Vector2(-43,12),tip+Vector2(-8,7)],"ffaf37",INK,2.)
	dot(tip+Vector2(-5,-3),3.3,INK)
	dot(tip+Vector2(-4,-4),1,MILK)
	dot(tip+Vector2(3,2),3.1,"ff8f6a")
	for i in 7:
		var a = p+Vector2(36+cos(i*62)*14,-27+i*3)
		var b = p+Vector2(246+cos(i*55)*15,-22+i*4)
		var arc = curve(a,p+Vector2(137,19+i*3),b)
		path(arc,SOIL,7.)
		path(arc,["de7b40","ffb742","cd5b37"][i%3],4.)
		running(arc,YARN,1.6,10.)
	sill(p.x,p.y,256)
	for i in 10:
		var e = p+Vector2(41+i*21,-9+cos(i*53)*6)
		almond(e,e+Vector2(14,-17),9,TEAL)
		flower(e,5+i%3,PETAL if i%2 else MILK,"e59a29")
func fledgling(o):
	o += Vector2(0,sin(t*4)*1.4)
	for i in 2: almond(o+Vector2(0,-7),o+Vector2(-11+i*8,-20-i*4),7,PETAL,5.)
	dot(o,13.2,INK)
	dot(o,11.2,"ffca54")
	dot(o+Vector2(2,-1),9,MILK)
	patch([o+Vector2(8,-4),o+Vector2(18,-1),o+Vector2(9,2)],"ff992a",INK,1.65)
	dot(o+Vector2(5,-4),2.1,INK)
	dot(o+Vector2(2,0),1.9,PETAL)
	var h = -17*sin(t*24.) if s.phase=="joining" else 0.
	almond(o+Vector2(1,4),o+Vector2(-17,h),12,INK)
	almond(o+Vector2(-1,4),o+Vector2(-15,h),9,"efa436")
func dust():
	for i in 268:
		var x = fposmod(i*237.35+t*(23+i%9*10),3050)-50
		var y = i*443%1750+sin(i+t*1.75)*23-25
		if near(x,y,46):
			var o = Vector2(x,y)
			if i%7==0:
				almond(o,o+Vector2(8,5*sin(i+t*5)),4,PETAL if i%2 else YARN,3)
			else:
				argyle(o,1.6,3.+sin(t*5+i)*1.5,MILK)
