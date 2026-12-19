extends Node2D
## The bell trips the pawl on a common winding drum. Scenery only.
const INK := Color("1b2135")
const STEEL := Color("194054")
const BRONZE := Color("ac5440")
const GOLD := Color("ef9c58")
const SUN := Color("ffec9d")
const MINT := Color("97ffe6")
const DRUM := Vector2(1983,331)
const HEAD := Vector2(2276,363)
const BELL := Vector2(1880,369)

var raised := 0.0
var top := 0.0
var tick := 0.0
var impact := 100.0
var won := false
var ready_to_ring := false
var apron := Node2D.new()
var ground_cue := OS.get_environment("A07") == "G"
var clear_time := -1.0
var cast_light := false
var sole := Vector2.ZERO

func present(s: OrdinaryRoomSession, fight: WorldRoomEncounter, time: float, rejected_at: float) -> void:
	if not apron.is_inside_tree():
		apron.z_index = -4
		add_child(apron)
		apron.draw.connect(_tackle)
	var lift: WorldDandelionPlatform = s.get_node("Carrier7").right
	top = to_local(lift.global_position).y - lift.platform_size.y*.5
	raised = clampf(1.0 - lift.sink / lift.max_sink,0,1)
	tick = time
	impact = time - rejected_at
	won = s.state.has(fight.encounter.completion_flag)
	ready_to_ring = fight.arena.cleared and not fight.arena.failed and not won
	if ground_cue:
		if not ready_to_ring: clear_time = -1.0
		elif clear_time < 0.0: clear_time = time
		cast_light = ready_to_ring and not lift.carries_player()
		sole = Vector2(to_local(lift.global_position).x,top-2)
	apron.queue_redraw()
	queue_redraw()

func _tackle() -> void:
	# The fall passes behind the deck lip to the existing end bearing.
	var end := Vector2(2004,top+7)
	apron.draw_line(DRUM+Vector2(21,0),end,INK,4,true)
	apron.draw_line(DRUM+Vector2(20,0),end-Vector2.RIGHT,GOLD,1.2,true)
	for i in 12:
		var p := end - Vector2(0,41+i*20)
		if p.y <= DRUM.y: break
		apron.draw_line(p+Vector2(-2,0),p+Vector2(2,-2),BRONZE,3,true)
		apron.draw_line(p+Vector2(-2,-1),p+Vector2(2,-3),SUN,1,true)

func _rod(a: Vector2, b: Vector2, w: float) -> void:
	var n := (b-a).normalized().orthogonal()
	draw_line(a,b,INK,w,true)
	draw_line(a,b,STEEL,w*.57,true)
	draw_line(a+n*w*.28,b+n*w*.28,GOLD,1.2,true)

func _wheel(p: Vector2, r: float, spin: float) -> void:
	draw_set_transform(p,spin,Vector2.ONE*r/20.0)
	draw_circle(Vector2.ZERO,20,INK,true,-1,true)
	draw_circle(Vector2.ZERO,18,BRONZE,true,-1,true)
	draw_arc(Vector2.ZERO,15,-PI-spin,.02-spin,24,STEEL,3.2,true)
	draw_circle(Vector2.ZERO,16,INK,true,-1,true)
	for i in 6:
		var v := Vector2.RIGHT.rotated(i*PI/3)
		draw_line(v*4,v*16,STEEL,4,true)
		draw_line(v*6,v*15,BRONZE,2.7,true)
		draw_line(v*7,v*12,GOLD,1.7,true)
	draw_arc(Vector2.ZERO,17,-PI-spin,-.35-spin,24,SUN,1.3,true)
	draw_circle(Vector2.ZERO,7,STEEL,true,-1,true)
	draw_circle(Vector2.ZERO,5,INK,true,-1,true)
	draw_circle(Vector2.ZERO,3.6,GOLD,true,-1,true)
	draw_circle(Vector2(-1,-1),1.8,SUN,true,-1,true)
	draw_set_transform(Vector2.ZERO)

func _gate() -> void:
	var shake := sin(impact*57.0)*exp(-impact*8.0)*6.0
	var release := smoothstep(0.0,.24,raised)
	var y := 516.0-146.0*smoothstep(.12,1.0,raised)
	draw_set_transform(Vector2(shake*.4,0))
	for x in [2258,2272,2286,2300]:
		_rod(Vector2(x,356),Vector2(x,y),8)
		draw_rect(Rect2(x-5,y-9,10,7),INK)
		draw_rect(Rect2(x-4,y-8,8,2),GOLD)
	for h in [y-12,y-59]:
		if h > 374: _rod(Vector2(2251,h),Vector2(2307,h),8)
	if y > 414:
		# A short diagonal crank projects the lock into the deck camera.
		# Leave clearance under its eye for a runner on the bank.
		var bolt := Vector2(2211+shake+release*67,y-87-21*release)
		var base := Vector2(2275,y-49)
		_rod(bolt,base,15)
		draw_line(bolt,base,BRONZE,8,true)
		draw_line(bolt-Vector2(0,2),base-Vector2(0,2),GOLD,3,true)
		draw_line(bolt-Vector2(0,4),base-Vector2(0,4),SUN,1,true)
		_wheel(base,12,release*PI*.5)
		draw_set_transform(bolt)
		draw_arc(Vector2(0,-9),7,PI,TAU,14,INK,8,true)
		draw_arc(Vector2(0,-9),7,PI,TAU,14,GOLD,4,true)
		draw_circle(Vector2.ZERO,14,INK,true,-1,true)
		draw_circle(Vector2.ZERO,12,GOLD,true,-1,true)
		draw_circle(Vector2.ZERO,10,BRONZE,true,-1,true)
		draw_arc(Vector2.ZERO,11,PI,TAU,16,SUN,2,true)
		draw_circle(Vector2(0,-2),3.7,INK,true,-1,true)
		draw_line(Vector2.ZERO,Vector2(0,6),INK,4)
	draw_set_transform(Vector2.ZERO)
	_rod(Vector2(2245,361),Vector2(2313,361),24)
	_rod(Vector2(2245,372),Vector2(2313,372),6)

