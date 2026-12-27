extends "res://rooms/plains/p06/visual/paint.gd"
## Under the town square. The inspection decks and doors have no clock
## of their own. Read the rig after the stage has changed its colliders.
const Yard = preload("../../stage/p21.gd")
const Light = preload("res://rooms/plains/p06/visual/light.gd")
const Chamber = preload("chamber.gd")
const Gallery = preload("gallery.gd")
const Resonance = preload("resonance.gd")
const Air = preload("air.gd")
const INK := Color("15172e")
const BRASS := Color("cf8248")
const RIM := Color("ffec9c")
var stems := Chamber.Strokes.new()
var air := Air.new()
var gallery := Gallery.new()
var resonance := Resonance.new()
var court: Rect2
var session: OrdinaryRoomSession
var fight: WorldRoomEncounter
var rig: Yard.YardRig
var boss: BellstriderEncounter
var shots: Array[BellstriderRingProjectile] = []
var bends := PackedFloat32Array()
var elapsed := 0.
var sealed_at := -10.
var released_at := -10.
var sealed := false
var released := false
var clear_sky := 0.

func setup(data: Dictionary, options: Dictionary) -> void:
	g = data
	court = FixedWorldProvider.rect(data.bounds)
	z_index = -30
	process_physics_priority = 20
	texture_filter = TEXTURE_FILTER_LINEAR
	bends.resize(ceili(court.size.x)+1)
	var source := Light.new()
	halo = source._map(1)
	gallery.veil = source._map(2)
	air.blade = source._map(0)
	source.free()
	var stone: Node2D
	var hall := Chamber.new()
	hall.halo = halo
	hall.texture_filter = texture_filter
	if options.has("map") or options.get("nocache",false):
		stone = hall
	else:
		stone = _cache(hall)
	stone.position = court.position
	stone.z_index = -2
	add_child(stone)
	air.position = court.position
	air.z_index = -1
	air.halo = halo
	air.setup()
	add_child(air)

func _cache(hall: Node2D) -> Node2D:
	var plate := SubViewport.new()
	plate.disable_3d = true
	plate.render_target_update_mode = SubViewport.UPDATE_ONCE
	plate.size = Vector2i((court.size+Vector2.ONE*24)*3)
	add_child(plate)
	plate.canvas_transform = Transform2D(0,Vector2(3,3),0,Vector2.ONE*36)
	plate.add_child(hall)
	var sprite := Sprite2D.new()
	sprite.texture = plate.get_texture()
	sprite.scale = Vector2.ONE/3
	sprite.centered = false
	sprite.offset = -Vector2.ONE*36
	return sprite

func observe(room, _player, _controller, _data) -> void:
	session = room.get_parent()
	fight = session.encounters[0]
	rig = session.get_node("YardRig")
	gallery.court = court
	gallery.rig = rig
	gallery.halo = halo
	gallery.z_index = 4
	add_child(gallery)
	resonance.court = court
	resonance.halo = halo
	resonance.rig = rig
	resonance.bell = Vector2(fight.position.x+23,rig.open[3].end.y+34)
	resonance.confirmed = session.state.has(fight.encounter.completion_flag)
	resonance.z_index = -3-z_index
	add_child(resonance)
	released = fight.arena.cleared
	clear_sky = 1. if released else 0.
	if fight.boss:
		boss = fight.boss.encounter
		boss.projectile_created.connect(_watch)
	queue_redraw()

func _watch(shot: BossProjectile) -> void:
	if shot is BellstriderRingProjectile:
		shots.append(shot)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(fight): return
	elapsed += delta
	if air.chime>=0.: air.chime += delta
	if sealed != rig.folded:
		sealed = rig.folded
		gallery.queue_redraw()
		if sealed: sealed_at = elapsed
	if released != fight.arena.cleared:
		released = fight.arena.cleared
		released_at = elapsed
	if released: clear_sky = smoothstep(0.,1.85,elapsed-released_at)
	resonance.sample(delta)
	if resonance.echo==0.: air.chime = 0.
	air.time = elapsed
	air.seal = elapsed-sealed_at if sealed or (released and sealed_at>0.) else -1.
	air.release = elapsed-released_at if released else -1.
	air.wind += delta*(1.+.29*float(sealed)-.36*clear_sky)
	_wake(delta)
	if is_visible_in_tree(): _update_layers(court)

