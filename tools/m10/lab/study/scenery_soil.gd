extends Node2D
var grass := Node2D.new()
var solids: Array[Rect2]=[]
var ledges: Array[Rect2]=[]
var ears: Array[Vector4]=[]
var rng:=RandomNumberGenerator.new()
var time:=0.0
const FACE:=Rect2(-48,-48,896,546)

func setup(data:Dictionary):
	for v in data.get("solids",[]):
		var r:=Rect2(v[0],v[1],v[2],v[3])
		if r.has_area() and r.intersects(FACE): solids.append(r)
	for v in data.get("ledges",[]):
		var r:=Rect2(v[0],v[1],v[2],v[3])
		if r.has_area() and r.intersects(FACE): ledges.append(r)
	grass.draw.connect(sway)

func wind(t:float):
	time=t
	grass.queue_redraw()

func u(a:float,b:float) -> float:
	return rng.randf_range(a,b)

func pick(choices:Array) -> Color:
	return Color(choices[rng.randi()%choices.size()])

func poly(v:Array,c:Array):
	draw_polygon(PackedVector2Array(v),PackedColorArray(c))

func box(r:Rect2,a:String,b:String):
	var s:=r.position
	var e:=r.end
	poly([s,Vector2(e.x,s.y),e,Vector2(s.x,e.y)],[Color(a),Color(a),Color(b),Color(b)])

# Push each side slightly outside its rectangle, then subtract the cover of
# neighbouring solids. A stack has one crust, even if only half is exposed.
func boundary(r:Rect2,k:int) -> Array[Vector2]:
	var horiz:=k%2==0
	var probe:float=[r.position.y-.01,r.end.x+.01,r.end.y+.01,r.position.x-.01][k]
	var visible:=r.intersection(FACE)
	var spans:Array[Vector2]=[Vector2(visible.position.x,visible.end.x) if horiz else Vector2(visible.position.y,visible.end.y)]
	for other in solids:
		if horiz:
			if probe<other.position.y or probe>=other.end.y: continue
		elif probe<other.position.x or probe>=other.end.x: continue
		var low:=other.position.x if horiz else other.position.y
		var high:=other.end.x if horiz else other.end.y
		for i in range(spans.size()-1,-1,-1):
			var s:=spans[i]
			if low>=s.y or high<=s.x: continue
			spans.remove_at(i)
			if s.x<low: spans.append(Vector2(s.x,low))
			if s.y>high: spans.append(Vector2(high,s.y))
	return spans

func _draw():
	rng.seed=51811
	ears.clear()
	for r in solids: basalt(r.intersection(FACE))
	for side in [2,1,3,0]:
		for r in solids:
			for segment in boundary(r,side):
				var n:=segment.y-segment.x
				match side:
					0: rim(Vector2(segment.x,r.position.y),n,r.size.y)
					2:
						var h:=minf(4,r.size.y*.3)
						box(Rect2(segment.x,r.end.y-h,n,h),"11122577","080a1f")
					_: flank(r.end.x if side==1 else r.position.x,segment.x,n,minf(13,r.size.x*.4),1 if side==1 else -1)
	for r in ledges: copper(r)

func basalt(r:Rect2):
	box(r,"0f1428","090a1c")
	var slope:=Vector2(-.71,1)
	for i in int(r.get_area()/680):
		var p:=r.position+Vector2(u(0,r.size.x),u(0,r.size.y))
		var length:=minf(u(19,103),minf((r.end.x-p.x)/.71,p.y-r.position.y))
		var w:=minf(u(12,40),minf(r.size.x-(p.x-r.position.x)-.71*length,p.x-r.position.x))
		if length<5 or w<3: continue
		var b:=p-slope*length
		var a:=p.lerp(b,u(.14,.38))-Vector2(w,0)
		var d:=p.lerp(b,u(.55,.92))+Vector2(w,0)
		var c:=pick(["1e3045","203048","192338","1d1f3a","17192f","0d1126","070a1b"])
		poly([p,a,b,d],[c.darkened(.48),c,c.darkened(.33),c.darkened(.38)])
		if i%3==0:
			draw_line(a,b,Color("50708145"),.8,true)
		for j in 5:
			var q:=a.lerp(d,u(.1,.8))
			draw_line(q,q.lerp(b,u(.25,.98)),Color("8c9da211"),u(.4,1.3),true)

func flank(x:float,y:float,n:float,w:float,dir:int):
	var pos:=Vector2(x,y)
	var dy:=0.0
	while dy<n:
		var l:=minf(u(6,23),n-dy)
		var a:=pos+Vector2(0,dy)
		var b:=a+Vector2(0,l)
		var c:=pick(["173046","112c40","23535a","204455"]) if dir<0 else pick(["17142a","1a243b","17182e"])
		var d:=a+Vector2(-dir*u(.26,1)*w,l*u(.11,.84))
		poly([a,b,d],[c,c.darkened(.3),c.darkened(.59)])
		dy+=l
	var width:=minf(1.4,w*.36)
	var q:=pos-Vector2(dir*width*.5,0)
	draw_line(q,q+Vector2(0,n),Color("142237"),width)

