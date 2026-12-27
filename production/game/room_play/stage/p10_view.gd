extends Node2D
## The study keeps the framing and cue clocks for both views of this visit.
const Plan = preload("p10.gd")
const Framing = preload("p10_camera.gd")
const ROCK := Color("243f46")
const LAWN := Color("87b469")
const ROOT := Color("46685c")
const SKY := Color("fff9e9")
const RED := Color("c4503b")
const TIMBER := Color("704125")
const GOLD := Color("edb75b")
const MINT := Color("58ead5")
var session: OrdinaryRoomSession
var rig: Node
var ink := Node2D.new()
var motion := preload("../views/weigh_rig/rig.gd").new()
var age := 0.0
var pickup := 1.0
var hint := -1.0
var dust := 1.0
var landing := Vector2.ZERO
var claimed := false
var prize_visible: bool:
	get: return not rig.claimed
var grounded := false

func attach(s: OrdinaryRoomSession, art_selected: Signal) -> void:
	session = s
	rig = s.get_node("P10Rig")
	claimed = rig.claimed
	grounded = s.player.grounded_contact()
	z_index = -3
	for layer: CanvasItem in [s.get_node_or_null("PassageScenery"),s.room.get_node_or_null("TerrainComposer")]:
		if layer: layer.hide()
	for child in s.room.get_children():
		if child is WorldSpikeArt or child is WorldGearObstacle or child is GrappleAnchor:
			child.modulate.a = 0
	for child in s.room.element_runtime.nodes.values():
		if child is WorldMovingPlatform or child is WorldCounterweight or child is WorldElementGear or child is GrappleAnchor:
			child.modulate.a = 0
	ink.draw.connect(_motion)
	add_child(ink)
	# The receipt is live before the acquisition pauses the study's cue clock.
	s.acquisition.started.connect(ink.queue_redraw.unbind(2))
	var framing := Framing.new()
	add_child(framing)
	framing.attach(s,rig)
	motion.name = "MillMotion"
	s.room.add_child(motion)
	motion.attach(self)
	art_selected.connect(_select_art)

func _select_art(enabled: bool) -> void:
	motion.visible = enabled
	# Switching while paused can precede the next clock update.
	(motion if enabled else ink).queue_redraw()

func _process(delta: float) -> void:
	age += delta
	dust += delta
	pickup += delta
	if not claimed and rig.claimed:
		claimed = true
		pickup = 0
	var p := session.player
	var contact := p.grounded_contact()
	if contact and not grounded:
		dust = 0
		landing = p.position+Vector2(0,18)
	grounded = contact
	if hint >= 0: hint += delta
	elif not session.state.has("H") and p.position.distance_to(Vector2(745,1814)) < 234:
		hint = 0
	(ink if visible else motion).queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-640,-640,2680,4280),Color("345758"))
	var shell := _points(Plan.OUTLINE)
	draw_colored_polygon(shell,SKY)
	# Only the three passages interrupt the continuous edge. The inward
	# lip keeps the left bank and both lower landings visibly sealed.
	for i in shell.size():
		var a := shell[i]
		var b := shell[(i+1)%shell.size()]
		if (a.y == b.y and a.y in [0,3000]) or (a.x == 1400 and b.x == 1400): continue
		draw_line(a,b,ROCK,12,true)
	for y in [840,1120,1874,2168,2328,2570]:
		draw_colored_polygon([Vector2(4,y-59),Vector2(-26,y-35),Vector2(-26,y+16),Vector2(4,y+40)],ROCK)
	# Truss behind the upper island.
	draw_colored_polygon(_points([[686,740],[581,826],[678,826],[741,749]]),Color("506264"))
	draw_colored_polygon(_points([[681,762],[613,814],[666,814],[708,762]]),SKY)
	for row: Array in Plan.LAND.values():
		draw_colored_polygon(_points(row),ROCK)
	for id: String in Plan.LAND:
		if id in ["west_eave","east_eave"]: continue
		var edge := _points(Plan.LAND[id])
		for i in edge.size()-1:
			var a := edge[i]
			var b := edge[i+1]
			if a.y == b.y and b.x > a.x:
				_grass(a,b)
	for tuft in [[95,1980,33],[865,2018,40],[930,2018,24],[1160,2018,49],[433,2200,30],
		[63,2400,41],[4,2660,49],[377,2660,36],[388,1440,47],[137,1320,49],[735,1110,41],
		[969,990,44],[1054,990,32],[693,675,35],[454,553,29],[195,317,40],[428,188,31]]:
		_sprig(Vector2(tuft[0],tuft[1]),tuft[2])
	for plank: Array in Plan.SHELVES:
		var box := FixedWorldProvider.rect(plank)
		draw_rect(box,Color("4f8275"))
		for i in range(0,int(box.size.x),31):
			draw_rect(Rect2(box.position+Vector2(i,1),Vector2(minf(25,box.size.x-i),6)),Color("bcd6a6"))
	for strip: Array in Plan.THORNS:
		_teeth(FixedWorldProvider.rect(strip[0]),strip[1])
	for hook: Array in Plan.HOOKS:
		_hook(FixedWorldProvider.point(hook))
	_sweep(Plan.UPPER,250,45)
	_sweep(Plan.LOWER,253,29)
	draw_rect(Rect2(274,1971,343,18),Color("a59771"))
	draw_dashed_line(Vector2(296,1979),Vector2(595,1979),Color("ead4a3"),7,20)
	for x in [283,608]:
		draw_colored_polygon([Vector2(x-18,1964),Vector2(x+18,1964),Vector2(x+12,2009),Vector2(x-12,2009)],Color("a59771"))