func _update_layers(rect: Rect2) -> void:
	if not rect.intersects(court): return
	air.queue_redraw()
	queue_redraw()

func _wake(delta: float) -> void:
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
		var pose := boss.rig_pose()
		var left: Vector2 = pose.left_wheel.origin
		var right: Vector2 = pose.right_wheel.origin
		var wheel := boss.motor.to_global(left if (left.x-right.x)*boss.direction>0 else right)
		var x := wheel.x+BellstriderRigPose.WHEEL_RADIUS*boss.direction
		_press(x-boss.motor.velocity.x*delta,x,boss.direction)
	var time := resonance.echo
	if time >= Resonance.SIGNAL_TIME and time < Resonance.SIGNAL_TIME+Resonance.TRAVEL_TIME+delta:
		_press(resonance.wing(time-delta),resonance.wing(time),1)

func _press(a: float, b: float, direction: float) -> void:
	for i in range(maxi(0,ceili(minf(a,b)-court.position.x)),mini(bends.size(),floori(maxf(a,b)-court.position.x)+1)):
		bends[i] = direction

func _draw() -> void:
	if not is_instance_valid(fight): return
	_gate_signals()
	_field()

func _gate_signals() -> void:
	var arena := fight.arena
	for gate: WorldElementGate in [arena.entry_gate,arena.exit_gate]:
		var west := gate==arena.entry_gate
		var leaf := gate.portcullis.leaf_rect()
		var x := leaf.end.x if west else leaf.position.x
		var height := court.end.y-leaf.position.y
		var y := leaf.position.y
		draw_set_transform(Vector2(x,y),0,Vector2(1 if west else -1,1))
		# Look along the edges of the two leaves. Only their brass nosing
		# projects into the room. Both have already risen on a return visit.
		var warning := arena.drop_warning
		var closing := arena.started and not arena.cleared and not arena.sealed
		var phase := 1.-warning/arena.warning_seconds
		var pulse := Color("ff6b38").lerp(RIM,.5+.5*cos(phase*TAU*4.))
		if west:
			box(-14,0,20,height,"263247")
			box(4,0,4,height,Color("1c253aaa"))
			for row in range(4,int(height),32):
				box(-2,row-2,9,4,"334456")
				box(-2,row-2,8,1,"756063")
				dot(Vector2(3,row),1.25,"a47b60")
		else:
			_threshold(height)
		if closing:
			box(-3,0,8,height,"532b3a")
			box(-3,0,7,height*phase,pulse)
			for i in 3:
				var at := Vector2(17,15+i*13+fposmod(phase*36,12))
				var path := [at-Vector2(6,4),at,at+Vector2(6,-4)]
				line(path,"51283a",6)
				line(path,pulse,2.8)
		var length := leaf.size.y
		if length>0:
			box(-10,-2,20,length+2,INK)
			box(0,0,7,length,"24626a")
			box(0,0,3,length,"844040")
			box(6,0,1.7,length,BRASS)
			var k := length
			while k>3:
				box(-3,k-4,12,3,INK)
				box(1,k-3.7,6,1.7,"b67647")
				dot(Vector2(4,k-3),1.2,"ffd67c")
				k-=21
			box(-5,length-7,17,7,INK)
			box(-4,length-6,14,3,"c57842")
			box(-2,length-6,11,1,"ffe088")
			var age: float = gate.portcullis.impact_age
			if age<.32:
				var t := age/.32
				for i in 11:
					var pos := Vector2(5+(i*13%47)*t,height-1-(4+i*1.7)*sin(t*PI))
					slash(pos,pos+Vector2(4,3*t-1),1.6,Color(RIM,1.-t))
		_winch(gate.portcullis.travel,closing,pulse)
		reset()
	if not arena.started or arena.cleared: _east_mark()
	if sealed: _baffle()
	var since := elapsed-(released_at if released else sealed_at)
	if since>=0. and since<.42:
		for i in rig.open.size():
			var slab := rig.open[i]
			if i<2:
				_catch_dust(slab.position+Vector2(11,0),since/.42)
				_catch_dust(Vector2(slab.end.x-11,slab.position.y),since/.42)
			else:
				var hinge := slab.end.x-Yard.SHORT_WIDTH if i==2 else slab.position.x+Yard.SHORT_WIDTH
				_catch_dust(Vector2(hinge,slab.position.y),since/.42)

