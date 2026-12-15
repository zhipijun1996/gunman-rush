extends Node2D
const SKY=[preload("res://bell/vale.png"),preload("res://bell/mill.png"),preload("res://bell/court.png")]
const LAND=preload("res://bell/bluff.png")
const FRAME=preload("res://bell/joinery.png")
const INK="171127"
const BRASS="dc8446"
const GOLD="ffda73"
const WHITE="fffee0"
var g
var t=0.0
var eye=Vector2.ZERO
func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
func v(x,y):return Vector2(x,y)
func unit(a):return Vector2.from_angle(a)
func line(a,b,c,w=1):draw_line(a,b,Color(c),w,true)
func disk(p,r,c):draw_circle(p,r,Color(c))
func rim(p,r,c,w=1):draw_arc(p,r,0,TAU,44,Color(c),w,true)
func shape(points,c):draw_colored_polygon(PackedVector2Array(points),Color(c))
func diamond(p,r,c):
	shape([p-v(0,r),p+v(.65*r,0),p+v(0,r),p-v(.65*r,0)],c)
func shine(p,r,c):
	for j in 7:disk(p,r*(1.0-j*.133),Color(Color(c),.053))
	line(p-v(r*.58,0),p+v(r*.58,0),Color(Color(c),.6),.75)
func near(p,d=100):
	return absf(p.x-eye.x)<426+d and absf(p.y-eye.y)<240+d
func sky():
	var west=1-smoothstep(1680.0,2000.0,eye.x)
	var upper=smoothstep(365.0,550.0,-eye.y)*smoothstep(410.0,666.0,eye.x)
	var layers=[1.0,1-west,upper*west]
	for i in 3:
		if layers[i]<.001 or (i==0 and max(layers[1],layers[2])>.999):continue
		var drift=[v(850,-95),v(2550,-220),v(1050,-570)][i]-eye
		var off=v(clampf(drift.x*.061,-93,93),clampf(drift.y*.043,-24,24))
		draw_texture_rect(SKY[i],Rect2(eye+off-v(520,270),v(1040,540)),false,Color(1,1,1,layers[i]))
func linewire(a,b,w=2.0):
	line(a,b,INK,w+1)
	line(a+v(.5,0),b+v(.5,0),"a66a46",w*.38)
func bolts(p,r,angle=0.0):
	disk(p,r+1,INK)
	disk(p,r,BRASS)
	disk(p,r*.84,"40213a")
	rim(p,r*.58,GOLD,1.15)
	for i in 6:disk(p+unit(angle+i*TAU/6)*r*.7,r*.086,GOLD)
	disk(p,r*.31,INK)
	diamond(p,r*.24,WHITE)
func flag(p,height,side):
	var q=p-v(0,height)
	linewire(p,q,3)
	diamond(q,6,GOLD)
	var last=q+v(0,5)
	for i in 13:
		var next=q+v(side*(i+1)*5,6+i*.40+4*sin(.55*i-4*t))
		var w=12-.65*i
		shape([last,next,next+v(0,w-.42),last+v(0,w)],"c72d34" if i%5!=2 else "871f3e")
		line(last,next,"ff8743",1.2)
		last=next
func wheel(p,r):
	if not near(p,r+12):return
	for i in [-1,1]:
		var post=p+v(r*.62*i,r*.9)
		line(p,post,INK,16)
		line(p,post,"553144",10)
		line(p,post,"a06b45",2)
	var turn=g.rotor*.36
	for i in 14:
		var a=unit(i*TAU/14+turn)
		line(p,p+a*r,INK,7)
		line(p,p+a*r,"6d3940",3)
		line(p+a*(r-9),p+a*(r+6),INK,13)
	for i in [r,r*.88]:
		rim(p,i,INK,8)
		rim(p,i-1,"a8583b",2)
	bolts(p,20,turn)