func _grass(a: Vector2, b: Vector2) -> void:
	var w := b.x-a.x
	var h := clampf(.15*w,14,44)
	draw_colored_polygon([a,b,b+Vector2(0,h*.66),a+Vector2(.65*w,h*.66),
		a+Vector2(.5*w,h*1.45),a+Vector2(.22*w,h*1.45),a+Vector2(0,h)],ROOT)
	draw_line(a+Vector2(0,4),b+Vector2(0,4),LAWN,8)

func _sprig(foot: Vector2, size: float) -> void:
	var fan := PackedVector2Array()
	for i in 11:
		var t := i*.1
		fan.append(foot+size*Vector2(.86*t*t,-1.53*t+.67*t*t))
	for pt: Vector2 in [Vector2(.43,-.25),Vector2(1.23,-.42),Vector2(.73,0),Vector2.ZERO]:
		fan.append(foot+pt*size)
	draw_colored_polygon(fan.slice(0,-1),Color("a2c277"))
	draw_polyline(fan,Color("547a56"),3,true)

func _teeth(box: Rect2, face: String) -> void:
	var dir: Vector2 = {"left":Vector2.LEFT,"right":Vector2.RIGHT,"down":Vector2.DOWN,"up":Vector2.UP}[face]
	var depth := dir*box.size
	var side := dir.orthogonal()*box.size
	var count := maxi(1,roundi(side.length()/(44 if dir.y else 36)))
	var start := box.get_center()-(side+depth)*.5
	var step := side/count
	for i in count:
		var a := start+step*i
		var tip := a+step*.5+depth
		draw_colored_polygon([a,tip,a+step],RED)
		draw_colored_polygon([a+step*.5,tip,a+step],Color("ae4032"))

func _hook(p: Vector2) -> void:
	draw_rect(Rect2(p-Vector2(22,27),Vector2(44,9)),ROCK)
	draw_rect(Rect2(p-Vector2(10,25),Vector2(20,4)),MINT)
	var arc := PackedVector2Array([p+Vector2(-14,-18)])
	for i in 19:
		arc.append(p+Vector2(0,-2)+Vector2.LEFT.rotated(-PI*i/18)*14)
	arc.append(p+Vector2(14,-18))
	draw_polyline(arc,Color("066977"),11,true)
	draw_polyline(arc,MINT,5,true)

func _sweep(pivot: Vector2, radius: float, angle: float) -> void:
	var start := deg_to_rad(angle)
	var count := roundi(2*radius*start/18)
	var step := start*2/count
	var tone := Color("c47652")
	for i in count:
		draw_arc(pivot,radius,PI/2-start+i*step,PI/2-start+(i+.5)*step,4,tone,4,true)
	for sign_x in [-1,1]:
		draw_circle(pivot+Vector2.DOWN.rotated(sign_x*start)*radius,8,tone,false,4,true)

