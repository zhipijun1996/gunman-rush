extends Node2D
## Opening lesson and straw artwork observe a committed BreakableTerrain.
## Coordinates below are in the artist's 20 x 160 shutter template.
const ORIGIN := Vector2(932,844)
const KNOT := Vector2(934,978)
const Dawn = preload("../views/dawn/room.gd")
const Porch = preload("../views/dawn/porch.gd")
var porch_selected := false
var _target_lit := false
var gun: Vector2
var shutter_body: BreakableTerrain
const INK := Color("192e40")
const LIGHT := Color("fff8d7")
const GOLD := Color("ffbb50")
const MINT := Color("9be5ce")
var room: FixedWorldRoom
var actor: PlayerMotor
var ability: ShootAbility
var elapsed := 0.0
var age := -1.0
var contact := KNOT
var shot_age := 10.0
var cooldown := false
var ready_age := 10.0
var aim := Vector2.RIGHT
var nozzle := Vector2.ZERO
var trail := PackedVector2Array()
var skid := false
var aerial := false
var first := false
var climbed := false
var tried := false
var aimed_down := false
var stage := 0
var dwell := 0.0
var hint := 0
var intensity := 0.0
var visual_age := 0.0
var art: Node2D
var effects: Node2D
var caption: Node2D

func setup(owner_room: FixedWorldRoom, ctrl: PlayerController, device: BreakableTerrain, pickup: Vector2) -> void:
	room = owner_room
	actor = ctrl.motor
	ability = ctrl.shoot_ability
	shutter_body = device
	position = device.bounds.position - ORIGIN
	gun = pickup - position
	first = room.get_meta("entry") == "wake"
	age = 10.0 if device.hp[0] == 0 else -1.0
	room.set_meta("hint", 0)
	ability.shot_fired.connect(fire)
	ctrl.jump_ability.jumped.connect(takeoff)
	process_physics_priority=200
	z_index=-6
	art=Node2D.new()
	add_child(art)
	art.z_index=-1
	art.draw.connect(fixed_scenery)
	if room.room_id == "P01":
		var dawn := room.get_node_or_null("PlayScenery") as Dawn
		if dawn:
			dawn.visibility_changed.connect(_select_porch.bind(dawn))
			_select_porch(dawn)
	effects=Node2D.new()
	add_child(effects)
	effects.z_index=9
	effects.draw.connect(sparks)
	caption=Node2D.new()
	add_child(caption)
	caption.z_index=8
	caption.draw.connect(lesson)

func _select_porch(dawn: Dawn) -> void:
	# F6 can also switch during the paused pickup. Refresh both canvases
	# immediately, without waiting for another physics tick.
	porch_selected = dawn.visible
	texture_filter = dawn.texture_filter if porch_selected else TEXTURE_FILTER_PARENT_NODE
	art.queue_redraw()
	queue_redraw()

func _sync_shutter() -> void:
	if shutter_body.hp[0] == 0 and age < 0:
		age = 0.0
		if not shutter_body.fragments.is_empty():
			contact = shutter_body.fragments.back().point - position
	elif shutter_body.hp[0] > 0 and age >= 0:
		age = -1.0
		stage = 0
		hint = 0
		climbed = false
		tried = false
		aimed_down = false
		dwell = 0.0
		room.set_meta("hint", 0)

func takeoff():
	if age>=0 and (actor.position - position).x>1000 and (actor.position - position).y>948:
		tried=true

func fire(dir:Vector2,_id:int):
	var grounded:=actor.grounded_contact() and actor.normal_velocity.y>=0 and actor.recoil_velocity.y>=0
	shot_age=0.0
	aim=dir
	nozzle=ability.last_muzzle-position
	skid=grounded and absf(dir.x)>.23
	aerial=not grounded and dir.y>.24
	trail.clear()
	trail.append((actor.position - position))
	cooldown=true
	ready_age=10.0
	if age>=0 and (actor.position - position).x>=1000 and (actor.position - position).x<=1420 and dir.y>.24:
		if grounded: stage=maxi(2,stage)
		else: aimed_down=true