func chime(p,r,awake):
	shine(p,r*1.5,"65ffdf" if awake else GOLD)
	var a=0.12*sin(2*t) if not awake else 0
	draw_set_transform(p,a,Vector2.ONE*r/20.0)
	for entry in [[1.14,INK],[1.0,"ac572e"],[.87,"ffb341"]]:
		var s=entry[0]
		shape([v(-18,11)*s,v(-12,5)*s,v(-9,-11)*s,v(0,-17)*s,v(10,-11)*s,v(12,5)*s,v(18,11)*s],entry[1])
	shape([v(-12,6),v(-8,-10),v(0,-15),v(-3,-9),v(-4,7)],"672437")
	line(v(-14,7),v(14,7),WHITE,1.3)
	disk(v(0,13),4,INK)
	disk(v(0,13),2,GOLD)
	diamond(v(2,0),5,"7bfff3" if awake else WHITE)
	draw_set_transform(Vector2.ZERO)
func pillar(x,top,base):
	if absf(eye.x-x)>485:return
	var a=v(x,top)
	var b=v(x,base)
	if top>=base:return
	line(a,b,INK,24)
	line(a,b,"33203a",19)
	line(a-v(7,0),b-v(7,0),"846254",2)
	line(a+v(8,0),b+v(8,0),"57384e",3)
	for y in range(int(top)+12,int(base)-7,48):
		line(v(x-13,y),v(x+13,y),INK,6)
		line(v(x-12,y-2),v(x+12,y-2),"754447",1.3)
	for y in [top+6,base-6]:
		line(v(x-16,y),v(x+16,y),INK,12)
		line(v(x-15,y-4),v(x+15,y-4),BRASS,2)
		diamond(v(x,y),4,GOLD)
func scenery():
	pillar(40,-320,0)
	pillar(216,-320,0)
	pillar(408,-425,0)
	# The crown of each open arch carries its weight up to a broken viaduct.
	for key in ["lintel","choir","hush","lookout"]:
		var d=g.decks[key]
		if absf(eye.x-d.x)>d.w+455:continue
		for x in [d.x+16,d.x+d.w-16]:
			linewire(v(x,d.y),v(x,-1450),2)
			bolts(v(x,d.y-89),6)
			for j in 3:diamond(v(x,d.y-105-j*12),4,"db9f5b")
	for j in 3:
		var d=g.decks[["lintel","hush","choir"][j]]
		var a=v(d.x+18,d.y-145)
		var b=v(d.x+d.w-18,d.y-145)
		var pt=a
		for i in 17:
			var f=(i+1.0)/17
			var dst=a.lerp(b,f)+v(0,41*sin(PI*f))
			line(pt,dst,"4c3145",1.6)
			if i%3==1:
				line(dst,dst+v(0,11),INK,1)
				diamond(dst+v(0,12),4,"ffbd49")
			pt=dst
	# The same physical wheel is seen below the sanctuary on the way back.
	wheel(v(158,-94),104)
	wheel(v(1776,-78),88)
	if near(v(692,-112),350):
		var a=v(690,-295)
		linewire(v(647,-140),a,5)
		linewire(v(748,-140),a,5)
		for i in 4:
			var ang=g.rotor*.72+i*PI/2
			var u=unit(ang)
			var n=u.orthogonal()
			var corner=a+u*114
			linewire(a,corner,4)
			shape([a+u*28,corner,corner+n*29,a+u*35+n*17],"8d2f39")
			shape([a+u*36+n*3,corner+n*4,corner+n*25,a+u*38+n*13],"ffca79")
			for j in [50,80,105]:line(a+u*j,a+u*j+n*j*.25,"ab4940",2)
		bolts(a,16,t)
	var poles=[v(128,-346),v(3130,90),v(1320,-602)]
	for i in 3:
		var p=poles[i]
		if not near(p,140):continue
		for side in [-1,1]:
			var b=p+v(side*47,0)
			linewire(b,b-v(0,83),6)
			linewire(b-v(0,51),p-v(0,90),4)
			bolts(b-v(0,80),5)
		linewire(p-v(61,86),p+v(61,-86),8)
		linewire(p-v(0,86),p-v(0,57))
		chime(p-v(0,51),22,g.has([8,1,4][i]))
	for p in [v(392,0),v(736,-140),v(978,-172),v(1640,0),v(2808,90),v(404,-462),v(1860,-570)]:
		if near(p):flag(p,50,-1 if p.x<1850 else 1)