func copper(r:Rect2):
	var p:=r.position
	var w:=r.size.x
	var h:=r.size.y
	var q:=r.end
	draw_rect(r,Color("22192b"))
	if h<=2 or w<4: return
	var inside:=Rect2(p+Vector2(1,0),Vector2(w-2,h-1))
	box(inside,"fff4c2","924744")
	box(Rect2(inside.position+Vector2(0,h*.48),Vector2(w-2,h*.52-1)),"a35a49","46243b")
	draw_rect(Rect2(p+Vector2(1,0),Vector2(w-2,minf(h*.22,1.6))),Color("fffad2"))
	for x in range(11,int(w)-6,14):
		var a:=p+Vector2(x,0)
		draw_line(a,a+Vector2(0,h-1),Color("72343ac7"),1.3)
		draw_line(a+Vector2(1,.4),a+Vector2(1,h*.5),Color("ffdf9b"),1)
	var radius:=minf(h*.48,minf(w*.24,4.5))
	for x in [p.x+radius+.2,q.x-radius-.2]:
		var at:=Vector2(x,p.y+h*.5)
		draw_circle(at,radius,Color("2d2132"))
		draw_circle(at,radius*.71,Color("995e4a"))
		draw_circle(at,radius*.49,Color("eed89e"))
		draw_circle(at-Vector2.ONE*radius*.16,radius*.22,Color("ffffd9"))

func leaf(at:Vector2,to:Vector2,w:float,bend:float,base:Color,lit:Color):
	var mid:=at.lerp(to,.52)+Vector2(bend,0)
	var side:=Vector2(w,0)
	poly([at,mid-side,to,mid+side],[base,base.lerp(lit,.72),lit,base])

func vine(p:Vector2,h:float):
	var phase:=u(0,TAU)
	var freq:=u(.07,.16)
	var shine:=pick(["eb7777","db9b70","dfba79"])
	var last:=p
	for i in range(3,int(h),4):
		var a:=p+Vector2(sin(i*freq+phase)*2-i*.19,i)
		draw_line(last,a,Color("223448"),1.2,true)
		var dir:=1 if i%8==3 else -1
		var tip:=a+Vector2(dir*u(3,6)-1.5,u(5,9))
		leaf(a,tip,2.4,.9*dir,Color("0a202d"),pick(["25545a","25665f","20405a"]))
		if rng.randf()<.19:
			var here:=tip-Vector2(0,1)
			poly([here-Vector2(0,4),here+Vector2(-2,0),here+Vector2(1.6,.8)],[Color("4f3745"),shine,shine.darkened(.2)])
		last=a

func tuft(p:Vector2,size:float):
	for j in 24:
		var root:=p+Vector2(u(-8,8),1)
		var height:=u(.22,1.0)*size
		var dx:=u(-1.3,.25)*height
		var tint:=pick(["215b58","215364","336d5d","ad6567","98505b","234353"])
		var tip:=root+Vector2(dx,-height)
		leaf(root,tip,u(.5,1.8),u(.2,2.8),Color("162331"),tint)
		if j%3==0:
			ears.append(Vector4(root.x,root.y,dx,height))

func rim(p:Vector2,w:float,h:float):
	var d:=minf(12,h*.81)
	box(Rect2(p,Vector2(w,d)),"c58479","173049")
	var x:=4.0
	while x<w-4 and h>8:
		var length:=minf(h-.5,u(10,23)+4*sin(.14*x)+3*cos(.059*x))
		var s:=p+Vector2(x,1)
		for j in 4:
			var origin:=s+Vector2(u(-2,2),0)
			var hue:=pick(["10263a","18354c","0a2838","205564","17425a"])
			var to:=s+Vector2(maxf(-x,u(-9,1)),u(.42,.94)*length)
			leaf(origin,to,u(.8,2.4),.5,Color("254a51"),hue)
		x+=u(2,4)
	x=u(18,91)
	while x<w-28 and h>27:
		for i in rng.randi_range(2,4):
			vine(p+Vector2(x+i*7,2),minf(u(20,65),h-8))
		x+=u(70,210)
	x=u(20,47)
	while x<w-24:
		tuft(p+Vector2(x,0),u(11,24))
		x+=u(95,203)
	var lip:=minf(4.7,h)
	box(Rect2(p,Vector2(w,lip)),"fff9bc","de807a")
	x=2
	while x<w-2:
		var a:=p+Vector2(x,u(.6,2.8))
		var depth:=minf(u(2,8),p.y+h-a.y)
		if depth>.6:
			leaf(a,a+Vector2(maxf(-x,u(-5,0)),depth),u(.4,1.4),.2,pick(["fff6b5","ffd18e","e28578","e19f72"]),pick(["254651","943f54","21555a"]))
		if x>6 and x<w-4:
			var color:=pick(["175054","204350","6e5556","497465"])
			var root:=a+Vector2(0,1)
			leaf(root,root+Vector2(u(-4,1),-u(3,8)),u(.54,1.3),.5,color,color.lightened(.1))
			if rng.randf()<.23:
				ears.append(Vector4(root.x,root.y,-u(2,5),u(4,10)))
		x+=u(1.5,5.3)
	draw_rect(Rect2(p,Vector2(w,minf(1,h))),Color("fffac7d8"))

func sway():
	for e in ears:
		var root:=Vector2(e.x,e.y)
		var gust:=.18*sin(time*3.2+.035*e.x)+.11*sin(time*4.1+e.x*.094+e.z)
		var tip:=root+Vector2(e.z+e.w*gust,-e.w*(.89+.34*gust))
		var middle:=root.lerp(tip,.53)+Vector2(1.85,-.6)
		grass.draw_polyline(PackedVector2Array([root,middle,tip]),Color("224047"),.95,true)
		if e.w>9:
			grass.draw_line(middle.lerp(tip,.48),tip,Color("f4897d"),1.7,true)
			grass.draw_line(middle.lerp(tip,.74),tip,Color("ffe5a3"),.85,true)
