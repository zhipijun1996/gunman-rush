extends Node2D
## The same chime, travelling hoist, and fixed ledges serve both views.
## This layer is behind the room and reads the actors' committed poses.
const Workshop = preload("../stage/p18.gd")
const Valley = preload("p18_valley.gd")
const Grain = preload("p18_reeds.gd")
const Wave = preload("res://game/combat/weapons/presentation/tide_wave_visual.gd")
const BLACK := Color("122737")
const COPPER := Color("bb7840")
const LIGHT := Color("ffe5a1")

var session: OrdinaryRoomSession
var hopper: EnemyActor
var pulse_hit_id := -1
var armor := Node2D.new()
var block_time := 1.0
var block_at: Vector2
var block_side := 0.0
var crack_time := 1.0
var crack_at: Vector2
var bell: EnemyActor
var hoist: WorldMovingPlatform
var grain := Grain.new()
var boards: Array[Rect2] = []
var site: Vector2
var claimed := false
var elapsed := 10.0
var strike := 10.0
var clock := 0.0
var paint := Node2D.new()

func attach(s: OrdinaryRoomSession) -> void:
	session = s
	hopper = s.room.enemies.hopper_workshop
	var sparring := hopper.attack_behavior as Workshop.Sparring
	sparring.deflected.connect(_block)
	hopper.damageable.damaged.connect(_crack)
	armor.z_index = 18
	add_child(armor)
	armor.draw.connect(_shell)
	bell = s.room.enemies.test_bell
	hoist = s.room.element_runtime.nodes.tuning_hoist
	bell.damageable.damaged.connect(_hit)
	claimed = s.content_sites.done(WorldContentSites.INTRO_PULSE)
	site = s.content_sites.positions[WorldContentSites.INTRO_PULSE]
	# Leave the line of the native context prompt clear of the crest.
	s.content_sites.pulse_diaphragm.position.y = -56
	var sky := Valley.new()
	add_child(sky)
	sky.show_behind_parent = true
	add_child(paint)
	paint.draw.connect(_moving)
	for index in s.room.one_way_indices:
		var box: Rect2 = s.room.platforms[index]
		if box.position.y < site.y-60:
			boards.append(box)
		else:
			for n in 6:
				grain.bunch(box.position.x+18+n*40+6*sin(n*4),box.position.y,189+n*11,4)
				grain.bunch(box.position.x+21+n*40,box.position.y,38+n*5,4)
	boards.sort_custom(func(a: Rect2,b: Rect2): return a.position.y > b.position.y)
	grain.bunch(606,613,64,6)
	for n in 8:
		grain.bunch(662+n*52+8*sin(n*4),665,66+n*8,5)
	process_physics_priority = 100
	visibility_changed.connect(_position_hint)
	queue_redraw()

func _hit(hit: Dictionary) -> void:
	if hit.get("source_faction")==&"player" and hit.get("skill_attack",false):
		strike = 0.0

# Keep the native label, range and text. On the middle approach step the
# character's head crosses its first characters before dropping to the bench.
func _position_hint() -> void:
	var hint := session.content_sites.hint
	if not hint.visible: return
	var center := site.x
	var rise := 81.0
	if not visible:
		rise += 4
		var offset := session.player.position - site
		if offset.x < 0 and offset.y > -90 and offset.y < -32: center += 60
	hint.position = Vector2(center-hint.get_minimum_size().x*.5,site.y-rise)

func _physics_process(delta: float) -> void:
	clock += delta
	_position_hint()
	block_time += delta
	crack_time += delta
	if not hopper.health.terminal or crack_time < .65 or block_time < .4:
		armor.queue_redraw()
	strike += delta
	elapsed += delta
	if not claimed and session.content_sites.done(WorldContentSites.INTRO_PULSE):
		claimed = true
		elapsed = 0.0
	grain.tick(delta,session.controller.shoot_ability)
	paint.queue_redraw()

func _draw() -> void:
	for body in session.room.get_children():
		if not body is StaticBody2D or not body.has_meta(&"world_ground_polygon") or not body.collision_layer: continue
		for shape in body.get_children():
			if shape is CollisionPolygon2D and not shape.disabled:
				_bank(shape.global_transform * shape.polygon)
	for index in session.room.one_way_indices:
		var box: Rect2 = session.room.platforms[index]
		draw_rect(box,BLACK)
		draw_rect(Rect2(box.position+Vector2(0,8),Vector2(box.size.x,2)),COPPER)
		for x: float in [box.position.x+8,box.end.x-8]:
			draw_colored_polygon([Vector2(x-6,box.end.y),Vector2(x,box.end.y+5),Vector2(x+6,box.end.y)],BLACK)
			draw_circle(Vector2(x,box.end.y+1),1.8,LIGHT)
	_instrument()