func _physics_process(delta:float):
	_sync_shutter()
	elapsed+=delta
	shot_age+=delta
	ready_age+=delta
	if age>=0: age+=delta
	if shot_age<=.152 and (skid or aerial):
		trail.append((actor.position - position))
	if cooldown and ability.cooldown_remaining<=0 and actor.grounded_contact():
		cooldown=false
		ready_age=0
	if first and not climbed and age>=0: guide(delta)
	intensity=move_toward(intensity,1.0 if hint>0 else 0.0,delta*(5.5 if hint>0 else 11.0))
	if intensity>0: visual_age+=delta
	else: visual_age=0
	caption.modulate.a=intensity
	queue_redraw()
	effects.queue_redraw()
	if intensity>0: caption.queue_redraw()

func guide(delta:float):
	var p:=(actor.position - position)
	var standing:=actor.grounded_contact()
	if standing:
		if p.x>=1126 and p.y<=796: climbed=true
		elif p.x>=984 and p.x<1420 and p.y>=970:
			if aimed_down: stage=3
			elif tried: stage=maxi(stage,2)
		tried=false
		aimed_down=false
	var close:=p.x>=(1020 if stage>=2 else 1110) and p.x<1420 and p.y>=970
	dwell=dwell+delta if close and standing and absf(actor.velocity.x)<8 else 0.0
	if dwell>=.599: stage=maxi(stage,1)
	hint=stage if standing and close and not climbed else 0
	room.set_meta("hint",hint)

func wash(layer:Node2D,r:Rect2,a:Color,b:Color):
	var p:=r.position
	var q:=r.end
	layer.draw_polygon(PackedVector2Array([p,Vector2(q.x,p.y),q,Vector2(p.x,q.y)]),PackedColorArray([a,a,b,b]))

