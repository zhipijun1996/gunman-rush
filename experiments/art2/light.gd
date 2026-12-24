extends Node2D
## Three paint planes. All coordinates are in the same space as the collision edges.
const INK = Color("161c43")
const SUN = Color("fff1ae")
const TIDE = Color("70ffe6")
const EMBER = Color("ffae63")
const WHITE = Color("fffbe0")
const CLEAR = Color(1,1,1,0)
var vista
var wind
var base: Array[Vector3] = []
var edges: Array[Vector3] = [] # left, right, elevation
var shadows: Array[Transform2D] = []
var lamps: Array = []
var sun: Vector2
var state: Dictionary
var view: Rect2
var air: Node2D
var shade: Node2D
var blade: Texture2D
var spill: Texture2D
var veil: Texture2D

func _add(r):
	base.append(Vector3(r[0],r[0]+r[2],r[1]))

func _setup(g):
	vista = load("res://art2/vista.gd")
	wind = load("res://art2/wind.gd")
	for poly in g.poly:
		for i in poly.size():
			var p = poly[i-1]
			var q = poly[i]
			if p[1] == q[1] and p[0]<q[0] and p[1]>0:
				base.append(Vector3(p[0],q[0],p[1]))
	for r in g.oneway: _add(r)

func _slope(x: float) -> float:
	return clampf((x-sun.x)*.00078,-.86,.86)

# Shadow receiver is offset in depth from the distant tower.
# Use exactly the same projection and soft edges in sampling and rendering.
func _canvas(u: float, v: float) -> float:
	var edge = (.13 + .29*u) - absf(v+.08*u)
	return smoothstep(.015,.29,u)*(1.-smoothstep(.81,1.,u))*smoothstep(-.27,.16,edge)

func _shade_at(p: Vector2) -> float:
	var a = 0.
	for e in edges:
		var d = p.y-e.z
		if d<=0 or d>=295: continue
		var x = p.x-_slope((e.x+e.y)*.5)*d
		var depth = minf(e.y-x,x-e.x)
		a = maxf(a,smoothstep(-7.,9.,depth)*(1.-d/295.))
	for xf in shadows:
		if p.distance_squared_to(xf.origin)>150000.: continue
		var local = xf.affine_inverse()*p
		a = maxf(a,_canvas(absf(local.x),signf(local.x)*local.y))
		a = maxf(a,_canvas(absf(local.y),-signf(local.y)*local.x))
	return a

# Light cannot penetrate an intervening platform.
func _exposure(p: Vector2, lamp: Array) -> float:
	var source: Vector2 = lamp[0]
	var dist = p.distance_to(source)
	if dist>=lamp[1]: return 0.
	for e in edges:
		if e.z<=minf(source.y,p.y)+1 or e.z>=maxf(source.y,p.y)-1: continue
		var x = lerpf(p.x,source.x,(e.z-p.y)/(source.y-p.y))
		if x>e.x and x<e.y: return 0.
	return pow(1.-dist/lamp[1],1.55)*lamp[2]