# Keep the departing timber completely clear, even on the first tick:
# only the two clevises and the brass hinges shake out a few grains.
func _catch_dust(at: Vector2, t: float) -> void:
	for i in 8:
		var angle := at.x*.3+i*2.4
		var direction := Vector2(sin(angle)*19,-20-13*cos(angle))
		var pos := at+direction*(.17+t)+Vector2(0,30*t*t)
		slash(pos,pos+Vector2(1.4*sin(angle),-2.8+4*t),1.05,Color(RIM,(1.-t)*.82))

func _baffle() -> void:
	var span: Array = g.exits.d400.span
	var y := court.position.y
	var w: float = span[1]-span[0]
	box(span[0],y-12,w,18,INK)
	box(span[0],y,w,3,"31505b")
	for x in range(int(span[0])+2,int(span[1]),27):
		box(x,y,4,6,"2c2741")
		box(x+1,y,1,4,"a56c4b")
	for x in [rig.open[0].position.x+12,rig.open[0].end.x-10,rig.open[1].end.x-11]:
		var bolt := Vector2(x,y)
		p([bolt-Vector2(13,4),bolt+Vector2(13,-4),bolt+Vector2(8,10),bolt+Vector2(-8,10)],INK)
		box(x-7,y,14,6,"664045")
		ring(bolt+Vector2(0,2),4.5,"ca7e4c",2.)
		dot(bolt+Vector2(0,1),1.7,"ffcd81")

func _threshold(height: float) -> void:
	var open := resonance.confirmed
	var from := Color("ffe896") if open else Color("202337")
	var start := Vector2(-12,0)
	var foot := Vector2(-12,height)
	draw_polygon([start,start+Vector2(26,0),foot+Vector2(72,0),foot],
		[Color(from,.16),Color(from,0.),Color(from,0.),Color(from,.94)])
	if not open: return
	glow(foot,134,"ffb75f",.68)
	box(-7,0,9,height,"ffe9a6")
	box(2,0,2,height,"f5a65b")

func _winch(travel: float, closing: bool, pulse: Color) -> void:
	p([Vector2(-14,-44),Vector2(11,-35),Vector2(23,-9),Vector2(14,-1),Vector2(-14,-1)],INK)
	p([Vector2(2,-34),Vector2(9,-30),Vector2(18,-10),Vector2(3,-11)],"466b6c")
	l(Vector2(8,-33),Vector2(19,-10),"cc864a",1.6)
	box(-10,-6,31,7,INK)
	box(-6,-5,26,2,"d99557")
	var turn := travel*TAU+(.12*sin(elapsed*37) if closing else 0.)
	var center := Vector2(7,-14)
	dot(center,12,INK)
	ring(center,9,"b46445",3.2)
	ring(center,10,"ffd577",1)
	for j in 6:
		var ray := Vector2.from_angle(turn+j*TAU/6)
		l(center,center+ray*8,"438281",2)
	dot(center,4.2,INK)
	dot(center,2.7,pulse if closing else BRASS)
	dot(center-Vector2(1,1),1.1,"ffefad")
	if closing: glow(center,30,pulse,.43)