func _bank(poly: PackedVector2Array) -> void:
	draw_colored_polygon(poly,BLACK)
	for k in range(1,poly.size()):
		var a := poly[k-1]
		var b := poly[k]
		if b.x<=a.x: continue
		var w := b.x-a.x
		draw_rect(Rect2(a,Vector2(w,20)),Color("284452"))
		draw_rect(Rect2(a,Vector2(w,8)),Color("895333"))
		draw_rect(Rect2(a,Vector2(w,3)),LIGHT)
		draw_line(a+Vector2(0,15),b+Vector2(0,15),Color("496064"),1)
		for x in range(int(a.x+13),int(b.x-9),38):
			draw_rect(Rect2(x,a.y+3,4,8),BLACK)
			draw_circle(Vector2(x+2,a.y+7),1.5,COPPER)
		for x in [a.x+7,b.x-7]:
			draw_rect(Rect2(x-4,a.y+18,8,130),Color("223847"))
			draw_rect(Rect2(x-4,a.y+17,8,19),Color("815436"))
			draw_circle(Vector2(x,a.y+25),2,LIGHT)
			if w>95:
				var d := 1 if x<a.x+9 else -1
				draw_line(Vector2(x,a.y+76),Vector2(x+d*39,a.y+21),Color("243e4d"),8)
		if k<poly.size()-1:
			draw_rect(Rect2(b.x-4,b.y,4,poly[k+1].y-b.y),COPPER)
			draw_line(b,poly[k+1],LIGHT,1.3)

func _instrument() -> void:
	draw_set_transform(site)
	draw_rect(Rect2(-53,9,106,9),BLACK)
	draw_rect(Rect2(-50,9,100,2),COPPER)
	draw_rect(Rect2(-25,-21,50,30),BLACK)
	draw_circle(Vector2(0,-38),26,BLACK)
	for i: int in [-1,1]:
		for j in 3:
			var x: float = i*(27+8*j)
			var h := 23+j*10
			draw_rect(Rect2(x-3,7-h,6,h),BLACK)
			draw_rect(Rect2(x-2,7-h,3,h),COPPER)
			draw_rect(Rect2(x-3,7-h,6,3),LIGHT)
		draw_line(Vector2(24*i,3),Vector2(24*i,-30),COPPER,3)
	draw_arc(Vector2(0,-38),21,0,TAU,42,COPPER,3)
	draw_arc(Vector2(0,-38),17,0,TAU,42,Color("38636c"),1.4)
	for i in 9:
		draw_rect(Rect2(-17+i*4,-9,2,12),Color("427478"))
	draw_set_transform(Vector2.ZERO)

func _moving() -> void:
	Valley.sails(paint,clock)
	grain.paint(paint)
	var center := site-Vector2(0,38)
	if not claimed:
		_halo(center,Wave.SUN,.69+.16*sin(clock*3))
		paint.draw_arc(center,23,0,TAU,48,LIGHT,2)
		for i in 8:
			var p := center+Vector2.from_angle(clock*.5+TAU*i/8)*23
			Wave._spark(paint,p,Vector2(2,4),Wave.HOT)
	else:
		_raise(center)
	_trial()

func _halo(p: Vector2,tint: Color,alpha: float) -> void:
	for i in 7:
		paint.draw_circle(p,42-i*5,Color(tint,alpha*.078))

func _raise(center: Vector2) -> void:
	if elapsed<.46:
		var to := session.player.position+Vector2(6,-30)
		for k in 9:
			var u := smoothstep(.02*k,.28+.02*k,elapsed)
			var p := (center+Vector2.from_angle(k*.70)*23).lerp(to,u)
			Wave._spark(paint,p,Vector2(3,7),Color(Wave.HOT,1-u))
	for k in boards.size():
		var t := elapsed-.32-k*.29
		if t<=0: break
		var box := boards[k]
		var u := smoothstep(0,.32,t)
		var edge := box.get_center()-Vector2(0,box.size.y*.5)
		var length := Vector2.RIGHT*box.size.x*.5*u
		var flash := 1-smoothstep(.31,.97,t)
		paint.draw_line(edge-length,edge+length,Color(Wave.SEA,.19+.22*flash),6+flash*5)
		paint.draw_line(edge-length,edge+length,Wave.FOAM,2.6)
		if flash>.075:
			for side: int in [-1,1]:
				Wave._spark(paint,edge+length*side,Vector2(9,11)*flash,Wave.HOT)