func swing():
	if abs(eye.x-2440)<720:
		var l=v(2245,-720)
		var r=v(2627,-720)
		linewire(l,r,7)
		for pos in [l,r]:
			linewire(pos,pos-v(0,500),8)
			linewire(pos,pos+v(-52,-112),4)
			linewire(pos,pos+v(52,-112),4)
		for key in ["counter","hoist"]:
			var d=g.decks[key]
			var top=l if key=="counter" else r
			var q=v(top.x,d.y-102)
			linewire(top,q,4)
			for side in [-1,1]:linewire(q,v(top.x+side*(d.w*.5-8),d.y+5))
			bolts(q,12,g.lift*7)
			bolts(top,24,g.lift*14)
		var d=g.decks.hoist
		if g.has(1):
			var a=v(r.x,d.y-57)
			if g.charge>0:
				draw_arc(a,23,-PI/2,-PI/2+TAU*g.charge,40,Color("7ffff0"),3,true)
			for i in 3:
				var b=a-v(0,9*i+fmod(t*16,9))
				var c=Color("a7fff1",.8-.18*i)
				line(b+v(-6,4),b,c,2)
				line(b,b+v(6,4),c,2)
	# Short suspension links and the hanging eaves, never solid pillars in the air.
	for key in ["sail","bins","spindle","loft","drive","head","pawl","escape","bank","sluice"]:
		var d=g.decks[key]
		if key in ["head","sail"]:
			var anchor=v(d.x+d.w*.5,d.y-260)
			for j in [-1,1]:
				linewire(anchor,v(anchor.x+j*d.w*.43,d.y-211))
			linewire(anchor,v(anchor.x,-540 if key=="head" else -554))
			bolts(anchor,8)
		if not near(v(d.x+d.w*.5,d.y),d.w*.6+280):continue
		for side in [1,-1]:
			var p=v(d.x+d.w*(.5+.43*side),d.y+6)
			var q=p-v(0,96)
			if key in ["bins","spindle","drive","sluice","bank"]:
				linewire(p,p+v(-side*8,375),7)
				linewire(p+v(-side*60,0),p+v(0,67),5)
			else:
				linewire(p,v(p.x,(-172 if key=="sail" else -82)-211 if key in ["sail","head"] else -1090),2)
				bolts(q,5)
func hwood(w):return clampf(w*.19,21,69)
func floor_piece(d):
	var x=d.x
	var y=d.y
	var w=d.w
	if not near(v(x+w*.5,y),w*.5+55):return
	var col=Color.WHITE
	if d.kind=="field":
		var h=w*.40
		var src=Rect2(15,0,2140,724)
		if d.id=="bed":src=Rect2(9,0,832,724);h=159
		if d.id=="porch":src=Rect2(745,0,1410,724);h=239
		draw_texture_rect_region(LAND,Rect2(x,y-h*.275,w,h),src)
	elif d.kind=="arch":
		var count=clampi(roundi(w/108.0),1,4)
		var src=Rect2(27,459,106+count*208,308)
		var h=clampf(w*307.0/src.size.x,92,155)
		draw_texture_rect_region(FRAME,Rect2(x,y-h*.124,w,h),src)
	elif d.kind=="lift":
		var h=w*.29
		draw_texture_rect_region(FRAME,Rect2(x,y-4,w,h),Rect2(26,853,1202,365))
		for j in [-1,1]:
			var a=v(x+w*(.5+j*.43),y+11)
			diamond(a,4,"fffde3" if not g.has(1) else "85fffa")
		if d.id in ["return","echo","link"]:
			for j in [-1,1]:
				var p=v(x+w*(.5+j*.44),y+9)
				linewire(p,p-v(0,810),1)
				bolts(p,6)
	else:
		var n=clampi(roundi(w/78),1,5)
		var h=clampf(w*281.0/(122+204*n),38,104)
		draw_texture_rect_region(FRAME,Rect2(x,y-h*.059,w,h),Rect2(26,102,min(1200,136+204*n),287),col)
	if d.kind in ["wood","rail"]:
		for offset in [6,w-6]:
			linewire(v(x+offset,y+2),v(x+offset,y+hwood(w)),6)
			bolts(v(x+offset,y+4),4)
	line(v(x+1,y),v(x+w-1,y),"fff6c0",1.7)
	for edge in [x+2,x+w-2]:
		line(v(edge,y+1),v(edge,y+5),"ffc860",2)
