extends Node2D
## Draw in world units. All timings come from physics events or the live cast.
const INK := Color("16132a")
const SUN := Color("ffdb86")
const HOT := Color("ff7455")
const AIR := Color("62e9d6")
const COPPER := Color("b36851")
const SCALE := 4.0
var room
var fight
var bugs: Texture2D
var iron: Texture2D
var time := 0.0
var event_cursor := 0
var release := [-999.0, -999.0]
var confirm := -999.0
var hurt := -999.0
var wound := Vector2.ZERO
var screen: Rect2
var overlay: Node2D

func setup(host: Node2D) -> void:
	room = host
	fight = room.mechanics
	z_index = 9
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	bugs = _paint("flight")
	iron = _paint("iron")
	overlay = Node2D.new()
	add_child(overlay)
	overlay.z_index = 9
	overlay.draw.connect(_feedback)

func _paint(sheet: String) -> ImageTexture:
	var raw := FileAccess.get_file_as_string("res://crosswind/carapace/%s.svg" % sheet)
	var img := Image.new()
	var err := img.load_svg_from_string(raw, SCALE)
	assert(err == OK)
	img.fix_alpha_edges()
	return ImageTexture.create_from_image(img)

func advance(_delta: float) -> void:
	time = room.tick / 60.0
	screen = Rect2(room.camera.position-Vector2(400,225),Vector2(800,450))
	if event_cursor > fight.events.size():
		event_cursor = 0
		release = [-999.0,-999.0]
		confirm = -999.0
		hurt = -999.0
	while event_cursor < fight.events.size():
		var e: Dictionary = fight.events[event_cursor]
		event_cursor += 1
		match e.kind:
			"hurt":
				wound = room.player.position
				hurt = e.tick/60.0
			"respawn":
				hurt = -999.0
			"defeat":
				release[0 if e.id == "P07_horizontal" else 1] = e.tick/60.0
			"confirm":
				confirm = e.tick/60.0
	queue_redraw()
	overlay.queue_redraw()

func _visible(area: Rect2) -> bool:
	return room.atlas or screen.intersects(area.grow(64))

func _draw() -> void:
	if not fight: return
	for i in fight.enemies.size():
		_gate(i)
	if _visible(Rect2(fight.console-Vector2(35,110),Vector2(260,145))):
		_latch()
	for i in fight.enemies.size():
		var enemy = fight.enemies[i]
		var f = enemy.attack_behavior
		if enemy.health.terminal:
			var s: Rect2 = f.shell
			if not _visible(s): continue
			_pose(s.position + Vector2(s.size.x/2,0))
			_piece(bugs,Rect2(112,52,64,25),Vector2(-32,-8))
			_burst(Vector2(0,5),time-release[i],AIR,14)
			continue
		var p: Vector2 = enemy.motor.global_position
		var dir: Vector2 = f.locked_direction
		if f.state in [&"telegraph",&"attack"]:
			_pose(p,dir.angle())
			_trail(f, p, f.state_time / enemy.definition.telegraph_duration)
		if _visible(Rect2(p,Vector2.ONE)):
			_insect(i,p,f)
	draw_set_transform(Vector2.ZERO)

func _pose(p: Vector2, angle := 0.0, scale_xy := Vector2.ONE) -> void:
	draw_set_transform(p,angle,scale_xy)

func _piece(sheet: Texture2D, rect: Rect2, at: Vector2, tint := Color.WHITE) -> void:
	draw_texture_rect_region(sheet,Rect2(at,rect.size),Rect2(rect.position*SCALE,rect.size*SCALE),tint)

func _cell(index: int, tint := Color.WHITE) -> void:
	_piece(bugs, Rect2((index%4)*48,(index>>2)*48,48,48), Vector2(-48 if index == 4 else -24,-24),tint)