func _trial() -> void:
	var pos := bell.motor.global_position
	var socket := hoist.global_position+Vector2(0,10)
	var active := hoist.motion_running
	var tint := Wave.FOAM if active else COPPER
	paint.draw_line(socket-Vector2(60,6),socket+Vector2(60,-6),BLACK,9)
	paint.draw_line(socket-Vector2(56,6),socket+Vector2(56,-6),tint,2)
	paint.draw_circle(socket,8,BLACK)
	paint.draw_circle(socket,5,tint)
	paint.draw_circle(socket,3,BLACK)
	if strike>1.05: return
	var fade := 1.0-smoothstep(.1,1.05,strike)
	var clapper := pos+Vector2.DOWN.rotated(sin(strike*33)*fade*.85)*26
	paint.draw_line(pos,clapper,Wave.SUN,3)
	paint.draw_circle(clapper,4.5,BLACK)
	paint.draw_circle(clapper,3.5,LIGHT)
	for side: int in [-1,1]:
		var angle := PI*.5*(1+side)
		for j in 2:
			paint.draw_arc(pos,22+strike*24+9*j,angle-.66,angle+.66,20,Color(LIGHT,fade),2)
	if strike<.37 and active and socket.distance_to(pos)<130:
		var start := pos.lerp(socket,smoothstep(.14,.37,strike))
		var end := pos.lerp(socket,smoothstep(0,.19,strike))
		paint.draw_line(start,end,Wave.SEA,6)
		paint.draw_line(start,end,Wave.HOT,2)
		Wave._spark(paint,end,Vector2(7,11),Wave.HOT)
	if active: _halo(socket,Wave.SUN,fade)

func _block(at: Vector2, side: float) -> void:
	block_at = at
	block_side = side
	block_time = 0

func _crack(hit: Dictionary) -> void:
	if hit.get("tide_wave",false): pulse_hit_id = hit.shot_id
	if hopper.health.terminal:
		crack_at = hopper.motor.global_position
		crack_time = 0

func _shell() -> void:
	# The brass rim follows the lowered shell, never the airborne weak point.
	if not hopper.health.terminal and hopper.attack_behavior.state != &"attack":
		var face := hopper.brain.direction
		var center := hopper.motor.global_position
		center.y += 4 if hopper.attack_behavior.state != &"idle" else -2
		var angle := PI if face < 0 else 0.0
		armor.draw_arc(center,17,angle-.83,angle+.83,12,BLACK,5)
		armor.draw_arc(center,17,angle-.83,angle+.83,12,Wave.SUN,2.4)
	if block_time < .36:
		var fade := 1.0-smoothstep(.11,.36,block_time)
		var t := block_time/.36
		var end := block_at+Vector2(-68*block_side*t,-93*t+43*t*t)
		var start := end+Vector2(26*block_side,20)*minf(1,t*4)
		armor.draw_line(start,end,Color(BLACK,fade),5)
		armor.draw_line(start,end,Color(Wave.SUN,fade),2.5)
		if fade > .10: Wave._spark(armor,end,Vector2(4,5)*fade,Wave.HOT)
		var flash := 1.0-smoothstep(.06,.23,block_time)
		if flash > .08:
			Wave._spark(armor,block_at,Vector2(13,23)*flash,Wave.SUN)
			Wave._spark(armor,block_at,Vector2(10,16)*flash,Wave.HOT)
	if crack_time < .60:
		var t := crack_time/.60
		var fade := 1.0-smoothstep(.29,.60,crack_time)
		armor.draw_arc(crack_at,9+27*t,0,TAU,32,Color(Wave.FOAM,fade),2)
		if fade < .06: return
		for i in 7:
			var axis := Vector2.from_angle(-PI*.92+i*.44)
			var tip := crack_at+axis*(37+12*(i%3))*t+Vector2(8*t,54*t*t-30*t)
			var edge := axis.rotated(t*6+i)*6*fade
			var sliver := PackedVector2Array([tip-edge,tip+edge,tip+edge.orthogonal()*.85])
			armor.draw_colored_polygon(sliver,Color("fd7853") if i%2 else Wave.SUN)
			armor.draw_line(tip-edge,tip+edge,BLACK,1.6)
