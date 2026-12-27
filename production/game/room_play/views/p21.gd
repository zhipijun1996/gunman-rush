extends Node2D
## One fixed view. All movement and settlement belong to WorldRoomEncounter.
const Yard = preload("../stage/p21.gd")
const YardSky = preload("p21_sky.gd")
const Crest = preload("res://game/combat/weapons/presentation/tide_wave_visual.gd")
const SIGNAL_TIME := .18
const TRAVEL_TIME := .52
const INK := Color("172e43")
const BRASS := Color("c58a49")
const RIM := Color("fff4ac")
var sky := YardSky.new()
var cues := Node2D.new()
var session: OrdinaryRoomSession
var fight: WorldRoomEncounter
var boss: BellstriderEncounter
var shots: Array[BellstriderRingProjectile] = []
var rig: Yard.YardRig
var decks: Array[Rect2] = []
var court: Rect2
var bell: Vector2
var confirmed := false
var echo := -1.0
var elapsed := 0.0
var clearing := 0.0
var bends := PackedFloat32Array()
var wreck_color: Color
var wreck_layer: int
var bone_layers := {}

func attach(s: OrdinaryRoomSession) -> void:
	session = s
	fight = s.encounters[0]
	court = FixedWorldProvider.rect(s.active_document.bounds)
	rig = s.get_node("YardRig")
	decks = rig.open.duplicate()
	bell = Vector2(fight.position.x+23,decks[3].end.y+34)
	confirmed = s.state.has("encounter_P21_clear")
	bends.resize(int(court.size.x)+1)
	sky.show_behind_parent = true
	add_child(sky)
	cues.z_as_relative = false
	cues.z_index = 14
	cues.draw.connect(_draw_cues)
	add_child(cues)
	if fight.boss:
		boss = fight.boss.encounter
		wreck_color = fight.boss.modulate
		wreck_layer = fight.boss.z_index
		boss.projectile_created.connect(_watch)
		# The rig's bones use absolute Z. Lower them as a set so that
		# the player's silhouette and victory prompt survive close contact.
		for bone: Bone2D in fight.boss.find_children("*","Bone2D",true,false):
			if not bone.z_as_relative: bone_layers[bone] = bone.z_index
		visibility_changed.connect(_layers)
		_layers()
	process_physics_priority = 20
	queue_redraw()

func _watch(shot: BossProjectile) -> void:
	if shot is BellstriderRingProjectile:
		shots.append(shot)

func _layers() -> void:
	if not is_instance_valid(fight) or not is_instance_valid(fight.boss): return
	var offset := -9 if visible else 0
	for bone: Bone2D in bone_layers:
		bone.z_index = bone_layers[bone]+offset
	fight.boss.z_index = wreck_layer+offset
	_wreck()

func _wreck() -> void:
	if not is_instance_valid(fight) or not is_instance_valid(fight.boss): return
	var fade := smoothstep(.22,.95,clearing) if visible else 0.0
	fight.boss.modulate = wreck_color.lerp(Color("60939900"),fade)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(fight): return
	elapsed += delta
	sky.age = elapsed
	sky.queue_redraw()
	if fight.arena.cleared and boss and clearing<1:
		clearing += delta
		_wreck()
	if not confirmed and session.state.has("encounter_P21_clear"):
		confirmed = true
		echo = 0.0
	elif echo>=0:
		echo += delta
		if echo > SIGNAL_TIME+TRAVEL_TIME+.3: echo = -1.0
	for i in bends.size():
		bends[i] = move_toward(bends[i],0,delta*3.5)
	for i in range(shots.size()-1,-1,-1):
		var shot := shots[i]
		if not is_instance_valid(shot) or shot.spent:
			shots.remove_at(i)
		elif shot.local_surface:
			if shot.surface_normal.y < -.9 and absf(shot.global_position.y+9-court.end.y)<2:
				_press(shot.global_position.x-shot.radius,shot.global_position.x,-1)
				_press(shot.global_position.x,shot.global_position.x+shot.radius,1)
		else:
			var tip := shot.global_position.x+shot.direction.x*shot.radius
			_press(tip-shot.direction.x*(shot.speed*delta+1),tip,shot.direction.x)
	if boss and boss.mode==&"roll" and boss.body_contact_enabled() and boss.motor.velocity.x!=0:
		var wheel := _leading_wheel()
		var x := wheel.x+BellstriderRigPose.WHEEL_RADIUS*boss.direction
		_press(x-boss.motor.velocity.x*delta,x,boss.direction)
	if echo >= SIGNAL_TIME and echo < SIGNAL_TIME+TRAVEL_TIME+delta:
		# At the floor the curved edge trails the nose. Use the same
		# displacement for the stems as for the lower wing of the crest.
		_press(_wing(echo-delta),_wing(echo),1)
	queue_redraw()
	cues.queue_redraw()