func _study_loft():
	# A thick stack of bundled fodder resting on the beam. Cool shadow below.
	wash(art,Rect2(696,844,239,160),Color("30364b"),Color("746859"))
	for i in 10:
		var x:=698+i*24
		art.draw_rect(Rect2(x,844,2,160),Color("2b324482"))
		art.draw_rect(Rect2(x+2,844,1,160),Color("ffcd862e"))
	for x in [804,829,905]:
		wash(art,Rect2(x,844,5,160),Color("ffd47a55"),Color("fed592b0"))
		var p:=Vector2(x,846)
		var c:=Color("ffe69872")
		art.draw_polygon(PackedVector2Array([p,p+Vector2(5,0),p+Vector2(-54,158),p+Vector2(-82,158)]),PackedColorArray([c,c,Color(c,.03),Color(c,.03)]))
	for x in [750,930]:
		art.draw_rect(Rect2(x-9,844,18,160),Color("343949"))
		art.draw_rect(Rect2(x-6,844,12,160),Color("846353"))
		art.draw_rect(Rect2(x+4,844,3,160),Color("d99756"))
		for j in [-1,1]:
			art.draw_line(Vector2(x,892),Vector2(x+j*43,842),Color("403d47"),10,true)
		art.draw_circle(Vector2(x,889),4,Color("e1a35a"))
		for y in [906,913,990]:
			art.draw_rect(Rect2(x-10,y,20,5),Color("33313a"))
			art.draw_rect(Rect2(x-9,y,18,2),Color("c4976c"))
	for j in 9:
		for i in 5:
			var o:=Vector2(696+56*i,417+45*j)
			art.draw_rect(Rect2(o,Vector2(56,43)),Color("8e623d") if (i+j)%3 else Color("ac7141"))
			for k in 13:
				var a:=o+Vector2(3+k*4.05,43+3*sin(2*k+i))
				var b:=a-Vector2(4*cos(i+k),36+5*sin(j+k))
				art.draw_line(a,b,Color("6f5042") if (k+i)%3 else Color("d3944b"),3.6,true)
				art.draw_line(a,a.lerp(b,.28),Color("e4a65a"),1.3,true)
			art.draw_rect(Rect2(o+Vector2(1,21),Vector2(54,5)),Color("433837"))
			art.draw_rect(Rect2(o+Vector2(1,22),Vector2(54,2)),Color("d19853"))
			art.draw_rect(Rect2(o+Vector2(35,0),Vector2(4,42)),Color("65423a"))
	wash(art,Rect2(696,415,280,410),Color("35384633"),Color("262d41bd"))
	for y in [410,611,823]:
		art.draw_rect(Rect2(692,y,288,21),Color("2e2e3c"))
		art.draw_rect(Rect2(694,y+2,284,13),Color("7e5243"))
		art.draw_rect(Rect2(694,y+2,284,3),Color("d49151"))
		art.draw_rect(Rect2(694,y+14,284,1),Color("bc7243"))
		for x in [705,750,931,963]:
			art.draw_circle(Vector2(x,y+9),4,INK)
			art.draw_circle(Vector2(x-1,y+8),2,GOLD)
	for x in [697,964]:
		for y in [431,632]:
			art.draw_rect(Rect2(x,y,11,191),Color("473c40"))
			art.draw_rect(Rect2(x+3,y,4,191),Color("976244"))
	# Fixed gun cradle, wheel ruts, sandstone striations at the step.
	art.draw_rect(Rect2(548,1004,872,9),Color("9b714f"))
	art.draw_rect(Rect2(548,1004,872,3),Color("ffda89"))
	for n in 52:
		var x:=556+16*n+4*sin(n*1.85)
		art.draw_rect(Rect2(x,1007+n%5,3+n%9,1.4),Color("e8ab66"))
	art.draw_rect(Rect2(548,1004,3,88),Color("dd9b59"))
	for side in [-1,1]:
		var p:=Vector2(790+side*15,1004)
		art.draw_line(p,p+Vector2(side*3,-17),INK,8,true)
		art.draw_line(p,p+Vector2(side*3,-17),Color("b57e49"),4,true)
		art.draw_line(p+Vector2(side,-13),p+Vector2(side*4,-13),LIGHT,3,true)
	art.draw_rect(Rect2(770,999,40,5),Color("734b37"))
	art.draw_rect(Rect2(770,999,40,1.5),GOLD)

func fixed_scenery():
	if porch_selected: Porch.fixed(art)
	else: _study_loft()
	for j in 5:
		var p:=Vector2(1421,854+32*j)
		art.draw_line(p,p+Vector2(118-8*j,0),Color("48585b"),2,true)
		art.draw_line(p,p+Vector2(37+(j%2)*17,0),Color("9d966f"),3,true)
		art.draw_line(p,p+Vector2(9,0),Color("efcf8b"),3,true)
	art.draw_line(Vector2(1419,810),Vector2(1419,1003),Color("7e806a"),3,true)
	art.draw_line(Vector2(1140,811),Vector2(1850,811),LIGHT,2.5,true)
	art.draw_line(Vector2(2000,743),Vector2(2216,743),LIGHT,2,true)
	for i in 2:
		var a:=Vector2(1140,810) if i==0 else Vector2(2000,742)
		var w:=280 if i==0 else 216
		for k in range(4,w,9):
			var p:=a+Vector2(k,6)
			var q:=p+Vector2(3,3+5*cos(k*.7))
			art.draw_line(p,q,Color("b47b47"),2,true)
			if k%4==0: art.draw_line(q,q+Vector2(8,8),Color("e0b665"),2,true)
		for k in [1,2,3]:
			var p:=a+Vector2(w-k*18,9)
			art.draw_line(p,p+Vector2(k*18,k*13),Color("4e4a4596"),5,true)