func _bell(strike: float) -> void:
	var sway := .061*sin(tick*3.2)+strike*.28
	draw_set_transform(BELL+Vector2(0,38-22*raised),sway)
	var light := MINT if ready_to_ring and not ground_cue else GOLD
	draw_circle(Vector2.ZERO,5,INK,true,-1,true)
	draw_circle(Vector2.ZERO,3,GOLD,true,-1,true)
	draw_line(Vector2(0,20),Vector2(0,34),INK,3)
	draw_circle(Vector2(0,32),4,light,true,-1,true)
	var silk := PackedVector2Array([Vector2(-3,35),Vector2(4,35),Vector2(1,45),Vector2(5,53),Vector2(-3,50),Vector2(-5,44)])
	draw_colored_polygon(silk,INK)
	draw_polyline(silk,light,1.5,true)
	var shell := PackedVector2Array([Vector2(-16,25),Vector2(-11,19),Vector2(-9,8),Vector2(-5,4),Vector2(5,4),Vector2(9,8),Vector2(11,19),Vector2(16,25),Vector2(16,27),Vector2(-16,27),Vector2(-16,25)])
	draw_colored_polygon(shell,STEEL)
	draw_polyline(shell,INK,4,true)
	draw_polyline(shell,GOLD,1.6,true)
	draw_line(Vector2(-7,8),Vector2(-10,20),SUN,2,true)
	draw_line(Vector2(-12,22),Vector2(12,22),light,2,true)
	draw_circle(Vector2(0,14),4.3,INK,true,-1,true)
	draw_circle(Vector2(0,14),3,light,true,-1,true)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	var spin := -raised*5.1
	var strike := sin(spin*3)*sin(raised*PI)
	if impact > .67: strike += sin((impact-.67)*19)*exp(-3*(impact-.67))
	_rod(Vector2(2276,0),HEAD,15)
	_rod(Vector2(2078,0),DRUM,11)
	_rod(Vector2(1900,0),BELL,5)
	_rod(BELL,DRUM,9)
	_rod(Vector2(2203,0),HEAD,7)
	_gate()
	var path := PackedVector2Array([Vector2(2211,414),HEAD,DRUM+Vector2(0,-17),BELL-Vector2(0,8),BELL+Vector2(0,38-22*raised)])
	if won: path[0] = path[0].lerp(HEAD,smoothstep(0,.24,raised))
	draw_polyline(path,INK,4,true)
	draw_polyline(path,GOLD,1.4,true)
	_wheel(HEAD,19,spin)
	_wheel(DRUM,23,spin)
	_wheel(BELL,12,spin)
	_bell(strike)
	if cast_light: _ground_glint(strike)
	if (ready_to_ring and impact < .82) or (won and raised < .88):
		var curve := Curve2D.new()
		if path[0].is_equal_approx(HEAD): path.remove_at(0)
		for p in path: curve.add_point(p)
		for i in 7:
			var f := (impact-i*.014)/.72
			if won: f = 1.0 - (raised - i*.016)/.75
			if f < 0 or f > 1: continue
			var p := curve.sample_baked(f*curve.get_baked_length())
			draw_circle(p,10,Color(MINT,.17),true,-1,true)
			draw_circle(p,4-i*.44,MINT,true,-1,true)
			draw_circle(p,2,Color.WHITE,true,-1,true)

# Light runs down the bell's silk, then breaks into a reflection on the lip.
func _ground_glint(strike: float) -> void:
	var age := minf(tick-clear_time,impact-.72)
	if age < 0: return
	var phase := fmod(age,2.3)
	var root := BELL+Vector2(0,38)
	var tip := root+Vector2(0,51).rotated(.061*sin(tick*3.2)+strike*.28)
	if phase < .84:
		for i in 9:
			var t := (phase-i*.018)/.68
			if t < 0 or t > 1: continue
			var p := root.lerp(tip,t/.30) if t < .30 else tip.lerp(sole,(t-.30)/.70)
			var fade := 1.0-i*.11
			draw_circle(p,7*fade,Color(MINT,.17*fade),true,-1,true)
			draw_circle(p,2.7*fade,MINT,true,-1,true)
	var u := clampf((phase-.64)/1.40,0,1)
	var shine := smoothstep(0,.085,u)*(1.0-smoothstep(.23,1,u))
	if shine <= 0: return
	draw_set_transform(sole,0,Vector2(1,.21))
	for i in 5:
		draw_circle(Vector2.ZERO,15+i*6,Color(MINT,.14*shine),true,-1,true)
	draw_set_transform(Vector2.ZERO)
	var spread := Vector2(34*smoothstep(0,.34,u),0)
	draw_line(sole-spread,sole+spread,Color(MINT,shine),3,true)
	draw_circle(sole,3.8,Color(Color.WHITE,shine),true,-1,true)