func _insect(i: int, p: Vector2, f) -> void:
	var angle := float(i)*PI/2.0
	var idle: bool = f.state == &"idle"
	var lock: bool = f.state == &"telegraph"
	var rush: bool = f.state == &"attack"
	var stuck: bool = f.embedded
	var phase: float = f.state_time
	var fold := 0.0
	if lock: fold = smoothstep(0,.16,phase)
	elif rush or stuck: fold = 1
	elif not idle: fold = 1.0-smoothstep(.0,.24,phase)
	var open := smoothstep(0,.14,phase) if stuck else 0.
	var flash := maxf(0.,1.-phase*10.) if lock else 0.
	var breath := sin(time*5.7+i)
	var beat := sin(time*(57 if f.awake else 23)+i)
	var jitter := Vector2(-2.3*fold + .75*sin(time*88),0) if lock else Vector2.ZERO
	if idle: jitter += Vector2(0,breath*1.3)
	var pivot := p+jitter.rotated(angle)
	_pose(pivot,angle)
	# Legs curl against the sternum just before release.
	for sign_y: float in ([-1.,1.] if i == 1 else [1.]):
		for j in 3:
			var a := Vector2(7-j*8,sign_y*7)
			var b := a+Vector2(3-j*4-3*fold, sign_y*(6.4-3*fold))
			var c := b+Vector2(-5,sign_y*(3.2-fold*2+1.4*sin(26*time+j)))
			draw_polyline([a,b,c,c+Vector2(.1,sign_y*1.5)],INK,2.4,true)
			draw_line(b,b.lerp(c,.67),COPPER,1.0,true)
	_cell(i*2)
	# Shoulder hinge remains fixed as the larger flight wings fold under the cases.
	for side: float in [-1.,1.]:
		var pin := Vector2(-1,side*4 if i else -6)
		var wave := (.89+.51*beat) if side<0 else (1.10+.5*sin(time*53))
		var bend := -side*wave if i else wave
		bend *= (1.-fold)
		var length := (1.-.55*fold)*(.74 if side<0 and i==0 else 1.)
		_pose(pivot+pin.rotated(angle),angle+bend,Vector2(length,side))
		_cell(4,Color(1,1,1,.88*(1-fold)))
	for side: float in ([-1.,1.] if i==1 or stuck else [-1.]):
		var pin := Vector2(3,-side*1.3)
		var arc := -side*(open*(.85+.05*breath)+.06*(1-fold))
		var displacement := pin-pin.rotated(arc)+Vector2(0,side*6.5*open)
		_pose(pivot+displacement.rotated(angle),angle+arc,Vector2(1.,-side))
		_cell(i*2+1)
	if stuck:
		var pulse := .96+.05*sin(time*10)
		_pose(p+Vector2(-3,0).rotated(angle),0,Vector2.ONE*(.65+.42*open)*pulse)
		_cell(5)
		# Lateral sights fold in towards the exposed sac, never along the blocked axis.
		for side: float in [-1.,1.]:
			if side>0 and i==0: continue
			var x := 18.+6.*(1.-fmod(phase*1.65,1.))
			var tip := Vector2(side*x,0)
			var tail := tip+Vector2(10*side,0)
			draw_line(tail,tip,INK,3.,true)
			draw_line(tail,tip,SUN,1.4,true)
			draw_arc(Vector2.ZERO,x,PI-.28 if side<0 else -.28,PI+.28 if side<0 else .28,8,INK,3.4,true)
			draw_arc(Vector2.ZERO,x,PI-.28 if side<0 else -.28,PI+.28 if side<0 else .28,8,SUN,1.7,true)
	_pose(pivot,angle)
	if not stuck:
		for sign_y: float in ([-1.,1.] if i else [0.]):
			var eye := Vector2(9,sign_y*5)
			if not f.awake or (not idle and not lock and not rush):
				draw_line(eye-Vector2(3,0),eye+Vector2(3,1),COPPER,1.5,true)
			else:
				var glare := Color.WHITE if lock else HOT if rush else SUN
				draw_circle(eye,3.3 if i else 4.6,glare,true,-1,true)
				var pupil := eye+Vector2(.85,.15)
				draw_circle(pupil,1.5 if i else 2.35,INK,true,-1,true)
				draw_circle(eye-Vector2(.25,.9),1.,Color("fff8d5"))
	# The socket is a negative of this casting, right down to the small step.
	var tooth := Vector2(14.+(7.*open),0)
	_tooth(tooth, SUN.lerp(Color.WHITE,flash), false)
	if flash>0: _spark(Vector2(20,0),flash,Color.WHITE)
	if f.armor_left>0:
		var a: float = f.armor_left/.17
		draw_arc(Vector2.ZERO,21+3*(1-a),-2.8,2.8,25,Color(.52,.88,1.,a),2.4,true)
		_spark(Vector2(-12,-7), a, Color("9addff"))
	if f.state == &"recovery":
		_pose(f.attack_goal,angle)
		_burst(Vector2.ZERO,phase,AIR if stuck else SUN,10 if stuck else 6)

