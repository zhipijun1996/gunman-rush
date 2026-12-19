extends "res://art15/v4/look.gd"
## Windward gantries. The masonry is static, everything that can change is
## sampled in world space and depends only on the frame passed by the host.
const Bake = preload("res://art15/v2/bake.gd")
const Wind = preload("res://art2/wind.gd")
const AIR = "6efde3"
var flags = []

func present(geom:Dictionary,state:Dictionary)->void:
	g=geom
	s=state
	t=s.time
	if not scenery:
		z_index=5
		texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var radial=Image.create(96,96,false,Image.FORMAT_RGBA8)
		for y in 96:
			for x in 96:
				var a=Vector2(x-47.5,y-47.5).length()/48.
				radial.set_pixel(x,y,Color(1,1,1,pow(maxf(0.,1.-a),2.45)))
		halo=ImageTexture.create_from_image(radial)
		for path in ["basalt","props/meadow","crest"]:
			art[path]=load_art(path)
		scenery=get_script().new()
		scenery.art=art
		scenery.halo=halo
		scenery.layer=1
		scenery.g=g
		scenery.texture_filter=texture_filter
		add_child(scenery)
		Bake.attach(self,scenery)
		get_child(0).z_index=-2 # cached ground 3, cast shadows 4, moving parts 5
		cables(false)
	queue_redraw()

func visible_at(a,margin=90):
	return s.atlas or (abs(a.x-s.center.x)<400+margin and abs(a.y-s.center.y)<225+margin)

func _draw():
	if g.is_empty(): return
	if layer:
		rng.seed=3119
		workings()
		terrain()
		return
	pennants()
	machines()
	creatures()

func cables(paint):
	for pair in [[Vector2(132,570),Vector2(382,705)],[Vector2(382,705),Vector2(1044,356)],[Vector2(1460,413),Vector2(2388,598)],[Vector2(2388,598),Vector2(2810,548)],[Vector2(1050,370),Vector2(1140,572)],[Vector2(1450,443),Vector2(1208,572)],[Vector2(1612,1038),Vector2(2120,1035)]]:
		var a=pair[0]
		var b=pair[1]
		var path=[a]
		for i in range(1,51):
			var k=i/50.
			var v=a.lerp(b,k)+Vector2(0,a.distance_to(b)*.11*sin(PI*k))
			path.append(v)
			if not paint and i%5==0 and i<50:
				if v.x>2080 and v.x<2530: continue
				if v.x>266 and v.x<625: continue
				if v.y>462 and v.x>1000 and v.x<1320: continue
				if v.x<1740 and v.y>1000: continue
				flags.append(v)
		if paint:
			line(path,"44354cb0",1.45)
			for i in path.size(): path[i].y-=.8
			line(path,"ffe6a762",.7)

func pennants():
	var dyes=["cd5264","f8d786","30736e"]
	for i in flags.size():
		var a=flags[i]
		if not visible_at(a,60):continue
		var f=Wind.field(a.x,a.y,t)
		var pulse=sin(a.x*.17+t*5.)
		var tip=a+Vector2(-11-19*f+3*pulse,28-12*f+7*cos(i*5.)+3*sin(t*6.+i))
		var mid=a.lerp(tip,.52)+Vector2(-1,2*pulse)
		var n=(tip-a).normalized().orthogonal()
		p([a-n*4,a+n*4,mid+n*2,tip,mid-n*2],fade(dyes[i%3],.86))
		line([a+n*3,mid+n*1.4,tip],"fff1c483",.8)

func workings():
	cables(true)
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
	for a in g.oneway:
		plank(Vector2(a[0],a[1]),a[2])
	plank(Vector2(1036,572),256)
	# A pair of recessed brass chevrons below the bottom threshold.
	for y in [1671,1681]:
		var notch=[Vector2(889,y),Vector2(900,y+7),Vector2(911,y)]
		line(notch,DEEP,5.0)
		line(notch,GOLD,3.3)
		line(notch,LIGHT,1.65)
	for a in [Vector2(1045,572),Vector2(1276,572),Vector2(182,940),Vector2(2575,1050),Vector2(1468,526),Vector2(1980,1004),Vector2(2170,716),Vector2(536,810),Vector2(2453,716),Vector2(1114,1308),Vector2(1310,1308)]:
		tuft(a,39,.77)
	for a in [Vector2(1034,376),Vector2(1430,446),Vector2(1460,1060),Vector2(2262,752),Vector2(2303,752),Vector2(1220,1338),Vector2(1484,1338),Vector2(2102,1040),Vector2(142,575),Vector2(2855,550)]:
		vine(a)
	for a in [Vector2(1088,1656),Vector2(717,1656),Vector2(2718,1260),Vector2(308,1554),Vector2(2934,859),Vector2(2320,1262),Vector2(62,780)]:
		tuft(a,73,1.52)

