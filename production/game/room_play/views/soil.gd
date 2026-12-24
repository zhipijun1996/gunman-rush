extends Node2D
var bounds: Rect2
var backing_posts: bool
var contours: Array[PackedVector2Array]
var solids: Array[Rect2] = []
var wood: Array[Rect2] = []
var bridges: Array[Rect2] = []
var stems: Array[Vector3] = []
var rng := RandomNumberGenerator.new()
var grass: Node2D
var wind_clock := 0.0
var field: Rect2


func rect(v:Array) -> Rect2:
	return Rect2(v[0],v[1],v[2],v[3])

func setup(data:Dictionary):
	bounds = FixedWorldProvider.rect(data.bounds)
	backing_posts = data.view == "meadow"
	contours = preload("../terrain.gd").contours(data)
	var items:Array=data.get("solids",[])
	var timber_ids:Array[int]=[]
	for value in data.get("timber",[]): timber_ids.append(int(value))
	for i in items.size():
		var box:=rect(items[i])
		if not box.has_area(): continue
		solids.append(box)
		if i in timber_ids: wood.append(box)
	for v in data.get("ledges",[]): bridges.append(rect(v))
	grass = Node2D.new()
	add_child(grass)
	grass.draw.connect(sway)

func wind(now: float, view: Rect2):
	wind_clock = now
	field = view.grow(25)
	grass.queue_redraw()

func sway():
	for s in stems:
		var p := Vector2(s.x,s.y)
		if not field.has_point(p): continue
		var breeze := .38+.27*sin(wind_clock*3.4-s.x*.032+s.y*.019)+.14*cos(wind_clock*4.3-s.x*.085)
		var end := p + Vector2(s.z*breeze,-s.z*(1-.26*breeze))
		var joint := p.lerp(end,.57)-Vector2(1,1)
		grass.draw_polyline(PackedVector2Array([p,joint,end]),Color("96a346"),1.2)
		grass.draw_line(end,end.lerp(joint,.63),Color("fff2ac"),1.8)

func strip(p:Vector2, w:float, h:float, c:String):
	if w>0 and h>0: draw_rect(Rect2(p,Vector2(w,h)),Color(c))

func pill(p: Vector2, w: float, h: float, c: String):
	draw_colored_polygon(PackedVector2Array([p,p+Vector2(w*.23,-h*.69),p+Vector2(w*.69,-h),p+Vector2(w,-h*.5),p+Vector2(w*.81,0)]),Color(c))

func next(a: int,b: int)->int:
	return rng.randi_range(a,b)

func free_runs(rect: Rect2,side: int) -> Array[Vector2]:
	var h := side==0 or side==2
	var start := rect.position.x if h else rect.position.y
	var stop := rect.end.x if h else rect.end.y
	if h:
		start=maxf(0,start)
		stop=minf(bounds.size.x,stop)
	if stop<=start: return []
	var runs: Array[Vector2] = [Vector2(start,stop)]
	var sample: float = [rect.position.y-.25,rect.end.x+.25,rect.end.y+.25,rect.position.x-.25][side]
	if not h and (sample <= 0 or sample >= bounds.size.x): return []
	for r in solids:
		var lo := r.position.x if h else r.position.y
		var hi := r.end.x if h else r.end.y
		if h and (sample<r.position.y or sample>=r.end.y): continue
		if not h and (sample<r.position.x or sample>=r.end.x): continue
		for j in range(runs.size()-1,-1,-1):
			var a := runs[j]
			if lo>=a.y or hi<=a.x: continue
			runs.remove_at(j)
			if lo>a.x: runs.append(Vector2(a.x,lo))
			if hi<a.y: runs.append(Vector2(hi,a.y))
	return runs

func lashing(a: Vector2, b: Vector2):
	var points := PackedVector2Array()
	for i in range(11):
		var u := float(i)*.1
		points.append(a.lerp(b,u)+Vector2.DOWN*24*u*(1.0-u))
	draw_polyline(points,Color("4e3d32bd"),1.8,true)
	for i in [3,7]:
		draw_line(points[i]+Vector2(-1,-1),points[i]+Vector2(1,1),Color("bc8746"),2)

func bridge(r: Rect2):
	var p := r.position
	var w := r.size.x
	if w > (86 if backing_posts else 100):
		lashing(p+Vector2(32,9),p+Vector2(w-34,9))
	strip(p,w,8,"533c32")
	strip(p+Vector2(0,6),w,1,"855a37")
	strip(p,w,3,"bf803e")
	strip(p,w,1,"ffe09a")
	for x in range(8,int(w)-6,14):
		strip(p+Vector2(x,0),1,4,"865032")
		strip(p+Vector2(x+1,1),4,1,"ffcf75")
		strip(p+Vector2(x-6,5),9,2,"76482e")
	for x in ([1,w-7,30,w-36] if w>82 else [1,w-7]):
		var q := p+Vector2(x,0)
		strip(q,6,12,"382c2c")
		strip(q,5,7,"cb9b56")
		strip(q,5,2,"ffefaa")
		strip(q+Vector2(2,2),1,7,"725539")
		strip(q+Vector2(1,8),3,4,"956139")