func _tooth(base: Vector2, color: Color, inset: bool) -> void:
	var tip := PackedVector2Array([base+Vector2(-1,-9),base+Vector2(6,-7),base+Vector2(2,-4),
		base+Vector2(10,0),base+Vector2(2,4),base+Vector2(6,7),base+Vector2(-1,9),base])
	draw_colored_polygon(tip, INK if inset else COPPER)
	tip.append(tip[0])
	draw_polyline(tip,color if inset else INK,1.55,true)
	if inset:
		draw_line(base+Vector2(1,0),base+Vector2(4,0),color,1.5,true)
	else:
		draw_colored_polygon([base+Vector2(0,-4),base+Vector2(9,0),base],color)
		draw_line(base,base+Vector2(9,0),Color("ffecad"),1.2,true)
		for side: float in [-1.,1.]:
			draw_line(base+Vector2(0,side*7.6),base+Vector2(4,side*7.),color,1.5,true)

func _spark(at: Vector2, k: float, color: Color) -> void:
	var h := Vector2(16*k,0)
	var v := Vector2(0,19*k)
	draw_line(at-h,at+h,color,1.8*k,true)
	draw_line(at-v,at+v,color,1.4*k,true)
	draw_circle(at,5*k,color,true,-1,true)

func _burst(at: Vector2, age: float, color: Color, count: int) -> void:
	if age>=.38 or age<0: return
	var k := age/.38
	for i in count:
		var dir := Vector2.from_angle(TAU*(i+.3)/float(count))
		var end := at+dir*(6+((i%4)*6+24)*(1.-pow(1.-k,3)))+Vector2(0,k*k*16)
		draw_line(end-dir*(1.-k)*11,end,color,2*(1.-k),true)

func _trail(f, p: Vector2, k: float) -> void:
	var dist := p.distance_to(f.attack_goal)
	var tint := SUN if f.aligned else HOT
	if f.state == &"telegraph" and dist>25:
		var a := Vector2(25,0)
		var b := Vector2(dist,0)
		draw_line(a,b,Color("6b28396a"),3.5,true)
		draw_line(a,b,Color(tint,.86),1.35,true)
		var x := 35.+fmod(150.*f.state_time,56.)
		while x < dist-7:
			var m := Vector2(x,0)
			var marks := PackedVector2Array([m-Vector2(6,6),m,m+Vector2(-6,6)])
			draw_polyline(marks,Color("45192ad0"),3.7,true)
			draw_polyline(marks,tint,1.75,true)
			x += 56.
		draw_circle(b,4.5+8*(1-k),tint,false,1.5,true)
	if f.state == &"attack":
		var reach := minf(p.distance_to(f.attack_origin)+8.,96.)
		for y: float in [-12.,-8.,2.,10.,13.]:
			var mark := Vector2(-6,y)
			var tip := Vector2(-reach*(.69+.29*sin(y+time*69)),-.12*y)
			draw_colored_polygon([mark,mark+tip,mark+Vector2(0,3)],Color(tint,.74))