func garden(a,b):
	var w=int(b.x-a.x)
	for i in range(w):
		var q=a+Vector2(i,0)
		var h=r(12,34)+sin(i*.042)*7
		beam(q,q+Vector2(-r(1,11),h),r(2,8),pick([TIDE,TIDE,ROCK,WET]))
		beam(q,q+Vector2(-r(1,9),h*.5),r(2,7),pick(["247165","337d67","18505a"]))
	for i in range(0,w,33):
		var q=a+Vector2(i+r(-8,8),0)
		tuft(q,r(26,48),r(.21,.44))
		if chance(.22): vine(q)
	l(a,b,"f69582",6)
	l(a,b,"fff4be",2.0)
	for i in range(0,w,3):
		var q=a+Vector2(i+r(-1.4,1.4),0)
		beam(q+Vector2(0,r(1,5)),q+Vector2(-r(-3,10),r(5,14)),r(.8,2.4),pick(["ff8279","b35569","ffbc84","ffe89c"]))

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
		sprite("props/meadow",Rect2(32,1044,1190,128),Rect2(start-Vector2(0,1),Vector2(width,33)))
		l(start+Vector2(6,1),start+Vector2(width-6,1),EDGE,1.75)

func chime(side,d):
	var info=s[side]
	var a=pt(g[side].bell)
	if visible_at(a,230):
		var active=info.state!=0
		var c=AIR if active else "ffac42"
		var f=Wind.field(a.x,a.y,t)
		var swing=sin(info.age*11)*exp(-info.age*2.)*d if active else 0.
		for i in 3:
			place(a.x-(61+i*12)*d,a.y-91+max(0,i-1)*8,.035+.10*f+.036*sin(t*3+i)+swing*.2)
			var h=41+i*7
			l(Vector2.ZERO,Vector2(0,h),DEEP,1.65)
			l(Vector2(0,h),Vector2(0,h+34),DEEP,8)
			l(Vector2(0,h+1),Vector2(0,h+32),"ab5651",5)
			l(Vector2(1,h+1),Vector2(1,h+31),GOLD,2)
			box(-2,h+2,4,1.6,EDGE)
			box(-2,h+28,4,1.8,c)
			slash(Vector2(1,h+2),Vector2(1,h+21),.85,LIGHT)
			dot(Vector2(0,h+35),1.7,DEEP)
		place(a.x,a.y-84,.024*sin(t*2)+.47*swing)
		sprite("props/meadow",Rect2(44,40,468,472),Rect2(-37,-2,74,74))
		for i in [-1,0,1]:
			var q=Vector2(i*12,39.5)
			slash(q-Vector2(0,5.4),q+Vector2(0,5.4),3.65,DEEP)
			slash(q-Vector2(0,3.8),q+Vector2(0,3.8),2.15,c)
			dot(q,1.25,LIGHT)
			if active: glow(q,16,c,.7)
		if info.age<1.2 and active:
			for j in 3:
				var u=clampf((info.age-j*.13)*1.2,0,1)
				if u>0 and u<1:
					ring(Vector2(0,53),22+u*126,fade("fffbcd",sin(u*PI)),3.-u*2.6)
		box(-3.8,66,7.6,19,DEEP)
		box(0,67,2,16,GOLD)
		# Striking shoe echoes the three cutouts in the bell skirt.
		p([Vector2(-5,70),Vector2(5,70),Vector2(13,84),Vector2(0,101),Vector2(-13,84)],DEEP)
		line([Vector2(-5,70),Vector2(-13,84),Vector2(0,101),Vector2(13,84),Vector2(5,70)],DEEP,1.3)
		slash(Vector2(0,73),Vector2(0,97),9,c)
		p([Vector2(8,83),Vector2(0,74),Vector2(-1,84),Vector2(0,93)],LIGHT)
		line([Vector2(-11,84),Vector2(0,99),Vector2(11,84)],GOLD,1.5)
		glow(Vector2(0,84),30,c,.51)
		if not active:
			for i in 2:
				var q=Vector2(d*(19+i*8+sin(t*4)*2),84)
				line([q+Vector2(6*d,-6),q,q+Vector2(6*d,6)],DEEP,5)
				line([q+Vector2(6*d,-6),q,q+Vector2(6*d,6)],LIGHT,2.35)
		reset()
	if info.state==1:
		glow(info.wave,73,AIR,.91)
		dot(info.wave,8,AIR)
		dot(info.wave,5,LIGHT)

func machines():
	var deck=s.deck
	for side in ["L","R"]:
		var info=s[side]
		var d=1 if side=="L" else -1
		chime(side,d)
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
	var bridgecolor=mix("ff4435","ffbf55",.35+.35*sin(t*18)) if s.bridge in [1,2] else co(EDGE if not s.bridge else WET)
	for i in 2:
		place(1728+i*216,1004,(PI*.5-.07)*(1-2*i) if s.bridge==3 else 0)
		for j in 6:
			var x=j*18 if i==0 else -(j+1)*18
			box(x,0,17,21,DEEP)
			box(x,0,17,4,bridgecolor)
			box(x+2,6,12,8,WET)
			box(x+2,15,12,2,TIDE)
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
	feather_lift(a+Vector2(80,0))

