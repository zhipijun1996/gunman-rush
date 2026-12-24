extends Node2D
# Isolated shot receiver. Simulation advances before the player's movement.
signal dew_reached(index: int, cycle: int)
var world: Node
var hero: PlayerMotor
var buds: Array[Vector2] = []
var floors: Array[StaticBody2D] = []
var base: float
var gap: int
var life: int
var width: float
var solid: bool
const READY := 12
const WILT := 15
var origin := -1
var age := -1
var cycle := 0
var changes: Array = []
var last := -1
var landing := -100
var time := 0
var armed := true
var waiting := -1

func setup(lab,player,_ctrl,_policy,novel):
	world = lab
	hero = player
	z_index = -3
	process_physics_priority = 1200
	base = novel.base
	gap = int(novel.gap)
	life = int(novel.life)
	width = novel.width
	solid = novel.get("solid",true)
	for xy in novel.buds:
		var p := Vector2(xy[0],xy[1])
		var bud := StaticBody2D.new()
		bud.set_meta("bell",buds.size())
		bud.collision_layer = 8
		bud.collision_mask = 0
		bud.position = p+Vector2(0,12)
		var ring := CollisionShape2D.new()
		ring.shape = CircleShape2D.new()
		ring.shape.radius = 14.0
		bud.add_child(ring)
		add_child(bud)
		var floor_body := StaticBody2D.new()
		floor_body.add_to_group("one_way_platform")
		floor_body.collision_layer = 0
		floor_body.collision_mask = 0
		floor_body.position = p+Vector2(0,4)
		var ledge := CollisionShape2D.new()
		ledge.name = "CollisionShape2D"
		ledge.shape = RectangleShape2D.new()
		ledge.shape.size = Vector2(width,8)
		ledge.one_way_collision = true
		floor_body.add_child(ledge)
		add_child(floor_body)
		buds.append(p)
		floors.append(floor_body)
	# _process would run after the host observer.
	get_tree().physics_frame.connect(before_step)
	world.set_meta("extra_trace",{})

func mechanism_shot(context:Dictionary) -> bool:
	var body = context.collider
	if not body.has_meta("bell") or context.source_faction != "player": return false
	var index := int(body.get_meta("bell"))
	if not armed:
		changes.append(["locked",index])
		return false
	waiting = index
	armed = false
	changes.append(["hit",index,int(context.shot_id)])
	return true

func elapsed(i:int) -> int:
	return age - gap*absi(i-origin) if origin>=0 else -1

func before_step():
	time += 1
	if waiting >= 0:
		origin = waiting
		waiting = -1
		cycle += 1
		age = 0
	elif origin>=0:
		age += 1
	if origin<0: return
	for i in buds.size():
		var n := elapsed(i)
		if n==0:
			dew_reached.emit(i, cycle)
			changes.append(["dew",i])
		elif n == READY:
			floors[i].collision_layer = 1 if solid else 0
			changes.append(["open",i])
		elif n == READY+life:
			floors[i].collision_layer = 0
			changes.append(["drop",i])
		elif n == READY+life+WILT:
			changes.append(["shut",i])
	if age>=gap*maxi(origin,buds.size()-1-origin)+READY+life+WILT:
		origin = -1
		age = -1
		armed = true
		changes.append(["rearm"])

func _physics_process(_delta):
	var standing := -1
	var opened := []
	for i in buds.size():
		if floors[i].collision_layer == 1: opened.append(i)
	if hero.grounded_contact():
		for k in hero.get_slide_collision_count():
			var touch := hero.get_slide_collision(k)
			if touch.get_normal().y < -0.7:
				standing = floors.find(touch.get_collider())
				break
	if standing != last:
		if last>=0: changes.append(["leave",last])
		if standing>=0:
			changes.append(["step",standing])
			landing = time
		last = standing
	world.set_meta("extra_trace",{"cycle":cycle,"origin":origin,"age":age,"standing":standing,"open":opened,"events":changes})
	changes=[]
	if world.get_meta("capture"): queue_redraw()

const Bell := preload("res://study/scenery_bell.gd")
const INK := Color("19172a")
const SEA := Color("225664")
const LEAF := Color("449281")
const DEW := Color("61ffdb")
const LIGHT := Color("fff6ba")
const GOLD := Color("ffbd60")
const RUST := Color("c57945")