func _east_mark() -> void:
	# Mechanical release and the permanent opening are two separate events.
	var at := court.end-Vector2(20,44)
	var open := resonance.confirmed
	var color := Resonance.Crest.FOAM if open else Color("e4a25e")
	l(at,at+Vector2(26,0),INK,7)
	l(at,at+Vector2(26,0),BRASS,2)
	if open: glow(at,36,color,.52)
	dot(at,13,INK)
	ring(at,10.5,color,1.6)
	if open:
		var tip := at+Vector2(4+1.4*sin(elapsed*5),0)
		line([tip-Vector2(6,6),tip,tip-Vector2(6,-6)],color,3)
	else:
		draw_arc(at-Vector2(0,2),3.5,PI,TAU,12,color,2,true)
		box(at.x-5.5,at.y-1,11,7.3,color)
		dot(at+Vector2(0,1.4),1.3,INK)
		box(at.x-.7,at.y+1,1.4,4,INK)

func _field() -> void:
	var ground := court.end.y
	box(court.position.x-24,ground,court.size.x+48,24,INK)
	var gust := air.wind
	for i in range(5,bends.size()-6,4):
		var x := court.position.x+i
		var power := .5+.5*sin(x*.058-gust*3.4)
		var bend := bends[i]
		var step := i*17%41
		var mass := smoothstep(.63,.96,power)
		var h := 2.+float(step%7)*.81+mass*2.
		var dx := 1.7+power*2.7
		var at := Vector2(x,ground+.5)
		var tip := at+Vector2(lerpf(dx,signf(bend)*h,absf(bend)),-h*(1.-.92*absf(bend)))
		var tint := Color("368582").lerp(Color("8eaca0"),power)
		stems.mark([at-Vector2(2,0),tip,at+Vector2(1,0)],tint.darkened(.24))
		stems.mark([at,tip+Vector2(3,2),at+Vector2(2,0)],tint)
		if step%3==0 and h>4:
			stems.mark([tip-Vector2(0,1),tip+Vector2(4,2),tip+Vector2(1,2)],Color("df7766").lerp(RIM,mass))
	stems.finish(self)
	for base in [rig.open[2].position.x+32,rig.open[3].end.x-52]:
		for i in 4:
			var x: float = base+i*8
			_ear(Vector2(x,ground),[32,52,42,35][i],bends[roundi(x-court.position.x)],i)
	l(Vector2(court.position.x,ground-.35),court.end-Vector2(0,.35),"edc780",1.5)
	for j in 18:
		var x := court.position.x+44*j
		l(Vector2(x,ground),Vector2(x+2,ground),"534252",2.5)
	var player := session.player
	if player.is_on_floor():
		var foot := player.position+Vector2(0,18)
		var size := Vector2(23,4)
		draw_texture_rect(halo,Rect2(foot-size,size*2),false,Color(INK,.8))

func _ear(root: Vector2, height: float, bend: float, index: int) -> void:
	var breeze := .36+.17*sin(air.wind*2.4-root.x*.029)+.1*sin(air.wind*3.9-index*.66)
	var angle := lerpf(breeze,signf(bend)*1.49,absf(bend))
	var axis := Vector2.UP.rotated(angle)
	var joint := root+Vector2.UP.rotated(angle*.62)*height*.44
	var tip := joint+axis*height*.56
	line([root,joint,tip],"44787a",2.)
	l(joint,tip,"bfaa77",1.)
	for side: float in [-1.,1.]:
		var end := root+Vector2.UP.rotated(angle+side*.62)*height*.62
		slash(root,end,2.6,"215a60",side*2)
		slash(root,end,1.1,"49a58a",side*1.3)
	for i in 6:
		var grain := tip-axis*(12-i*2.5)
		var v := axis.rotated(.67 if i%2 else -.67)
		var rose := Color("bc5755").lerp(RIM,i*.18)
		slash(grain-axis*2,grain+v*8,2.15,rose)
		l(grain+v*6,grain+v*6+axis*5,Color(rose,.84),.85)
	l(tip,tip+axis*7,"ffe7a8",1.1)