func vault(shape: PackedVector2Array):
	draw_colored_polygon(shape,Color("24323f"))
	for i in shape.size()-3:
		var a:=shape[i]
		var b:=shape[i+1]
		var delta:=(b-a).normalized()
		var inner:=delta.orthogonal()
		var count:=ceili(a.distance_to(b)/58.0)
		for j in count:
			var u:=a.lerp(b,float(j)/count)
			var v:=a.lerp(b,float(j+1)/count)
			var first:=u.lerp(v,.25)+inner*next(7,21)
			var last:=u.lerp(v,.78)+inner*next(5,19)
			draw_colored_polygon(PackedVector2Array([u,v,last,first]),Color("304452"))
		draw_line(a+inner*2,b+inner*2,Color("476166"),4,true)
		draw_line(a,b,Color("72827a"),1.4,true)
func _draw():
	rng.seed = 8086
	stems.clear()
	if backing_posts:
		for r in solids:
			for run in free_runs(r,2):
				if run.y-run.x>58 and r.end.y<bounds.size.y:
					backing(Vector2(run.x,r.end.y),run.y-run.x,r in wood)
	for r in solids:
		draw_rect(r,Color("24323f"))
		if r in wood:
			planks(r)
		else:
			facets(r)
	for side in [2,1,3,0]:
		for r in solids:
			for run in free_runs(r,side):
				var length := run.y-run.x
				match side:
					0: top(Vector2(run.x,r.position.y),length,r.size.y,r in wood)
					1: strip(Vector2(r.end.x-3,run.x),3,length,"536364")
					2: strip(Vector2(run.x,r.end.y-4),length,4,"182737")
					3: strip(Vector2(r.position.x,run.x),3,length,"44595b")
	for r in bridges:
		bridge(r)
	for shape in contours: vault(shape)

func top(p:Vector2,w:float,h:float,timber:bool):
	if timber:
		strip(p,w,minf(h,10),"815944")
		strip(p,w,minf(h,4),"c38f5c")
		strip(p,w,1.5,"ffd88b")
		for i in range(8,int(w)-4,38):
			strip(p+Vector2(i,3),2,6,"583e38")
			strip(p+Vector2(i+2,2),1,6,"d4a768")
		return
	var dx:=0.0
	while dx<w-10 and h>22:
		var length:=minf(next(16,48),w-dx)
		pill(p+Vector2(dx,next(10,13)),length,-next(5,13) if h>30 else 4,"31464a")
		pill(p+Vector2(dx,next(14,18)),length,next(7,12),"465b49")
		dx+=length
	strip(p,w,minf(h,12),"3c5549")
	strip(p,w,minf(h,9),"71804c")
	strip(p,w,minf(h,5),"bac264")
	strip(p,w,2,"fff1a1")
	var x := 5
	while x < w-6:
		var s := p+Vector2(x,1)
		if next(1,4)==1: stems.append(Vector3(s.x,s.y,next(8,14)))
		for i in 3:
			var tip := s+Vector2(next(-2,7),-next(2,6))
			var color := ["98aa45","bac452","e1d968","7d9b4a"][next(0,3)] as String
			draw_line(s+Vector2(next(-2,2),1),tip,Color(color),1.8)
		x+=next(4,14)

func facets(r:Rect2):
	var box:=r.intersection(Rect2(0,0,bounds.size.x,ceilf(bounds.size.y)+int(backing_posts)))
	for i in int(box.get_area()/2700):
		var p:=box.position+Vector2(rng.randf()*box.size.x,rng.randf()*box.size.y)
		var w:=minf(box.end.x-p.x,next(18,128))
		var h:=minf(p.y-box.position.y,next(7,38))
		if w<10 or h<5: continue
		pill(p,w,h,"2a3945" if next(0,1) else "1f2e3c")
		if h>20:
			pill(p+Vector2(w*.25,-h*.27),w*.55,h*.35,"263541")

func planks(r:Rect2):
	var h:=minf(70,r.size.y)
	var p:=r.position
	var w:=r.size.x
	strip(p,w,h,"43393a")
	for j in range(11,int(h)-2,18):
		strip(p+Vector2(0,j),w,2,"302e37")
		strip(p+Vector2(0,j+2),w,2,"574643")
	for x in range(14,int(w)-10,64):
		strip(p+Vector2(x,0),10,h,"302e37")
		strip(p+Vector2(x+1,0),6,h,"68524c")
		strip(p+Vector2(x+1,0),2,h,"8e6c54")
		for y in [13,h-8]:
			strip(p+Vector2(x+2,y),4,3,"3d3537")
			strip(p+Vector2(x+2,y),3,1,"c2a078")
	if r.size.y>h:
		facets(Rect2(p+Vector2(0,h),Vector2(w,r.size.y-h)))


func backing(p:Vector2,w:float,timber:bool):
	# Supports are recessed behind the path. They never get a gameplay lip.
	var c:=Color("725e56a4") if timber else Color("526b77a6")
	var b:=p+Vector2(w*.5,0)
	var radius:=minf(w*.16,42.0)
	var a:=b-Vector2(radius,0)
	var z:=b+Vector2(radius,0)
	var d:=Vector2(0,bounds.size.y+1-p.y)
	draw_colored_polygon(PackedVector2Array([a,z,z+d,a+d]),c)
	draw_colored_polygon(PackedVector2Array([p+Vector2(4,0),a,a+Vector2.DOWN*radius]),c)
	draw_colored_polygon(PackedVector2Array([p+Vector2(w-4,0),z,z+Vector2.DOWN*radius]),c)
	draw_line(a,a+d,Color("6b777e86"),3)
	draw_line(z,z+d,Color("d9c4998a"),3)