func _leading_wheel() -> Vector2:
	var pose := boss.rig_pose()
	var left: Vector2 = pose.left_wheel.origin
	var right: Vector2 = pose.right_wheel.origin
	return boss.motor.to_global(left if (left.x-right.x)*boss.direction>0 else right)

func _front(time: float) -> float:
	return lerpf(bell.x,court.end.x,clampf((time-SIGNAL_TIME)/TRAVEL_TIME,0,1))

func _wing(time: float) -> float:
	return _front(time)-22*smoothstep(0,.25,(time-SIGNAL_TIME)/TRAVEL_TIME)

func _press(a: float, b: float, direction: float) -> void:
	for i in range(maxi(0,ceili(minf(a,b)-court.position.x)),mini(bends.size(),floori(maxf(a,b)-court.position.x)+1)):
		bends[i] = direction

func _draw() -> void:
	if not is_instance_valid(fight): return
	# The open shaft ends at the same sill seen on the homeward climb.
	var span: Array = session.active_document.exits.d400.span
	draw_polygon(PackedVector2Array([Vector2(span[0],125),Vector2(span[1],125),Vector2(span[1]+60,410),Vector2(span[0],410)]),
		PackedColorArray([Color("fffac73d"),Color("fffac73d"),Color.TRANSPARENT,Color.TRANSPARENT]))
	for i in decks.size():
		if rig.decks[i].collision_layer:
			decks[i] = rig.decks[i].get_meta(&"world_ground")
			_deck(decks[i],i)
	_gate_signals()
	_field()
	if fight.arena.cleared:
		_chime()
		if echo>=0: _answer()

func _deck(rect: Rect2, index: int) -> void:
	var left := rect.position.x
	var right := rect.end.x
	var top := rect.position.y
	if index<2:
		for x: float in [left+12,right-11]:
			var start := Vector2(x,court.position.y-4)
			var end := Vector2(x,top)
			draw_line(start,end,Color("293f52ad"),2.4)
			draw_line(start+Vector2(2,0),end+Vector2(2,0),Color("e6c88d60"),1)
			for y: float in [top-21,top-15,top-9]:
				draw_rect(Rect2(x-3,y,6,3),Color("405057"))
	else:
		for x: float in [left+13,right-13]:
			var dir := 1 if x < rect.get_center().x else -1
			draw_line(Vector2(x,rect.end.y+22),Vector2(x+dir*37,rect.end.y),Color("2b4b5a"),5)
			draw_rect(Rect2(x-4,rect.end.y,8,court.end.y-rect.end.y),Color("274558"))
			draw_rect(Rect2(x-7,rect.end.y+15,14,5),Color("ad8256"))
			draw_rect(Rect2(x-10,court.end.y-13,20,13),INK)
	if index<2:
		draw_rect(rect,INK)
		draw_rect(Rect2(left+2,top+3,rect.size.x-4,5),Color("695246"))
		for i in range(int(left)+12,int(right)-8,16):
			draw_rect(Rect2(i,top+5,3,3),BRASS)
	else:
		# Brass ribs with open gaps. Ordinary bullets fit through the
		# grating while the larger falling bell lands on its top edge.
		draw_rect(Rect2(left,top,rect.size.x,3),INK)
		draw_rect(Rect2(left,top,rect.size.x,1.6),RIM)
		draw_rect(Rect2(left,rect.end.y-2,rect.size.x,2),INK)
		for i in range(int(left)+10,int(right)-9,12):
			draw_line(Vector2(i,top+3),Vector2(i+4,rect.end.y-1),INK,4)
			draw_line(Vector2(i,top+3),Vector2(i+4,rect.end.y-1),BRASS,1.6)
	for x: float in [left+2,right-8]:
		draw_rect(Rect2(x,top+2,6,rect.size.y-3),BRASS)
		draw_rect(Rect2(x+2,top+4,2,3),INK)

