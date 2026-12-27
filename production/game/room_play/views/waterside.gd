extends "../library/bell_art.gd"
const Bell = preload("../library/bell.gd")
const Brush = preload("../library/bell_art.gd")
const Dawn = preload("dawn/room.gd")
var grain_art := preload("dawn/canal_grain.gd").new()
var foreground: Brush

const SHORE := preload("res://rooms/plains/dawn/basalt.png")
const Y:=695.7655
const NEST:=Vector2(707,Y)
var player:PlayerMotor
var room:Node
var draw_live:=false
var open:=0.
var chick:=NEST
var mode:="perch"
var age:=0
var from:=NEST
var shot_at:=-100
var muzzle:=Vector2.ZERO
var aim:=Vector2.LEFT
var art:Node2D
var leaf_zone:Rect2
var room_bounds: Rect2

func setup(lab,p,ctrl,_data):
	room=lab
	room_bounds = FixedWorldProvider.rect(_data.bounds)
	var zone:Array=_data.discover
	leaf_zone=Rect2(zone[0],zone[1],zone[2],zone[3])
	player=p
	open=1 if lab.get_meta("entry")==_data.discovery_entry else 0
	draw_live=lab.get_meta("capture")
	if not draw_live: return
	z_index=-3
	art=Node2D.new()
	art.z_index=14
	add_child(art)
	art.draw.connect(veil)
	ctrl.shoot_ability.shot_fired.connect(func(d,_serial):
		shot_at=t+1
		muzzle=ctrl.shoot_ability.last_muzzle
		aim=d)
	install_chime()
	# Preserve the original painter order. All adult birds sit in front of
	# the guide and grain sacks, behind the player's muzzle flash.
	for node in lab.get_children():
		if node is Bell:
			node.reparent(self, false)
			node.z_index = 0
	foreground = Brush.new()
	add_child(foreground)
	foreground.draw.connect(func(): foreground.flash(muzzle,aim,t-shot_at))

	# The actors also serve the study. Switch only their paint, including
	# when the first draw happens before the next physics tick.
	var backdrop := room.get_node_or_null("PlayScenery") as Dawn
	if backdrop and _data.id == "P02":
		backdrop.visibility_changed.connect(_select_brush.bind(backdrop))
		_select_brush(backdrop)

func _select_brush(backdrop: Dawn) -> void:
	dawn = backdrop.visible
	queue_redraw()
	art.queue_redraw() # The leaf cover also changes depth while the room is paused.
	for node in get_children():
		if node is Bell:
			node.dawn = dawn
			node.queue_redraw()

func phase(next:String):
	mode=next
	age=0
	from=chick

func _physics_process(_delta):
	t=room.get_meta("tick")
	var p:=player.position
	var near:=leaf_zone.has_point(p) or Rect2(352,1220,96,90).has_point(p)
	open=move_toward(open,1 if near else 0,.073 if near else .043)
	age+=1
	match mode:
		"perch":
			if p.x>=569 and p.x<=748 and p.y<690:
				phase("jump")
				ring(1.3)
		"jump":
			if age<=21:
				var k:=age/21.
				chick=NEST+Vector2(65*k,-111*k*(2-k))
			elif age<=34:
				chick=Vector2(772+152*(age-21)/13.,Y-111)
				if age==22: ring(.97)
			else:
				var k:=(age-34)/27.
				chick=Vector2(924+96*k,Y-111+111*k*k)
				if age==61:
					ring(1.48)
					phase("land")
		"land":
			if p.x>=958 and p.y<690: phase("away")
			elif p.y>740 or age>108: phase("return")
		"return":
			var k:=age/54.
			chick=from.lerp(NEST,k)-Vector2(0,146*sin(PI*k))
			if age>=54: phase("perch")
		"away":
			chick=from+Vector2(3,-4)*minf(age,128)
			if p.x<682:
				chick=NEST
				phase("perch")
	room.set_meta("detail_trace",{"parted":snappedf(open,.001),"chick":mode,"age":age})
	if draw_live:
		queue_redraw()
		art.queue_redraw()
		foreground.queue_redraw()

func husk(pos:Vector2,angle:float,a:=1.,size:=1.):
	draw_set_transform(pos,angle,Vector2.ONE*size)
	var edge:=PackedVector2Array([Vector2(-6,0),Vector2(-3,-2.6),Vector2(4,-2),Vector2(7,1),Vector2(1,2.5)])
	draw_colored_polygon(edge,Color(.42,.21,.11,a))
	draw_line(Vector2(-4,0),Vector2(4,0),Color(1,.69,.18,a),2.8,true)
	draw_line(Vector2(-1,-1),Vector2(5,0),Color(1,.99,.62,a),1.5,true)
	draw_set_transform(Vector2.ZERO)