func sample(g: Dictionary, s: Dictionary) -> Color:
	if not s.get("lit",true): return Color.WHITE
	if not vista: _setup(g)
	sun = vista.sun(s)
	edges.assign(base)
	lamps.clear()
	shadows.clear()
	for i in 2:
		var pose: Transform2D = vista.mill_pose(i,s)
		var origin = pose.origin + Vector2(-147 if i==1 else -57,252)
		var xf = Transform2D(pose.x*1.63,pose.y*1.63,origin)
		shadows.append(xf)
	var deck: Rect2 = s.deck
	var nest: Rect2 = s.nest
	for r in [deck,nest]: edges.append(Vector3(r.position.x,r.end.x,r.position.y))
	if s.bridge!=3: edges.append(Vector3(g.bridge[0][0],g.bridge[1][0],g.bridge[0][1]))
	if s.shortcut:
		for r in g.shortcut: edges.append(Vector3(r[0],r[0]+r[2],r[1]))
	for side in ["L","R"]:
		var b = s[side]
		var pos = Vector2(g[side].bell[0],g[side].bell[1])
		var pulse = exp(-b.age*3.6)*(1.2+.62*cos(18*b.age)) if b.state else 0.
		lamps.append([pos,163.+100.*pulse,.66+pulse,TIDE if b.state else EMBER])
		if b.state==1: lamps.append([b.wave,155.,1.12,TIDE])
		if b.state==2:
			var r = g[side].dock
			edges.append(Vector3(r[0],r[0]+r[2],r[1]))
			lamps.append([deck.position+Vector2(15 if side=="L" else 145,-4),99.,.84 if s.phase=="rising" else .45,TIDE])
	var night = _shade_at(s.hero)
	var tint = Color(1.025,1.,.963).lerp(Color(.875,.938,1.04),night)
	for lamp in lamps:
		var v = _exposure(s.hero,lamp)
		tint += (Color(-.09,.15,.23,0) if lamp[3]==TIDE else Color(.095,.04,-.065,0))*minf(v,1.)
	return tint

func _map(kind: int) -> Texture2D:
	var img = Image.create(96,96,false,Image.FORMAT_RGBA8)
	for y in 96:
		for x in 96:
			var u = x/95.
			var v = y/95.
			var a: float
			if kind==0:
				a = _canvas(u,2*v-1)
			elif kind==1:
				a = pow(maxf(0,1.-Vector2(u*2-1,v*2-1).length_squared()),3.5)
			else:
				a = smoothstep(0,.09,u)*(1.-smoothstep(.91,1.,u))*pow(1.-v,1.5)
			img.set_pixel(x,y,Color(1,1,1,a))
	return ImageTexture.create_from_image(img)

func _plane(z: int, paint: Callable) -> Node2D:
	var n = Node2D.new()
	n.z_index = z-z_index
	n.draw.connect(paint)
	add_child(n)
	return n

func present(_g: Dictionary, s: Dictionary) -> void:
	visible = s.get("lit",true)
	if not visible: return
	if not air:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		blade = _map(0)
		spill = _map(1)
		veil = _map(2)
		air = _plane(2,_sky)
		shade = _plane(4,_shadows)
	state = s
	view = Rect2(0,0,2950,1700) if s.atlas else Rect2(s.center-Vector2(400,225),Vector2(800,450))
	air.queue_redraw()
	shade.queue_redraw()
	queue_redraw()

func _spot(n: Node2D, p: Vector2, radius: Vector2, c: Color):
	n.draw_texture_rect(spill,Rect2(p-radius,2*radius),false,c)

func _sky():
	var t: float = state.time
	# Atmospheric depth behind the playing surface, with a cooler valley floor.
	air.draw_polygon([Vector2(-100,580),Vector2(3050,580),Vector2(3050,1750),Vector2(-100,1750)],
		[Color(INK,0),Color(INK,0),Color("6ca9ac36"),Color("6ca9ac36")])
	# Narrow clearings between moving clouds. Feather the ends, leave a sharp lit edge.
	for i in range(-13,14):
		var d = i*.115 + .036*sin(.44*t+2.7*i)
		var a = sun + Vector2(d*66,15)
		var b = a + Vector2(d,1)*1460
		var width = Vector2(43+27*cos(13.1*i),0)
		var mag = (.063+.035*sin(t*.77+i*5.2))*(.8+.2*cos(i))
		for offset in [0.,1.35]:
			var n = width*(1. if not offset else .18)
			var u = a + width*offset*.12
			var v = b + width*offset
			var c = Color(SUN,mag)
			var end = Color(SUN,0)
			air.draw_polygon([u,u+.14*n,v+n,v],[c,c,end,end])
	# Slant shafts that pass above each bank.
	for i in 16:
		var x = i*235.-280.+38*sin(i*17.-.57*t)
		var top = Vector2(x,135+110*cos(i))
		var end = top+Vector2(-.46+.075*sin(i),1.)*1370.
		if end.x+200<view.position.x or x-100>view.end.x: continue
		var h = Vector2(58.+26*cos(i*12.7),0)
		var mid = top.lerp(end,.44)
		var lit = Color(SUN,.079+.038*cos(t*.66+4.2*i))
		var dim = Color(SUN,0.)
		air.draw_polygon([top-h*.5,top+h*.5,mid+h,mid-h],[dim,dim,lit,dim])
		air.draw_polygon([mid-h,mid+h,end+h*2,end-h*2],[dim,lit,dim,dim])