func _gate(i: int) -> void:
	var e = fight.enemies[i]
	var gate: Rect2 = fight.gates[i]
	var slot: Rect2 = fight.slots[i]
	var t := clampf((time-release[i])/.25,0,1) if e.health.terminal else 0.
	if _visible(gate):
		var height := gate.size.y*(1-t*t)
		_pose(gate.position)
		var y := 0.
		while y<height:
			var h := minf(height-y,52.)
			_piece(iron,Rect2(0,0,44,h),Vector2(0,y))
			y += h
		if height>0:
			_pose(gate.position+Vector2(0,height-16))
			_piece(iron,Rect2(48,0,44,17),Vector2.ZERO)
		_pose(gate.position)
		_piece(iron,Rect2(48,0,44,17),Vector2.ZERO)
		_lock(gate.position+Vector2(24,-5), t)
		_pose(Vector2(gate.position.x,gate.end.y))
		draw_rect(Rect2(0,0,44,5),INK)
		draw_line(Vector2.ZERO,Vector2(44,0),SUN,1.35,true)
	if not _visible(slot) or (i==0 and e.health.terminal): return
	var origin := slot.position if i==0 else Vector2(slot.end.x,slot.position.y)
	var angle := i*PI/2.
	var length := slot.size.y if i==0 else slot.size.x
	var f = e.attack_behavior
	var mark := -300.
	if f.aligned and f.state != &"idle" and not e.health.terminal:
		mark = (f.attack_goal-origin).rotated(-angle).y
	_pose(origin,angle)
	draw_rect(Rect2(0,0,18,length),INK)
	draw_rect(Rect2(1.25,0,13,length),Color("633c49"))
	draw_rect(Rect2(2,1,11,length-2),Color("1a2d45"))
	draw_line(Vector2.ZERO,Vector2(0,length),SUN,1.5,true)
	draw_line(Vector2(15,0),Vector2(15,length),COPPER,1.4,true)
	if i==1:
		for x: float in [20.,length-20.]:
			_lock(slot.position+Vector2(x,34),t)
		if e.health.terminal:
			_passage(slot,time-release[i])
			return
		_pose(origin,angle)
	var count := int(roundf(length/26.))
	for n in count:
		var y := (n+.5)*length/count
		var hot := absf(y-mark)
		var glint := pow(.5+.5*cos(time*4.-n*.74),4.) if f.awake and mark<0. else 0.
		var rim := Color("dc975d").lerp(SUN,glint)
		if hot<45.: rim = AIR if f.embedded else SUN
		var base := Vector2(2,y)
		draw_line(base+Vector2(0,-12),base+Vector2(12,-12),Color("7d5052"),1.,true)
		draw_circle(base+Vector2(13,-12),1.2,rim)
		if hot>20:
			_tooth(base,rim,true)
	if mark>0.:
		var center := Vector2(1,mark)
		draw_rect(Rect2(0,mark-10,12,20),INK)
		_tooth(center,AIR if f.embedded else SUN,true)
		for direction: float in [-1.,1.]:
			var shoulder := center+Vector2(0,direction*(9. if f.embedded else 13.))
			var lip := shoulder + Vector2(-4,0)
			draw_line(lip,shoulder+Vector2(12,0),INK,6.,true)
			draw_line(lip,shoulder+Vector2(12,0),AIR if f.embedded else SUN,3.,true)

# Gate and ground winches share a lifting shackle. Both remain open on return.
func _lock(at: Vector2, k: float) -> void:
	_pose(at)
	_piece(iron,Rect2(50,17,40,39),Vector2(-20,-19))
	var tint := SUN.lerp(AIR,k)
	var pivot := Vector2(-4,-2)
	_pose(at+pivot,-.95*k)
	draw_arc(Vector2(4,-1),4,PI,TAU,12,INK,4.,true)
	draw_arc(Vector2(4,-1),4,PI,TAU,12,tint,2.,true)
	for x: float in [0.,8.]:
		draw_line(Vector2(x,-1),Vector2(x,3),tint,2.,true)
	_pose(at)
	draw_rect(Rect2(-5.5,-1.5,11,7),INK)
	draw_rect(Rect2(-5.,-1.,10,6),tint)
	draw_circle(Vector2(0,1.4),1.3,INK)
	draw_line(Vector2(0,2),Vector2(0,4),INK,1.25,true)

# The vanes pivot in sequence when the far shutter is released offscreen.
func _passage(slot: Rect2, age: float) -> void:
	_pose(slot.position)
	var length := slot.size.x
	var t := fmod(age,1.65)
	var count := 10
	for j in count:
		var x := (j+.5)*length/count
		var k := smoothstep(j*.025,j*.025+.18,age)
		var lit := clampf(1.-absf(t-.12*j-.12)/.32,0.,1.)
		var c := Vector2(x,8)
		var ink := Color("34898e").lerp(AIR,lit)
		_pose(slot.position+c, (1.-k)*PI*.5)
		for n in 2:
			var end := Vector2(1.+n*6.,0)
			var vane := PackedVector2Array([end-Vector2(7,5),end,end+Vector2(-7,5)])
			draw_polyline(vane,INK,4.,true)
			draw_polyline(vane,ink,2.1,true)
		if lit>.1:
			draw_line(Vector2(-7,-7),Vector2(8,-7),Color(AIR,lit),1.75,true)
	# Repeat at the lip where the player can see the newly cleared path.
	_pose(Vector2(slot.end.x,slot.position.y+30))
	var d := sin(time*5)*2
	for n in 2:
		var end := Vector2(-42.-n*9.+d,0)
		var vane := PackedVector2Array([end-Vector2(7,7),end,end+Vector2(-7,7)])
		draw_polyline(vane,INK,4.5,true)
		draw_polyline(vane,AIR,2.,true)