func _gate_signals() -> void:
	var arena := fight.arena
	var warn := arena.drop_warning
	for gate: WorldElementGate in [arena.entry_gate,arena.exit_gate]:
		var side := 1 if gate==arena.entry_gate else -1
		var x := court.position.x if side>0 else court.end.x
		if arena.started and not arena.cleared:
			var box := gate.portcullis.leaf_rect()
			draw_line(Vector2(x,box.position.y),Vector2(x,box.end.y),INK,12)
			draw_line(Vector2(x+side*3,box.position.y),Vector2(x+side*3,box.end.y),BRASS,2)
		if warn<=0: continue
		var t := 1-warn/arena.warning_seconds
		var light := Color("ff8848").lerp(RIM,.5+.5*cos(t*TAU*4))
		draw_rect(Rect2(x if side>0 else x-6,230,6,345),Color("4a2730"))
		draw_rect(Rect2(x if side>0 else x-5,230,5,345*t),light)
		for i in 3:
			var p := Vector2(x+side*18,306+i*14+fposmod(40*t,10))
			var v := PackedVector2Array([p-Vector2(8,6),p,p+Vector2(8,-6)])
			draw_polyline(v,INK,6)
			draw_polyline(v,light,3)
	# The encounter releases both physical shutters before the ledger opens d401.
	if not arena.started or arena.cleared:
		var color := Crest.FOAM if confirmed else BRASS
		var at := Vector2(court.end.x-22,court.end.y-44)
		draw_circle(at,12,INK)
		draw_circle(at,10,color,false,1.6)
		if confirmed:
			draw_polyline(PackedVector2Array([at-Vector2(3,6),at+Vector2(4,0),at+Vector2(-3,6)]),color,3)
		else:
			draw_arc(at-Vector2(0,2),3,PI,TAU,10,color,2)
			draw_rect(Rect2(at-Vector2(5,1),Vector2(10,7)),color)

func _field() -> void:
	var ground := court.end.y
	draw_rect(Rect2(court.position.x,ground,court.size.x,32),INK)
	for i in range(7,bends.size()-7,6):
		var bend := bends[i]
		var x := court.position.x+i
		var h := 3+(i*29)%7
		var dx := 2+sin(elapsed*3-x*.042)
		var root := Vector2(x,ground)
		var tip := root+Vector2(lerpf(dx,signf(bend)*h,absf(bend)),-h*(1-.9*absf(bend)))
		draw_line(root,tip,Color("7c996c") if i%4 else Color("b9b36a"),2)
		draw_line(root+Vector2(2,0),tip+Vector2(4,1),Color("506e58"),1)
	for base in [decks[2].position.x+46,decks[3].end.x-60]:
		for i in 3:
			var x: float = base+i*17
			_ear(Vector2(x,ground),[46,62,51][i],bends[roundi(x-court.position.x)],i)
	draw_line(Vector2(court.position.x,ground),court.end,Color("c5bc72"),2)