func feather_lift(a):
	var engaged=s.phase!="bound"
	var c=AIR if engaged else "e99f60"
	for d in [-1,1]:
		var powered=s["L" if d<0 else "R"].state==2
		var metal=AIR if powered else "c07948"
		for i in 3:
			var pos=a+Vector2(d*16,17+i*7)
			var tooth=a+Vector2(d*(59-8*i),13+i*9)
			slash(pos,tooth,6,DEEP,-d*2)
			slash(pos,tooth,3,WET,-d*2)
			slash(pos,tooth,2.0 if powered else 1.35,metal,-d*2)
		for j in 3:
			var pos=a+Vector2(d*(15+9*j),38)
			dot(pos,2.3,DEEP)
			dot(pos,1.3,EDGE)
	var centre=a+Vector2(0,24)
	oval(centre,24,23,DEEP)
	for i in 12:
		var e=Vector2.from_angle(i*TAU/12+(t*2.1 if s.phase=="rising" else 0.))
		l(centre+e*19,centre+e*22,c,3)
	wheel(centre,19)
	if engaged:
		glow(centre,48,c,.67)
		ring(centre,11,c,1.6)
		dot(centre,7,LIGHT if s.phase=="rising" else AIR)
	if s.phase=="rising":
		for j in 11:
			var f=fposmod(j*.174+t*.95,1)
			var q=centre+Vector2(cos(j*4.)*(22+41*f),f*124)
			slash(q,q+Vector2(-4,18),1.6,fade(c,sin(f*PI)))
			dot(q,2,fade(LIGHT,sin(f*PI)))


func creatures():
	var a=Vector2(1186,572)
	var flying=s.phase=="joining"
	var u=clampf(s.age/1.4,0,1) if flying else (1. if s.saved else 0.)
	var chick=(s.deck.position+Vector2(39,0)).lerp(a+Vector2(-11,-9),u)+Vector2(0,-sin(u*PI)*105)
	if visible_at(a,130):
		glow(a+Vector2(0,-26),68,"ffcb82",.33)
		sprite("props/meadow",Rect2(20,644,612,284),Rect2(a-Vector2(75,46),Vector2(150,66)),Color("cdc9e3"))
		bird(a+Vector2(19,-6),false,false)
	if visible_at(chick,70):
		if not flying: oval(chick,12,2.5,"251438bd")
		bird(chick,true,flying)
	if visible_at(s.bug): beetle()

func bird(a,small,fly):
	var angle=sin(t*2.3)*.036
	var h=sin(t*3.)*1.05
	# Parent cranes up during approach, then tucks its head to the fledgling.
	if not small:
		if s.phase=="joining": angle+=.15*sin(PI*s.age/1.4)
		elif s.saved: angle-=.10+.07*sin(t*3.3)
		place(a.x,a.y,angle)
		sprite("crest",Rect2(530,91,575,359),Rect2(-25,-53-h,88,55+h))
	else:
		if fly: angle=-.32*cos(PI*s.age/1.4)
		place(a.x,a.y,angle)
		var bounds=Rect2(-18,-30+h,34,31-h)
		for n in [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN,Vector2.UP]:
			sprite("crest",Rect2(1178,168,302,280),Rect2(bounds.position+n*1.1,bounds.size),Color("120e22"))
		sprite("crest",Rect2(1178,168,302,280),bounds)
		if fly:
			var y=sin(t*24)*14
			for i in 3:
				var target=Vector2(-24+4*i,-18+4*i+y)
				slash(Vector2(-1,-13),target,4,DEEP)
				slash(Vector2(-3,-13),target+Vector2(2,1),2.6,"7ac3b2")
	reset()

func beetle():
	var bug=s.bug
	place(bug.x,bug.y)
	var alert=s.bug_state==1
	var moving=s.bug_state>=2
	if alert: glow(Vector2(0,-19),54,"ff281d",.85)
	for i in range(-2,3):
		var q=Vector2(i*7,-8)
		var step=sin(t*27+i*3) if moving else 0
		line([q,q+Vector2(i*2,-1),q+Vector2(i*1.8+step*3,7-3*max(0,step))],DEEP,4)
	oval(Vector2(0,-19),22,16,DEEP)
	oval(Vector2(0,-26),22,15,DEEP)
	oval(Vector2(0,-27),20,13,"a83e42")
	oval(Vector2(-2,-30),17,9,"ffaa34" if s.bug_state==0 else "ff591d")
	for x in [-11,1,12]:
		dot(Vector2(x,-26),3,DEEP)
		dot(Vector2(x,-26),1,ROSE)
	l(Vector2(-22,-21),Vector2(22,-21),DEEP,5)
	l(Vector2(-22,-22),Vector2(22,-22),GOLD,2)
	for x in [-13,-6]:
		oval(Vector2(x,-15),2,3,"ff7047" if alert else EDGE)
	# Same narrow golden tread as other valid landings.
	l(Vector2(-16,-39),Vector2(16,-39),DEEP,6)
	l(Vector2(-15,-40),Vector2(15,-40),GOLD,3)
	l(Vector2(-13,-41),Vector2(13,-41),LIGHT,1.5)
	for x in [-13,13]: dot(Vector2(x,-38),1.15,EDGE)
	reset()