func shape(points:Array,color:Color,edge:float=0):
	var p := PackedVector2Array(points)
	draw_colored_polygon(p,color)
	if edge>0:
		p.append(p[0])
		draw_polyline(p,INK,edge,true)

func leaf(p:Vector2,v:Vector2,w:float,hue:Color):
	var k:=v.orthogonal().normalized()*w
	shape([p,p+v*0.25+k*0.8,p+v*0.6+k,p+v,p+v*0.54-k*0.55,p+v*0.22-k*0.45],hue,1.35)
	shape([p+v*0.04,p+v*0.35+k*0.4,p+v*0.92,p+v*0.3-k*0.18],hue.lightened(.34))

func stem(i:int):
	var p:=buds[i]+Vector2(0,17)
	var d:=(base-p.y)
	var v:=Vector2(-14 if i%2 else 11,0)
	var b:=p+Vector2(0,d)+v
	var stem_line:=PackedVector2Array()
	for j in 25:
		stem_line.append(p.bezier_interpolate(p+v*2+Vector2(0,d*.38),b-v*2-Vector2(0,d*.35),b,j/24.0))
	draw_polyline(stem_line,INK,4.4,true)
	draw_polyline(stem_line,LEAF,2.0,true)
	for j in 3:
		var s:=1 if (j+i)%2 else -1
		var k:=stem_line[23-j*6]
		leaf(k,Vector2(s*(20+sin(time*.04+i)*2),-18+5*j),5-j*.6,LEAF if not j else SEA)
		draw_circle(k,2.2,INK,true,-1,true)
		draw_circle(k,1.2,GOLD,true,-1,true)
	for j in 3:
		leaf(b,Vector2((j-1)*23-4,-12-9*(j%2)),4,SEA)

func bridge(i:int,f:float) -> Vector2:
	var a:=buds[i]+Vector2(0,19)
	var b:=buds[i+1]+Vector2(0,19)
	return a.lerp(b,f)+Vector2(0,30*sin(f*PI))

func stolon(i:int):
	var nodes:=PackedVector2Array()
	for j in 25: nodes.append(bridge(i,j/24.0))
	draw_polyline(nodes,INK,5.8,true)
	draw_polyline(nodes,SEA,3.4,true)
	draw_polyline(nodes,LEAF,1.4,true)
	for j in [7,15,18]:
		var side:=1 if (j+i)%2 else -1
		leaf(nodes[j],Vector2(11*side,7 if j==15 else -9),2.7,LEAF)
		draw_circle(nodes[j],2.2,INK,true,-1,true)
		draw_circle(nodes[j],1.2,GOLD,true,-1,true)
	if origin<0: return
	var up:=i>=origin
	var n:=elapsed(i if up else i+1)
	if n<0 or n>gap+18: return
	var front:=float(n)/gap
	var haze:=clampf((gap+18-n)/18.0,0,1)
	for k in range(16,0,-1):
		var a:float=front-k*.023
		var b:float=a+.023
		if b<0 or a>1:continue
		var v:=bridge(i,clampf(a if up else 1-a,0,1))
		var w:=bridge(i,clampf(b if up else 1-b,0,1))
		var hot:float=(1-k*.055)*haze
		draw_line(v,w,Color(DEW,.28*hot),12*hot,true)
		draw_line(v,w,Color(DEW,hot),4,true)
	if n>=gap:return
	var at:=bridge(i,front if up else 1-front)
	draw_circle(at,14,Color(DEW,.14),true,-1,true)
	draw_circle(at,8,INK,true,-1,true)
	draw_circle(at,6,DEW,true,-1,true)
	draw_circle(at-Vector2(1,1.3),3.5,Color("f3fff6"),true,-1,true)
	for j in range(1,4):
		var f:=front-.087*j
		if f<0:continue
		var mote:=bridge(i,f if up else 1-f)+Vector2(0,4*sin(j+i+time*.2)*j)
		draw_circle(mote,3.5-j*.67,DEW,true,-1,true)