func stalks(x:float,y:float,h:float,warm:bool):
	for i in 8:
		var p:=Vector2(x+i*3,y)
		var top:=p+Vector2(.44+.13*sin(3.4*elapsed-x*.042-i*.31),-1)*h*(.76+.22*sin(x+i*1.63))
		draw_line(p,top,Color("92874a") if warm else Color("52705a"),1.6,true)
		draw_line(p.lerp(top,.61),top,Color("eaa955") if warm else Color("98964f"),3.2,true)
		draw_line(p.lerp(top,.82),top,Color("fff5ae") if warm else Color("d7cb80"),1.7,true)

func _draw():
	for x in [187,211,227]: stalks(x,960,20,false)
	for x in [340,357,374,469,493,512]: stalks(x,1096,22+9*sin(x),false)
	for x in [553,574,594,647,664]: stalks(x,1004,31+8*sin(x),true)
	for x in [1142,1161,1177,1409,1433,1454,1470,1570,1731,1751,1777,1802]: stalks(x,810,22+11*cos(x),true)
	for x in [2002,2018,2031,2056,2136,2153,2178]: stalks(x,742,26+11*sin(x),true)
	for x in [1862,1882,1899,1950,1983,2027,2064,2097,2133,2154,2169,2186,2210,2250,2268,2296]: stalks(x,936,37+17*cos(x),false)
	if porch_selected: Porch.shaft(self,elapsed)
	var f:=smoothstep(0,.28,age)
	var c:=Color("ffefad")
	var a:=Vector2(1054,682)
	draw_polygon(PackedVector2Array([a,Vector2(1138,682),Vector2(1035,1004),Vector2(924,1004)]),PackedColorArray([Color(c,.01),Color(c,.01),Color(c,.06+.3*f),Color(c,.05+.36*f)]))
	if f>0:
		draw_polygon(PackedVector2Array([Vector2(944,845),Vector2(1034,845),Vector2(1004,1004),Vector2(918-159*f,1004)]),PackedColorArray([Color(c,.31*f),Color(c,.14*f),Color(c,.08*f),Color(c,.22*f)]))
		draw_line(Vector2(940-167*f,1004),Vector2(1130,1004),Color(c,.75*f),4,true)
		draw_line(Vector2(1140,810),Vector2(1140+280*f,810),Color(c,.95*f),4,true)
	# The gun is committed while the acquisition close-up holds this canvas.
	# A paused F6 redraw must retain its pickup glow and unlit target.
	if not get_tree().paused: _target_lit = ability.enabled
	if not _target_lit:
		var pulse:=.5+.5*sin(elapsed*4)
		draw_circle(gun,41+pulse*5,Color(1,.77,.35,.08))
		draw_circle(gun,32,Color(1,.83,.38,.14))
		var p:=gun+Vector2(17,-20)
		draw_line(p-Vector2(4,0),p+Vector2(4,0),LIGHT,2,true)
		draw_line(p-Vector2(0,4+pulse*6),p+Vector2(0,4+pulse*6),LIGHT,2,true)
	shutter(f)