func strand(points:Array,c:String,w:float):
	draw_polyline(PackedVector2Array(points),Color(c),w,true)

func snag(x:float,y:float,dir:int):
	var o:=Vector2(x,y)
	var end:=o+Vector2(dir*(13+sin(.071*t)*2),41)
	var run:=[o,o+Vector2(dir*11,12),end]
	strand(run,"203f43",6)
	strand(run,"69e6ce",3)
	for i in 3:
		draw_line(end,end+Vector2((i-1)*5,8+(i%2)*3),Color("276356"),1.8,true)
	draw_circle(o,6,Color("43332e"))
	for i in [-2,2]:
		draw_line(o+Vector2(i,-4),o+Vector2(i+1,5),Color("75e6cf"),2.6,true)

func warning_knot(x:int,dir:int):
	var top:=Vector2(x,Y)
	for i in 5:
		var u:=top+Vector2(dir*(4+17*i),1)
		if dir==-1: u.x-=15
		draw_rect(Rect2(u,Vector2(15,5)),Color("edb570"))
		draw_line(u+Vector2(2,1),u+Vector2(9,1),Color("ffe2a3"),1.7)
	draw_rect(Rect2(top-Vector2(6,0),Vector2(12,13)),Color("55372c"))
	for i in [-3,0,3]:
		draw_line(top+Vector2(i-1,0),top+Vector2(i+1,10),Color("ffe595"),2.1,true)
	draw_line(top+Vector2(-5,9),top+Vector2(5,4),Color("a36341"),2.4,true)
	for i in [-1,1]:
		draw_line(top+Vector2(0,12),top+Vector2(i*4,17+(i+1)*2),Color("744333"),2.5,true)

func ear_bag(field: Rect2):
	warning_knot(1680,-1)
	warning_knot(1950,1)
	for x in [1385,1963]:
		draw_sack(x, field)
	for j in 6:
		var p:=fposmod(t+12*j,135.)/119.
		if p<1.:
			var q:=Vector2(1956-22*p+9*sin(13*p+j)-238*smoothstep(.79,1.,p),755+310*p*p)
			husk(q,6*p+j,1.-smoothstep(.9,1.,p),.86)
	snag(1934,825,1)
	snag(1422,825,-1)

func draw_sack(x: float, field: Rect2) -> void:
	if dawn:
		if field.grow(50).has_point(Vector2(x,Y+40)):
			grain_art.sack(self, x, Y, t)
	else:
		_study_sack(x)
	if x>1500: return
	for i in 7:
		var u:=fposmod(t+11*i,125)/97.
		if u>1: continue
		var left_x:=1371-63*sin(u*1.8)+8*sin(u*11+i)
		var pos:=Vector2(left_x,755+312*u*u)
		husk(pos,1.6+u*5+i,clampf((1.-u)*15,0.,1.))
		if u>.925:
			draw_circle(Vector2(left_x,1067),6,Color(1,1,.54,.6*sin((u-.925)*PI/.075)))

func _study_sack(x: float) -> void:
	for side in [-1,1]:
		var start:=Vector2(x+side*34,Y+8)
		draw_line(start,Vector2(x+side*10,723),Color("553831"),3.1,true)
	draw_set_transform(Vector2(x,739),.045*sin(t*.064))
	polygon([Vector2(-16,-22),Vector2(16,-22),Vector2(11,-14),Vector2(23,1),Vector2(23,15),Vector2(14,22),Vector2(-6,22),Vector2(-12,14),Vector2(-17,20),Vector2(-25,12),Vector2(-23,1),Vector2(-10,-14)],"452e29")
	polygon([Vector2(-10,-12),Vector2(10,-12),Vector2(20,2),Vector2(19,14),Vector2(10,19),Vector2(-6,19),Vector2(-12,11),Vector2(-18,16),Vector2(-22,5)],"925035")
	draw_line(Vector2(-12,-15),Vector2(13,-15),Color("f6bb58"),3.4,true)
	draw_set_transform(Vector2.ZERO)
	grain(Vector2(x,741),.4)
	for i in 3:
		grain(Vector2(x-6+i*6,719-i*2),-.45+i*.51)

func chevron(x:float,y:float,h:float,opacity:float):
	for j in 2:
		var u:=fposmod(t/63.+j*.5,1.)
		var q:=Vector2(x,y+h*u)
		var path:=PackedVector2Array([q+Vector2(-12,-7),q,q+Vector2(12,-7)])
		draw_polyline(path,Color(.12,.26,.29,.8*sin(PI*u)*opacity),5.,true)
		draw_polyline(path,Color(1,.97,.69,sin(PI*u)*opacity),2.5,true)