func saw():
	if not g.has(2) and near(g.LOCK):
		linewire(g.LOCK,g.LOCK-v(0,340),3)
		shine(g.LOCK,36,"ffa733")
		bolts(g.LOCK,19,t)
		diamond(g.LOCK,10,GOLD)
		diamond(g.LOCK,6,WHITE)
	var p=g.saw
	if not near(p,220):return
	linewire(v(903,-264),p,4)
	bolts(v(903,-264),13,t)
	if not g.has(1):
		for i in 8:
			var u=unit(i*PI/4+t*3.2)
			var n=u.orthogonal()
			shape([p+u*12-n*7,p+u*28+n*10,p+u*16+n*7],INK)
			line(p+u*15-n*4,p+u*27+n*9,"ff4337",2.6)
			line(p+u*17-n*1,p+u*25+n*8,"ffdf81",1.1)
		bolts(p,16,t*3)
		diamond(p,8,"ff4226")
func enemy(b):
	var p=b.unit.position
	if not near(p,380):return
	if b.warn>0:
		for i in 12:
			var q=p.lerp(b.aim,(i+fmod(t*5,1))/12.0)
			disk(q,1.7,"ff5534")
		rim(b.aim,14,"ff4a3e",2)
		shine(p,44,"ff4120")
	var accent="ff4539" if b.dive or b.warn else "ffa23c"
	draw_set_transform(p,-.24 if b.dive else .0,Vector2(b.face,1))
	var wing=sin(t*17+b.id)*8
	for j in [-1,1]:
		for i in 3:
			var tip=v(j*(32-6*i),-16+i*10+wing)
			var a=v(5*j,2+i*3)
			shape([a,tip,v(j*(23-5*i),i*8+wing),a+v(0,4)],INK)
			line(a,tip,accent,1.6)
	disk(v(0,0),13,"fffbea" if b.hit>0 else INK)
	for j in [-1,1]:
		shape([v(2*j,-6),v(14*j,-19),v(11*j,0)],INK)
		line(v(j,-7),v(j*13,-15),GOLD,1.2)
		diamond(v(6*j,-2),4,"ff4921")
		disk(v(6*j,-2),1.5,WHITE)
	diamond(v(0,8),5,GOLD)
	draw_set_transform(Vector2.ZERO)
func _draw():
	t=g.age
	eye=g.cam.position
	sky()
	scenery()
	swing()
	for d in g.decks.values():floor_piece(d)
	saw()
	for i in g.L.SEEDS.size():
		if g.seeds&(1<<i):continue
		var p=g.L.SEEDS[i]+v(0,sin(t*3+i)*3)
		shine(p,25,"66fff1")
		diamond(p,13,INK)
		diamond(p,10,"43ffe5")
		diamond(p,6,WHITE)
	for o in g.birds:
		if not g.dead&(1<<o.id):enemy(o)
	if g.rip>.09:
		rim(g.pulse,(1.01-g.rip)*109,Color("fffdb2",g.rip*.9),2)
		for i in 14:
			var p=g.pulse+unit(i*.45)*(1-g.rip)*(48+i*6)
			diamond(p,4*g.rip,WHITE)
	if g.invul>0:rim(g.player.position,21,Color("ff563f",.55+.34*sin(42*t)),1.7)
	for i in 82:
		var p=v(fposmod(823*i+45*t-eye.x*.76,886)-443,fposmod(i*193-10*t+sin(t+i)*6-eye.y*.74,493)-246)+eye
		line(p,p+v(2+i%5,-1.5),Color("fff29b",.48+.4*sin(i+3*t)),1.2)
	if not g.has(4):
		for i in 32:
			var a=v(492+fposmod(i*131,170),-fposmod(t*141+13*i,262)+52)
			line(a,a+v(1,7+i%17),Color("ffffc7",.44),1)