func shutter(f:float):
	var stop:=1004-160*f
	if stop>845:
		draw_rect(Rect2(932,844,20,stop-844),INK)
		for i in 16:
			var y:=stop-10*i
			if y<852: break
			draw_rect(Rect2(930,y-9,24,8),Color("975237"))
			draw_rect(Rect2(930,y-9,24,4),Color("d8933c"))
			draw_line(Vector2(930,y-6),Vector2(953,y-9),Color("f2be68"),1.6,true)
		for x in [934,948]:
			draw_line(Vector2(x,844),Vector2(x,stop),INK,4,true)
			draw_line(Vector2(x,844),Vector2(x,stop),Color("ecbb6e"),2,true)
		draw_line(Vector2(929,stop),Vector2(955,stop),LIGHT,3,true)
	var center:=Vector2(942,834)
	if porch_selected:
		Porch.wheel(self,f)
	else:
		draw_circle(center,12+f*7,INK,true,-1,true)
		draw_circle(center,9+f*7,Color("a86e46"),true,-1,true)
		for i in 3: draw_arc(center,3+2*i+f*3*i,0,TAU,28,Color("ffd17c"),1.6,true)
	if age>=0:
		for j in [-1,1]:
			var p:=center+Vector2(j*12,7)
			draw_polyline(PackedVector2Array([p,p+Vector2(j*4,12),p+Vector2(3*sin(elapsed*2.6),20+j*4)]),Color("e2b376"),2.6,true)
		return
	var wave:=.5+.5*cos(elapsed*6.5) if _target_lit else 0.0
	draw_line(Vector2(911,1002),Vector2(971,1002),LIGHT,3,true)
	draw_circle(KNOT,22+6*wave,Color(1,.72,.17,.09+.25*wave),true,-1,true)
	draw_circle(KNOT,20,INK,true,-1,true)
	for j in [-1,1]:
		draw_arc(KNOT+Vector2(j*6,-j*4),9,0,TAU,24,Color("f0be79"),5,true)
		draw_line(KNOT+Vector2(j*4,4),KNOT+Vector2(j*11,18),LIGHT,3,true)
	draw_circle(KNOT,13,INK,true,-1,true)
	draw_circle(KNOT,11,Color("ff5422") if _target_lit else Color("c05c32"),true,-1,true)
	draw_arc(KNOT,11,0,TAU,24,LIGHT if _target_lit else Color("edbf7e"),2,true)
	draw_circle(KNOT,3.2+2.5*wave,LIGHT,true,-1,true)

func star(p:Vector2,r:float,c:Color):
	for i in 4:
		var v:=Vector2.from_angle(i*PI/2)
		effects.draw_line(p,p+v*r,c,r*.24,true)

func sparks():
	if age>=0 and age<.46:
		var f:=1-age/.46
		effects.draw_arc(contact,11+age*105,0,TAU,32,Color(LIGHT,f*f),4*f,true)
		for i in 17:
			var v:=Vector2(42+104*pow(sin(3*i+1),2),-114-119*sin(i*1.7))
			var q:=contact+v*age+Vector2.DOWN*303*age*age
			if q.y<1003:
				effects.draw_line(q,q+(v+Vector2.DOWN*606*age).normalized()*8,Color(GOLD if i%2 else LIGHT,f),3,true)
	if shot_age<.11:
		star(nozzle,14*(1-shot_age/.11),LIGHT)
	if ready_age<.22 and age<0:
		star((actor.position - position)+aim*21,7*sin(PI*ready_age/.22),GOLD)
	if shot_age>.49 or trail.size()<2: return
	for i in range(1,trail.size()):
		var a:=trail[i-1]
		var b:=trail[i]
		var fade:=1.0-smoothstep(.05,.39,shot_age-i/60.0)
		if skid:
			a.y+=17
			b.y+=17
			effects.draw_line(a,b,Color(GOLD,fade*.73),5,true)
			effects.draw_line(a,b,Color(LIGHT,fade),2,true)
			for k in 2:
				var t:=shot_age-i/60.0
				var q:=a+Vector2(-aim.x*(26+24*k)*t,(-76+11*(i%4)+15*k)*t+260*t*t)
				if q.y<a.y:
					effects.draw_line(q,q+Vector2(4*aim.x,-3),Color(GOLD if k else LIGHT,fade),2,true)
		elif aerial:
			var span:=1.0-i*.082
			for j in [-1,1]:
				var offset:Vector2=aim.orthogonal()*j
				effects.draw_line(a+offset*(14*span+1.15),b+offset*14*span,Color(GOLD,fade*.87),4*span,true)
				effects.draw_line(a+offset*(14*span+1.15),b+offset*14*span,Color(LIGHT,fade),2*span,true)
	if aerial and shot_age<.26:
		var c:=Color(LIGHT,.35*(1-shot_age/.26))
		var q:=trail[0]
		effects.draw_circle(q-Vector2(0,9),8,c,true,-1,true)
		effects.draw_colored_polygon(PackedVector2Array([q-Vector2(5,2),q+Vector2(5,-2),q+Vector2(10,12),q+Vector2(-10,12)]),c)