func _ear(root: Vector2, length: float, bend: float, index: int) -> void:
	var wind := .32+.2*sin(elapsed*2.4-index*.42)+.12*sin(elapsed*4+index*.57)
	var angle := lerpf(wind,signf(bend)*1.49,absf(bend))
	var axis := Vector2.UP.rotated(angle)
	var joint := root+Vector2.UP.rotated(angle*.78)*length*.47
	var tip := joint+axis*length*.53
	draw_polyline(PackedVector2Array([root,joint,tip]),Color("9eb777"),2)
	for side: int in [-1,1]:
		var end := root+Vector2.UP.rotated(angle+side*.55)*length*.55
		draw_colored_polygon(PackedVector2Array([root,root.lerp(end,.54)+Vector2(side*4,0),end]),Color("7f9d6e"))
	draw_line(tip-axis*15,tip+axis*3,Color("d6974d"),4)
	for i in 5:
		var grain := tip-axis*(14-3*i)
		var v := axis.rotated(.6 if i%2 else -.6)
		draw_line(grain,grain+v*7,Color("ffdb77") if i%2 else Color("f3bc58"),3.2)
		draw_line(grain+v*6,grain+v*6+axis*6,RIM,1)
	draw_line(tip,tip+axis*8,RIM,1.4)

func _chime() -> void:
	var angle := 0.0 if confirmed else sin(elapsed*5)*.24
	if not confirmed:
		var intensity := .5+.5*sin(elapsed*5)
		draw_circle(bell,17+intensity*7,Color(Crest.SUN,.1+intensity*.12))
		for a: float in [-.8,PI-.8]:
			draw_arc(bell,15+4*intensity,a,a+1.25,16,Color(Crest.FOAM,.8-intensity*.5),1.5)
	draw_set_transform(bell-Vector2(0,34),angle)
	draw_line(Vector2.ZERO,Vector2(0,32),INK,2)
	draw_circle(Vector2(0,16),4,Crest.SUN)
	draw_circle(Vector2(0,34),3,Crest.FOAM)
	for i in [0,1]:
		draw_colored_polygon(PackedVector2Array([Vector2(-10+i*2,31-i),Vector2(-5+i,22),Vector2(0,19+i),
			Vector2(5-i,22),Vector2(10-i*2,31-i)]),INK if i==0 else Crest.SUN)
	draw_rect(Rect2(-8,27,16,2),BRASS)
	draw_set_transform(Vector2.ZERO)

func _answer() -> void:
	if echo<SIGNAL_TIME:
		Crest.charge(self,bell-Vector2(7,0),Vector2.RIGHT,echo/SIGNAL_TIME)
		return
	var t := (echo-SIGNAL_TIME)/TRAVEL_TIME
	if t<.35: Crest.launch(self,bell,Vector2.RIGHT,t/.35)
	if t>=1:
		var u := minf(1,(t-1)*TRAVEL_TIME/.3)
		for i in 12:
			var at := Vector2(court.end.x-4,483+i*8)
			var dir := Vector2(-10-(i*31)%37,sin(i*4.1)*20)
			draw_line(at+dir*u,at+dir*(u+.2),Color(Crest.FOAM if i%2 else Crest.SUN,1-u),2)
		return
	var crest := PackedVector2Array()
	var width := PackedFloat32Array()
	var opening := smoothstep(0,.25,t)
	for i in 25:
		var y := (i-12)/12.0
		crest.append(Vector2(lerpf(_front(echo),_wing(echo),y*y),bell.y+y*lerpf(10,49,opening)))
		width.append(.1+.9*sqrt(1-y*y))
	Crest._band(self,crest,width,0,-77*opening-.1,Color(Crest.SEA,.97),Color(Crest.SEA,0))
	Crest._band(self,crest,width,3,-17,Crest.INK,Crest.DEEP)
	Crest._band(self,crest,width,1.5,-15,Crest.FOAM,Crest.SEA)
	Crest._band(self,crest,width,0,-10,Crest.HOT,Crest.SUN)
	Crest._band(self,crest,width,-1,-7,Crest.HOT,Crest.HOT)