func underpass():
	for i in [-1,1]:
		var a:=Vector2(1860+i*30,949)
		var b:=Vector2(1860+i*224,Y+12)
		draw_line(a,b,Color("493639b8"),3.9,true)
		draw_line(a+Vector2(5,0),b+Vector2(5,0),Color("64453199"),1.6,true)
	for i in [1906,1994]: snag(i,954,1 if i==1906 else -1)
	snag(1489,1076,1)
	snag(1695,1076,-1)
	for i in 8:
		var u:=fposmod(t+14*i,142)/119.
		if u>1: continue
		var pos:=Vector2(1503+95*sin(1.55*u)+6*sin(14*u+i),1076+355*u*u)
		husk(pos,7*u+i,.92,.88)
	for d in [-1,1]:
		for i in 18:
			husk(Vector2(1600+d*(53+(i*17)%46),1363-i*.54),i*2.31,.98,.94)
	chevron(1600,1279,109,1.)

func low_slope():
	# A gust catches torn seed floss on the lip, and carries it back west.
	for i in 2:
		var u:=fposmod(t+9*i,156.)/148.
		if u>=1: continue
		var q:=Vector2(867-446*u,905-19*sin(12*u+i*.4)+133*smoothstep(.63,1.,u))
		var a:=.4*sin(u*19+i)
		feather(q,a)
		draw_arc(q+Vector2(5,-3),5,PI,TAU,9,Color("76bfb3"),2.,true)
		draw_line(q+Vector2(10,1),q+Vector2(19+i%4,2),Color("fff6c6cb"),1.4,true)

	for i in 2:
		var u:=fposmod(t+17*i,202)/159.
		if u<1: feather(Vector2(450+12*sin(17*u+i)-74*u,Y+12+309*u),sin(19*u)+i)
	strand([Vector2(534,963),Vector2(520,976),Vector2(509,1006)],"4e392f",3.)
	for i in 3: feather(Vector2(511+(i%2)*6,1001-i*6),i+.14*sin(t*.067))
	draw_rect(Rect2(352,1266,96,145),Color("173e50"))
	if open<=0: return
	var sky:=Color(.89,1,.77,0.)
	var glow:=Color(.32,.95,.9,.86*open)
	draw_polygon(PackedVector2Array([Vector2(352,1190),Vector2(448,1190),Vector2(448,1309),Vector2(352,1309)]),PackedColorArray([sky,sky,glow,glow]))
	draw_rect(Rect2(352,1309,96,102),glow)
	chevron(400,1230,85,open)
	if open>.6:
		for i in 3:
			var u:=fposmod(t*.011+i*.333,1.)
			feather(Vector2(385+i*16+sin(u*9)*8,1212+125*u),u*5+i)

# Painted jump sequence. The first silhouette has both hands free;
# the second has the same scarf, a left-facing barrel and a separate tracer.
func runner(pos:Vector2,shooting:bool,ghost:=false):
	draw_set_transform(pos,0.,Vector2.ONE*(1.12 if ghost else 1.))
	var edge:=Color("28434b")
	var body:=Color("c0ffeb" if ghost else "fff2c9")
	var scarf:="e95f44"
	var motion:=sin(t*.18)*2.
	for path in [[Vector2(-1,1),Vector2(7,4),Vector2(1,10)],[Vector2(0,1),Vector2(-7,10),Vector2(-14,8)]]:
		strand(path,"273744",8)
		draw_polyline(PackedVector2Array(path),body,4,true)
	draw_line(Vector2.ZERO,Vector2(-2,-9),edge,14,true)
	draw_line(Vector2.ZERO,Vector2(-2,-9),body,10,true)
	draw_circle(Vector2(-3,-15),9,edge)
	draw_circle(Vector2(-3,-15),7,body)
	draw_circle(Vector2(-6,-14),3,edge)
	draw_line(Vector2(-12,-19),Vector2(-1,-20),body,2.7,true)
	polygon([Vector2(-8,-8),Vector2(2,-11),Vector2(20,-14+motion),Vector2(14,-10+motion),Vector2(19,-8+motion),Vector2(6,-8),Vector2(-6,-5)],scarf)
	if shooting:
		draw_line(Vector2(0,-3),Vector2(-14,-4),body,4.6,true)
		draw_rect(Rect2(-41,-9,29,9),edge)
		draw_rect(Rect2(-40,-8,27,6),body)
		draw_rect(Rect2(-40,-9,4,9),Color("e89748"))
		draw_line(Vector2(-15,-5),Vector2(-12,2),body,5,true)
	else:
		draw_line(Vector2(0,-4),Vector2(9,-2),body,4,true)
		draw_line(Vector2(-1,-5),Vector2(-10,-9),body,4,true)
	draw_set_transform(Vector2.ZERO)