func _shadows():
	for xf in shadows:
		if not view.grow(415).has_point(xf.origin): continue
		for i in 4:
			shade.draw_set_transform_matrix(xf.rotated_local(i*PI*.5))
			shade.draw_texture_rect(blade,Rect2(0,-1,1,2),false,Color(INK,.195))
	shade.draw_set_transform(Vector2.ZERO)
	for e in edges:
		var w = e.y-e.x
		if w<8 or not view.intersects(Rect2(e.x-265,e.z,w+530,300)): continue
		var a = Vector2(e.x-7,e.z+2)
		var b = Vector2(e.y+7,e.z+2)
		var delta = Vector2(_slope((e.x+e.y)*.5),1)*295
		shade.draw_polygon([a,b,b+delta,a+delta],[Color(INK,.235)],
			[Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN],veil)
		_spot(shade,(a+b)*.5+Vector2(0,15),Vector2(w*.77,20),Color(INK,.23))

func _draw():
	if not air or not visible: return
	var t: float = state.time
	for lamp in lamps:
		var p: Vector2 = lamp[0]
		if not view.grow(lamp[1]).has_point(p): continue
		_spot(self,p,Vector2.ONE*lamp[1],Color(lamp[3],lamp[2]*.175))
	for e in edges:
		if not view.intersects(Rect2(e.x-100,e.z-95,e.y-e.x+200,190)): continue
		# Moving gold glints, attenuated by the shadow of each sail.
		var n = maxi(1,ceili((e.y-e.x)/216.))
		for i in n:
			var x = lerpf(e.x,e.y,(i+.5+.34*sin(.94*t+e.x+i))/n)
			var p = Vector2(x,e.z)
			if not view.grow(108).has_point(p): continue
			var v = wind.field(x,p.y,t)*(1.-_shade_at(p-Vector2(0,2)))
			_spot(self,p,Vector2(97,52),Color(EMBER,v*.31))
			_spot(self,p,Vector2(49,5),Color(WHITE,v*.63))
		# Recompute the footprint along the real receiver as the wind front passes.
		for lamp in lamps:
			var p: Vector2 = lamp[0]
			if absf(e.z-p.y)>lamp[1] or p.y>e.z+3: continue
			var x = maxf(e.x,p.x-lamp[1])
			var end = minf(e.y,p.x+lamp[1])
			for j in range(ceili((end-x)/9.)):
				if end-x<.1: break
				var a = Vector2(x,e.z)
				var b = Vector2(minf(x+9,end),e.z)
				if b.x-a.x<.1: break
				var ca = Color(lamp[3],minf(.9,.86*_exposure(a,lamp)))
				var cb = Color(lamp[3],minf(.9,.86*_exposure(b,lamp)))
				var blank = Color(lamp[3],0)
				var fall = Vector2(0,12)
				draw_polygon([a,b,b+fall,a+fall],[ca,cb,blank,blank])
				draw_line(a,b,Color(WHITE,.5*(ca.a+cb.a)),1.85,true)
				x = b.x
	if state.floor:
		var feet: Vector2 = state.hero+Vector2(0,18)
		_spot(self,feet+Vector2(-3,1),Vector2(23,3.3),Color(INK,.78))