static func _points(row: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for pair: Array in row: points.append(FixedWorldProvider.point(pair))
	return points

func _motion() -> void:
	_hammer(Plan.UPPER,rig.upper)
	_hammer(Plan.LOWER,rig.lower)
	_rope(rig.d)
	_board(Vector2(251,2290-rig.d),rig.rider == -1)
	_board(Vector2(640,2100+rig.d),rig.rider == 1)
	if prize_visible or pickup < .54: _prize()
	if hint >= 0 and hint < 2.1: _lock()
	if dust < .26:
		var t := dust/.26
		for i in 6:
			var side := -1 if i < 3 else 1
			var a := landing+Vector2(side*(12+(18+8*(i%3))*t*(2-t)),-2-(11+6*(i%3))*(1.35-t)*t*2)
			ink.draw_line(a,a+Vector2(side*6,-4)*(1-t),Color(GOLD,1.0-t),4,true)

func _hammer(root: Vector2, head: Vector2) -> void:
	var dark := Color("584331")
	ink.draw_line(root,head,dark,13,true)
	ink.draw_line(root,head,Color("bf9265"),5,true)
	ink.draw_circle(root,25,dark)
	ink.draw_circle(root,19,Color("d6bb91"))
	ink.draw_circle(root,10,dark)
	var tips := PackedVector2Array()
	for i in 20:
		var r := Plan.HEAD-1.0 if i%2 == 0 else 21.0
		tips.append(head+Vector2.RIGHT.rotated(i*PI/10+(head-root).angle())*r)
	ink.draw_colored_polygon(tips,RED)
	tips.append(tips[0])
	ink.draw_polyline(tips,Color("8a3022"),3,true)
	ink.draw_circle(head,16,Color("732f21"))
	ink.draw_circle(head,12,Color("ffcd87"))
	ink.draw_circle(head,5,Color("782f23"))

func _rope(d: float) -> void:
	# Both wheels turn through d/r. The moving marks are measured from
	# the left fork, so that the highlights also stop on lift-off.
	var line := PackedVector2Array([Vector2(251,2230-d)])
	for center: Vector2 in [Vector2(283,1980),Vector2(608,1980)]:
		for i in 17:
			var angle := PI+PI*i/32 if center.x == 283 else -PI/2+PI*i/32
			line.append(center+Vector2.RIGHT.rotated(angle)*32)
	line.append(Vector2(640,2040+d))
	ink.draw_polyline(line,TIMBER,9,true)
	ink.draw_polyline(line,GOLD,5,true)
	var off := 0.0
	for i in line.size()-1:
		var a := line[i]
		var b := line[i+1]
		var length := a.distance_to(b)
		var along := (b-a)/length
		while off < length:
			if off+8 > 0:
				ink.draw_line(a+along*maxf(0,off),a+along*minf(length,off+8),Color("ffe2a1"),4)
			off += 25
		off -= length+25
	_wheel(Vector2(283,1980),d/32)
	_wheel(Vector2(608,1980),d/32)

func _wheel(center: Vector2, angle: float) -> void:
	ink.draw_circle(center,29,Color("53392b"))
	ink.draw_circle(center,25,Color("e6c488"))
	ink.draw_circle(center,21,Color("af7035"))
	ink.draw_circle(center,18,Color("fff4d4"))
	for j in 5:
		var rim := center+Vector2.RIGHT.rotated(angle+j*TAU/5)*21
		ink.draw_line(center,rim,TIMBER,5,true)
		if j == 0:
			ink.draw_circle(rim,6,TIMBER)
			ink.draw_circle(rim,4,Color("ffb246"))
	ink.draw_circle(center,9,Color("443429"))
	ink.draw_circle(center,6,GOLD)

func _board(p: Vector2, loaded: bool) -> void:
	ink.draw_set_transform(p)
	var fork := Vector2(0,-60)
	ink.draw_polyline([Vector2(-83,0),fork,Vector2(83,0)],TIMBER,7,true)
	ink.draw_circle(fork,11,TIMBER)
	ink.draw_circle(fork,7,GOLD)
	var wood := _points([[-100,0],[100,0],[100,16],[87,24],[-87,24],[-100,16],[-100,0]])
	ink.draw_colored_polygon(wood.slice(0,-1),Color("cb813f"))
	ink.draw_polyline(wood,TIMBER,4,true)
	ink.draw_rect(Rect2(-98,1,196,6),Color("ffed9e") if loaded else Color("f4c562"))
	for x in [-85,85]:
		ink.draw_rect(Rect2(x-5,3,10,20),TIMBER)
		ink.draw_circle(Vector2(x,12),3,GOLD)
	ink.draw_line(Vector2(-71,14),Vector2(71,14),Color("9e5a2e"),3)
	if loaded:
		ink.draw_line(Vector2(session.player.position.x-p.x-15,2),Vector2(session.player.position.x-p.x+15,2),Color(ROCK,.38),5)
	ink.draw_set_transform(Vector2.ZERO)

func _prize() -> void:
	var u := smoothstep(0,.195,pickup) if claimed else 0.0
	if u < 1.0:
		var at := Plan.PRIZE+Vector2(10*u,21*u-2*sin(4*age)*(1-u))
		ink.draw_set_transform(at,0,Vector2.ONE*(1-.94*u+.12*sin(TAU*u)))
		ink.draw_circle(Vector2.ZERO,36,Color("ffebab"))
		# On resume only the light contracts. The buckle is already in the ledger.
		if prize_visible:
			var face := _points([[-16,-21],[6,-27],[25,-10],[25,12],[6,27],[-17,22],[-27,1],[-16,-21]])
			ink.draw_colored_polygon(face.slice(0,-1),Color("f4bc49"))
			ink.draw_polyline(face,Color("79411d"),5,true)
			ink.draw_rect(Rect2(-13,-13,24,25),Color("fff5d1"))
			ink.draw_rect(Rect2(-13,-13,24,25),TIMBER,false,5)
			ink.draw_polyline([Vector2(-3,-12),Vector2(-3,0),Vector2(7,0)],TIMBER,4)
		ink.draw_set_transform(Vector2.ZERO)
	if not claimed: return
	var v := clampf((pickup-.075)/.42,0,1)
	for i in 10:
		var dir := Vector2.RIGHT.rotated((i+.22)*PI*.2)
		var point := Plan.PRIZE+Vector2(8,10-20*v)+dir*(12+31*v*(2-v))
		ink.draw_line(point,point+dir*(10 if i%2 else 18)*sin(v*PI),Color("dc873a") if i%2 else Color("ffbc24"),4,true)

func _lock() -> void:
	ink.draw_set_transform(Vector2(840,1804),0,Vector2.ONE*clampf(minf(hint,2.1-hint)/.15,.001,1))
	ink.draw_rect(Rect2(-48,-34,96,68),ROCK)
	ink.draw_rect(Rect2(-59,-14,12,8),ROCK)
	ink.draw_line(Vector2(-25,16),Vector2(-14,-20),SKY,5,true)
	ink.draw_circle(Vector2(-27,20),5,SKY,false,4,true)
	ink.draw_arc(Vector2(-22,-3),17,PI,TAU+.45,18,SKY,5,true)
	ink.draw_colored_polygon([Vector2(-42,4),Vector2(-42,-10),Vector2(-31,-4)],SKY)
	ink.draw_colored_polygon([Vector2(-13,12),Vector2(-11,-1),Vector2(-1,4)],SKY)
	var lock := Color("ffd069")
	ink.draw_arc(Vector2(21,-10),10,PI,TAU,16,lock,6,true)
	ink.draw_rect(Rect2(4,-5,34,26),lock)
	for x in [11,31]: ink.draw_line(Vector2(x,-11),Vector2(x,-4),lock,6)
	ink.draw_circle(Vector2(21,5),4,ROCK)
	ink.draw_rect(Rect2(19,5,4,9),ROCK)
	ink.draw_set_transform(Vector2.ZERO)