func lesson():
	var f:=age if mode=="jump" else t%103
	var lift:=sin(PI*clampf(f/23.,0.,1.))
	var kick:=sin(PI*clampf((f-21.)/19.,0.,1.))
	var plate:=Vector2(591,759)
	for x in [-103,102]:
		draw_line(Vector2(591+x,Y+8),plate+Vector2(x,-20),Color("543630"),3,true)
	draw_set_transform(plate)
	polygon([Vector2(-129,-39),Vector2(-3,-36),Vector2(128,-39),Vector2(125,35),Vector2(28,41),Vector2(-126,36)],"452f30")
	polygon([Vector2(-126,-36),Vector2(-3,-33),Vector2(125,-36),Vector2(122,32),Vector2(28,38),Vector2(-123,33)],"aa7045")
	polygon([Vector2(-122,-32),Vector2(-3,-29),Vector2(121,-32),Vector2(118,28),Vector2(28,34),Vector2(-119,29)],"33454a")
	draw_line(Vector2(-33,-24),Vector2(-33,24),Color("a88759"),2.)
	for x in [-108,-17]:
		var c:=Vector2(x,-16)
		draw_circle(c,10,Color("ffde88"))
		if x==-108:
			strand([c+Vector2(-3,-2),c+Vector2(1,-5),c+Vector2(1,5)],"523330",2.7)
		else:
			strand([c+Vector2(-4,-3),c+Vector2(-2,-5),c+Vector2(3,-5),c+Vector2(4,-2),c+Vector2(-4,5),c+Vector2(5,5)],"523330",2.4)
	draw_line(Vector2(-100,23),Vector2(-57,23),Color("bc9966"),3.)
	var h:=-19.-lift*4.
	draw_line(Vector2(-102,15),Vector2(-102,h+16),Color("83ffe2"),4,true)
	strand([Vector2(-109,h+21),Vector2(-102,h+13),Vector2(-95,h+21)],"83ffe2",4)
	draw_line(Vector2(76,3),Vector2(107+kick*4,3),Color("83ffe2"),5,true)
	strand([Vector2(96+kick*4,-7),Vector2(108+kick*4,3),Vector2(96+kick*4,13)],"83ffe2",5)
	var pulse:=sin(PI*clampf((f-19.)/13.,0.,1.))
	var fire:=Vector2(10,3)
	draw_set_transform(plate+fire,0.,Vector2.ONE*(1.+pulse*.35))
	polygon([Vector2(5,0),Vector2(0,-4),Vector2(-5,-13),Vector2(-5,-5),Vector2(-14,-8),Vector2(-9,-2),Vector2(-23,0),Vector2(-9,3),Vector2(-15,9),Vector2(-5,6),Vector2(-5,13),Vector2(0,4)],"ff993a")
	draw_line(Vector2.ZERO,Vector2(-12,0),Color("fff4a3"),3.,true)
	draw_set_transform(Vector2.ZERO)
	runner(plate+Vector2(-71,4-lift*6),false)
	runner(plate+Vector2(53+kick*4,8),true)

func guide():
	if mode=="jump":
		runner(chick+Vector2(0,-13),age>=11,true)
	elif mode=="land":
		runner(chick+Vector2(0,-13),true,true)
	elif mode=="away":
		# Glide down under the left end, following the torn grain sack.
		var u:=smoothstep(0.,66.,float(age))
		var v:=smoothstep(66.,105.,float(age))
		var w:=smoothstep(118.,178.,float(age))
		var q:=Vector2(1020+319*u+53*v-84*w,Y-79*sin(u*PI)+124*v+251*w)
		if age<66: q.y-=11*(1.-u)
		bird(q,1 if age<95 else -1,true,age<105 or w>0 and w<1,0,false,false)
	elif mode=="return":
		for i in 4: feather(chick+Vector2(i*6,sin(t*.2+i)*8),i-.04*t)