func _draw_cues() -> void:
	# During the gate countdown mark only the edges due to retract.
	var warning := fight.arena.drop_warning
	if warning>0:
		var flash := Color("ff7c38").lerp(RIM,.5+.5*cos(16*warning))
		for i in decks.size():
			var box := rig.open[i]
			if i>=2:
				if i==3: box.position.x += Yard.SHORT_WIDTH
				box.size.x -= Yard.SHORT_WIDTH
			for x in range(int(box.position.x)+6,int(box.end.x)-6,14):
				cues.draw_line(Vector2(x,box.position.y+9),Vector2(x+5,box.position.y+3),flash,2.5)
	for i in 2:
		if not rig.decks[i].collision_layer: continue
		var deck := decks[i]
		cues.draw_rect(Rect2(deck.position,Vector2(deck.size.x,1.7)),RIM)
	if not is_instance_valid(boss) or not boss.active: return
	if boss.accepts_combat_damage():
		# Brackets follow the moving upper bell even in the recovery pose.
		var center := boss.motor.to_global(boss.core_offset())
		var radius := 23.0 + 1.5*sin(elapsed*5)
		for corner in 4:
			var angle := PI*.25+corner*PI*.5
			cues.draw_arc(center,radius,angle-.26,angle+.26,9,INK,4)
			cues.draw_arc(center,radius,angle-.26,angle+.26,9,RIM,2)
	var amber := Color("ff713a")
	var red := Color("832733")
	if boss.mode in [&"ring_warning",&"roll_warning",&"combo_warning"]:
		var ring := boss.mode==&"ring_warning"
		var t := boss.presentation_state().warning_progress
		for side: int in [-1,1]:
			if not ring and side!=boss.direction: continue
			var at := boss.motor.global_position+Vector2(side*49,44)
			var direction := Vector2(side,0)
			var extent := 24+42*(1-t)
			for i in 3:
				var end := at+direction*(extent+i*12)
				if ring:
					var a := 0.0 if side>0 else PI
					var center := end-direction*10+Vector2.DOWN*5
					cues.draw_arc(center,12,a-1.16,a+1.16,15,red,6)
					cues.draw_arc(center,12,a-1.16,a+1.16,15,RIM if i==0 else amber,3)
					continue
				var tail := PackedVector2Array([end+Vector2(-side*6,-7),end,end+Vector2(-side*6,7)])
				cues.draw_polyline(tail,red,6)
				cues.draw_polyline(tail,RIM if i==0 else amber,3)
			cues.draw_arc(at,21+6*(1-t),PI,PI+TAU*t,36,red,5)
			cues.draw_arc(at,21+6*(1-t),PI,PI+TAU*t,36,RIM,2)
	if boss.mode in [&"lob_aim",&"lob_lock"]:
		var at := boss.locked_point
		var locked := boss.mode==&"lob_lock"
		for side: int in [-1,1]:
			var x := side*(18 if locked else 23)
			var v := PackedVector2Array([at+Vector2(x,-12),at+Vector2(x,-2),at+Vector2(x*.5,-2)])
			cues.draw_polyline(v,red,6)
			cues.draw_polyline(v,amber if locked else RIM,3)
		if locked: cues.draw_line(at-Vector2(12,2),at+Vector2(12,-2),amber,3)
	if boss.mode==&"roll" and boss.body_contact_enabled() and boss.motor.velocity.x!=0:
		_rim(_leading_wheel(),BellstriderRigPose.WHEEL_RADIUS,boss.direction)
	for shot in shots:
		if is_instance_valid(shot) and not shot.spent and not shot.local_surface:
			for offset in [-5,0,5]:
				var origin := shot.global_position+Vector2(0,offset)
				var end := origin-shot.direction*(34-absf(offset)*3)
				cues.draw_line(origin,end,Color("fc794b86"),4)
				cues.draw_line(origin,end,Color("ffca6aaa"),1)
			_rim(shot.global_position,shot.radius,shot.direction.x)

func _rim(at: Vector2, radius: float, side: float) -> void:
	var a := PI if side<0 else 0.0
	cues.draw_arc(at,radius-2,a-1.51,a+1.51,22,Color("762332"),6)
	cues.draw_arc(at,radius-2,a-1.51,a+1.51,22,Color("ff7836"),4)
	cues.draw_arc(at,radius-1,a-1.25,a+1.25,22,RIM,2)