func _latch() -> void:
	var gate: Rect2 = fight.gate_rect
	var ready: bool = fight.remaining()==0
	var c: Vector2 = fight.console
	var tint := AIR if fight.cleared else SUN if ready else COPPER
	if not fight.cleared:
		_pose(gate.position)
		var length := minf(gate.size.y,c.y+24.-gate.position.y)
		draw_rect(Rect2(0,0,12,length),INK)
		draw_rect(Rect2(2,0,8,length),Color("295165"))
		draw_line(Vector2(1,0),Vector2(1,length),COPPER,2.)
		for j in int(length/24.):
			var at := Vector2(0,j*24.)
			draw_line(at,at+Vector2(12,15),INK,6.,true)
			draw_line(at,at+Vector2(12,15),Color("704449"),2.,true)
		var at := Vector2(-3,c.y-gate.position.y)
		_lock(gate.position+at,0.)
	_pose(c)
	_piece(iron,Rect2(0,56,52,56),Vector2(-26,-28))
	for i in 2:
		draw_circle(Vector2(8*i-4,0),2.8,tint if fight.remaining(i+1)==0 else Color("764146"),true,-1,true)
	if ready:
		draw_arc(Vector2.ZERO,11.,0,TAU,32,tint,1.35,true)
	if fight.cleared:
		_burst(Vector2.ZERO,time-confirm,AIR,10)
		for i in 2:
			var a := Vector2(33+8*i+sin(time*5)*2,-2)
			var marks := PackedVector2Array([a-Vector2(6,7),a,a+Vector2(-6,7)])
			draw_polyline(marks,INK,4.,true)
			draw_polyline(marks,SUN,1.9,true)


func _feedback() -> void:
	if not fight: return
	var age := time-hurt
	if age>=0 and age<.31:
		var k := age/.31
		for i in 8:
			var angle := (.25+i)*PI/4.
			var a := Vector2.from_angle(angle)
			var p := wound+a*(20.+k*23.)
			overlay.draw_line(p,p+a*11.*(1.-k),Color(HOT,1.-k),3.,true)
			overlay.draw_arc(wound,20.+k*12.,angle,angle+.6,7,Color(1,.84,.62,1.-k),2.,true)
	if fight.can_confirm():
		var pos: Vector2 = fight.console+Vector2(0,-46+sin(time*5)*2)
		pos.y = minf(pos.y,room.player.position.y-44.)
		overlay.draw_set_transform(pos)
		overlay.draw_rect(Rect2(-12,-11,24,22),INK)
		overlay.draw_rect(Rect2(-11,-10,22,19),SUN,false,1.25)
		overlay.draw_polyline([Vector2(-6,-6),Vector2(-3.6,5),Vector2(0,-2),Vector2(3.6,5),Vector2(6,-6)],SUN,2.35,true)
		overlay.draw_colored_polygon([Vector2(-4,10),Vector2(4,10),Vector2(0,15)],INK)
		overlay.draw_set_transform(Vector2.ZERO)
	if room.atlas: return
	var health: HealthState = room.actor.actor_resources.health
	for i in int(health.capacity):
		var c := screen.position+Vector2(19.+i*10,19.)
		var jewel := PackedVector2Array([c+Vector2(-4.,-1),c+Vector2(0,-5),c+Vector2(4,-1),c+Vector2(0,5),c+Vector2(-4,-1)])
		var tint := HOT if i<health.current else Color("493850")
		overlay.draw_polyline(jewel,INK,2.2,true)
		jewel.resize(4)
		overlay.draw_colored_polygon(jewel,tint)
		if i<health.current:
			overlay.draw_line(c+Vector2(-2,-1),c+Vector2(0,-3),SUN,1.25,true)
		elif age<.3 and i==int(health.current):
			overlay.draw_arc(c,5+age*25.,0,TAU,24,Color(HOT,1.-age/.3),1.5,true)