func small(p:Vector2,flash:float):
	var hot:=GOLD.lerp(DEW,flash)
	shape([p+Vector2(0,-15),p+Vector2(7,-9),p+Vector2(9,1),p+Vector2(6,10),p+Vector2(0,14),p+Vector2(-7,10),p+Vector2(-9,1),p+Vector2(-6,-10)],hot,2.7)
	shape([p+Vector2(-5,-7),p+Vector2(0,-12),p+Vector2(1,2),p+Vector2(-3,6)],LIGHT)
	shape([p+Vector2(1,-10),p+Vector2(5,-7),p+Vector2(7,2),p+Vector2(1,6)],RUST.lerp(LEAF,flash))
	for s in [-1,1]:
		var side:float=s
		leaf(p+Vector2(0,12),Vector2(side*12,-18),4,SEA.lerp(LEAF,flash))
		draw_line(p+Vector2(side*5,8),p+Vector2(side*10,-1),hot,1.6,true)
	draw_circle(p+Vector2(-3,-6),1.8,Color.WHITE,true,-1,true)

func corolla(i:int):
	var p:=buds[i]
	var n:=elapsed(i)
	var ttl:=READY+life-n
	var bearing:=n>=READY and ttl>0
	var glow:=0.0
	var bend:=1.0
	if n>=0 and ttl>-WILT:
		glow=clampf(1.0-n/30.0,0,1)
		bend=1-smoothstep(.0,READY,n) if ttl>0 else smoothstep(.0,WILT,-ttl)
	var center:=p+Vector2(0,12)
	var spent:=n>=READY and ttl<=0
	var fade:=clampf((24.0-ttl)/24.0,0,1) if bearing else (1.0 if spent else 0.0)
	var tip:=DEW.lerp(GOLD,fade)
	var loaded:=last==i
	var flex:=2.2*sin(minf((time-landing)/9.0,1.0)*PI) if loaded else 0.0
	if bend<1:
		for s in [-1.0,1.0]:
			var bottom:=p+Vector2(0,17)
			var vector:=Vector2(width*.5*s,-15)
			vector=vector.rotated(1.27*s*bend)*(1.0-.7*bend)
			var c:=bottom+vector
			var color:=LEAF.lerp(RUST,fade)
			leaf(bottom,vector,8-4*bend,color)
			if bearing:
				shape([p,p+Vector2(s*width*.5,0),c+Vector2(-s*7,8+flex),p+Vector2(0,18+flex)],SEA.lerp(Color("a65337"),fade),2)
				for j in range(1,4):
					var f:=j/4.0
					draw_line(bottom+Vector2(0,flex),p+Vector2(width*.5*s*f,4),color,2,true)
				draw_line(p+Vector2(0,4),c+Vector2(0,2),tip,2,true)
	var shift:=sin(time*.062+i*2)*1.5 if bend==1 else 0.0
	center+=Vector2(shift,flex+sin(time*.043+i*1.4)*bend)
	if i==buds.size()-1:
		Bell.paint(self,center+Vector2(0,3),maxf(glow,.6 if bearing else 0.0))
	else:
		small(center,maxf(glow,.74 if bearing else 0.0))
	if bearing:
		var edge:=Vector2(width*.5,0)
		var rem:=edge*float(ttl)/life
		draw_line(p-edge,p+edge,Color(DEW,.17*(1-fade)),12,true)
		draw_line(p-edge,p+edge,INK,5,true)
		draw_line(p-edge,p+edge,Color("d39a58"),2,true)
		draw_line(p-rem,p+rem,DEW,3.3,true)
		for s in [-1.0,1.0]:
			draw_circle(p+s*rem,2.1,LIGHT,true,-1,true)
			if ttl<=24:
				var t:float=1-ttl/24.0
				var pt:Vector2=p+edge*s*(.8+.22*t)+Vector2(0,6+28*t*t)
				draw_line(pt,pt+Vector2(3*s,6),Color(GOLD,1-t),3,true)
			if loaded:
				var u:float=(time-landing)/13.0
				if u<1:
					var q:=p+Vector2(18*s+u*s*21,-24*u*(1-u))
					draw_line(q,q+Vector2(5*s,-4+6*u),Color(LIGHT,1-u),3,true)
	if n>=0 and n<22:
		var f:=n/22.0
		draw_circle(center,24+17*f,Color(DEW,.24*(1-f)),true,-1,true)
		for angle in [0,PI]:
			draw_arc(center,16+22*f,angle-1.0,angle+1.0,15,Color(DEW,1-f),3.5,true)
		for j in 6:
			var v:=Vector2.from_angle(j*TAU/6.0+.4)
			draw_line(center+v*(14+20*f),center+v*(21+22*f),Color(LIGHT,1-f),2,true)

func _draw():
	for i in buds.size(): stem(i)
	for i in buds.size()-1: stolon(i)
	for i in buds.size(): corolla(i)