func grain(o:Vector2,angle:float):
	draw_set_transform(o,angle)
	draw_line(Vector2(0,11),Vector2(0,-12),Color("53342b"),3,true)
	for i in 4:
		for d in [-1,1]:
			var p:=Vector2(0,5-4*i)
			draw_line(p,p+Vector2(d*5,-6),Color("643725"),5,true)
			draw_line(p,p+Vector2(d*5,-6),Color("ffcd6d"),3,true)
			draw_line(p+Vector2(4*d,-5),p+Vector2(6*d,-10),Color("f7e1a4"),1,true)
	draw_set_transform(Vector2.ZERO)

func _visible_field() -> Rect2:
	# On handoff the first draw can precede the new camera transform.
	# Include both ends of this room until the first tick has completed.
	if t <= 0: return room_bounds
	return get_canvas_transform().affine_inverse() * get_viewport_rect()

func _draw():
	var field := _visible_field()
	if field.position.x<740:
		if dawn:
			grain_art.meadow(self, field, Y, t, player.position)
		else:
			for i in 64:
				var p:=Vector2(247+i*7,Y)
				var v:=Vector2(8+4*sin(t*.061+.1*i),-8-11*absf(sin(41*i)))
				if i>=26 and i<=30: v.x=-v.x*1.4
				draw_line(p,p+v,Color("709046"),1.7)
				draw_line(p+.69*v,p+v,Color("fff3ab"),2.4)
		low_slope()
		lesson()
	if field.end.x>1275:
		ear_bag(field)
		if field.end.y>810: underpass()
	if mode=="jump":
		if age>=21:
			flash(Vector2(722,Y-128),Vector2.LEFT,age-21)
			var a:=clampf((49-age)/12.,0,1)
			for i in 3:
				draw_line(Vector2(775+8*i,Y-126+6*i),chick+Vector2(-14,-13+5*i),Color(.96,1,.92,.81*a),2.2,true)
			var puff:=Vector2(722-7*(age-21),Y-128)
			for j in 6:
				var tuft:=puff+Vector2.from_angle(j*2.39)*(age-21)*(.64+.07*j)
				draw_line(tuft+Vector2(6,3),tuft,Color(.1,.37,.36,a),1.6,true)
				draw_arc(tuft,4.,1.8,4.5,8,Color(1,1,.85,a),2.,true)
	guide()

func veil():
	var field := _visible_field()
	if field.position.x>610 or field.end.y<1150: return
	# Open leaves hang below the bank, behind the boots. Keep the study
	# and the unopened cover on their original foreground layer.
	art.z_index = 0 if dawn and open>0 else 14
	# Keep the closed leaves low against the grass and hide the shaft edges.
	if open<1.:
		# Continue the bank's grain across the concealed shaft and carry
		# the same near edge behind the leaves. No collision lives here.
		var k := SHORE.get_width()/655.
		for pair in [[1266,611,44],[1310,0,101]]:
			var uv := Rect2(Vector2(349,pair[1])*k,Vector2(102,pair[2])*k)
			art.draw_texture_rect_region(SHORE,Rect2(349,pair[0],102,pair[2]),uv,Color(Color.WHITE,1.-open))
	if dawn and open>0:
		grain_art.bank(art, open, t)
		return
	for dir in [-1,1]:
		for i in 23:
			var stem:=Vector2(400+dir*(52+(i*13)%45),1278+i*2.6)
			stem.y=lerpf(1273+i*.46,stem.y,open)
			var bend:float=i*5.3+dir+t*.046
			var reach:=lerpf(77+3*cos(bend),106+14*cos(bend),open)
			var top:=stem+Vector2(-dir*reach*(1-open)+open*dir*(9+20*sin(i*1.51)),lerpf(-21.,-35.,open)+(7+29*open)*sin(i*4.48))
			var mid:=stem.lerp(top,.52)+Vector2(0,lerpf(-2.,-13.,open)+(1+3*open)*sin(bend))
			var color:=Color(["324e47","4f7952","75934e","98ac51","476d47"][i%5])
			# Once open, let the mask and cape read through the nearest leaves.
			var reveal := open*(1.-smoothstep(13.,44.,absf(player.position.x-stem.x)))*(1.-smoothstep(22.,82.,absf(player.position.y-1248.)))
			color.a -= .82*reveal
			var edge:=Geometry2D.convex_hull(PackedVector2Array([stem,mid+Vector2(-dir*8*open,-5*(1-open)),top,mid+Vector2(dir*8*open,8*(1-open)),stem+Vector2(0,6+19*open)]))
			edge.resize(edge.size()-1)
			if edge.size()>=3 and not Geometry2D.triangulate_polygon(edge).is_empty():
				art.draw_colored_polygon(edge,color)
			art.draw_polyline(PackedVector2Array([stem,mid,top]),Color(Color("e4cf79"),.4*color.a),1.5,true)