# The pose is an illustration. Its feet stay clear of the live character and
# the landing line. Only failed attempts add a touch gesture beside the pose.
func lesson():
	var extra:=stage>=2
	var phase:=fmod(visual_age,1.14)
	var lift:=smoothstep(.06,.38,phase)
	var flash:=smoothstep(.36,.48,phase)*(1.0-smoothstep(.71,.94,phase))
	var ease:=1.0-smoothstep(.86,1.12,phase)
	var p:=Vector2(1370,892)
	var start:=p-Vector2(89,0) if extra else p
	var plate:=Color(INK,.94)
	caption.draw_line(start,p,plate,82)
	caption.draw_circle(start,41,plate,true,-1,true)
	caption.draw_circle(p,41,plate,true,-1,true)
	var c:=LIGHT
	var q:=start+Vector2(0,-4-(lift*7+flash*4)*ease)
	caption.draw_circle(q-Vector2(0,13),9,c,true,-1,true)
	caption.draw_circle(q+Vector2(4,-14),2,INK)
	caption.draw_colored_polygon(PackedVector2Array([q-Vector2(5,6),q+Vector2(5,-6),q+Vector2(10,6),q+Vector2(-10,6)]),c)
	for j in [-1,1]:
		var foot:Vector2=q+Vector2(15*j,15-6*lift*ease)
		caption.draw_polyline(PackedVector2Array([q+Vector2(j*6,2),foot-Vector2(j*2,5),foot,foot+Vector2(j*5,0)]),c,4,true)
		caption.draw_line(q+Vector2(j*22,9),q+Vector2(j*22,-4-lift*8*ease),MINT,2.5,true)
	caption.draw_rect(Rect2(q+Vector2(-4,9),Vector2(9,16)),GOLD)
	caption.draw_line(q+Vector2(-10,8),q+Vector2(0,13),GOLD,5,true)
	caption.draw_rect(Rect2(q+Vector2(-2,23),Vector2(5,2)),INK)
	if flash>0:
		var tip:=q+Vector2(0,31)
		for j in [-1,0,1]:
			caption.draw_line(tip-Vector2(0,4),tip+Vector2(j*6,7-abs(j)*3)*flash,Color(GOLD,flash),3,true)
	if not extra:return
	var thumb:=p-Vector2(17,1)
	var jump:=p+Vector2(20,-1)
	caption.draw_arc(jump,13,0,TAU,32,MINT,2.5,true)
	caption.draw_circle(jump,11,Color(MINT,(1-lift)*.55),true,-1,true)
	caption.draw_polyline(PackedVector2Array([jump+Vector2(-6,2),jump-Vector2(0,5),jump+Vector2(6,2)]),LIGHT,3,true)
	caption.draw_arc(thumb,16,0,TAU,32,GOLD,2.5,true)
	caption.draw_line(thumb-Vector2(0,10),thumb+Vector2(0,21),LIGHT,4,true)
	caption.draw_polyline(PackedVector2Array([thumb+Vector2(-7,14),thumb+Vector2(0,22),thumb+Vector2(7,14)]),LIGHT,4,true)
	var t:=thumb+Vector2(0,-8+25*smoothstep(.13,.46,phase))
	if phase<.47:
		caption.draw_circle(t,8,INK,true,-1,true)
		caption.draw_circle(t,6,LIGHT,true,-1,true)
	elif phase<.85:
		var u:=(phase-.47)/.38
		caption.draw_arc(t,6+9*u,0,TAU,24,Color(GOLD,1-u),3,true)
	if stage==3:
		for j in [-1,1]:
			var a:Vector2=start+Vector2(29*j,15)
			caption.draw_line(a,a-Vector2(0,39*lift*ease),Color(MINT,.6),2,true)
