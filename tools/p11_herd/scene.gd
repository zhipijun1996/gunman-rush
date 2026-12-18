extends Node2D

const VISTA = preload("res://vista.gd")
const MEADOW = preload("res://field_meadow.gd")
const LAND = preload("res://level.gd")
const BALE = preload("res://light_bale.gd")
const INK := Color("312943")
const GOLD := Color("eba159")
const LIGHT := Color("fff3b3")
const STRAW := Color("ab5942")
const DEEP := Color("244857")
const SEA := Color("368582")
const BARN := Vector2(2178,568)
const RECEIVER := Vector2(1367,360)

var wind := preload("res://light_wind.gd").new()
var hands := preload("res://light_hands.gd").new()
var cargo := Node2D.new()
var w
var t := 0.0
var whole := false
var bounds := Rect2()
var load_age := 9.0
var loaded := false
var signal_age := 9.0
var signal_hold := 0.
var signal_lift := 0.
var sweep_age := 9.0
var pickups: Array[Dictionary] = []
var visual: PlainsStageVisual
var trail: Array[Vector2] = []
var loose_hay := Vector2.ZERO
var release_time := -1.0
var approaching := 0.0

func setup(world) -> void:
	w = world
	z_index = -10

	var vista := VISTA.new()
	vista.z_index = -2
	add_child(vista)
	vista.setup(w)
	var backdrop := MEADOW.new()
	backdrop.z_index = -1
	add_child(backdrop)
	backdrop.setup(w)
	add_child(wind)
	wind.setup(w)
	if not w.wallet.claimed:
		pickups.append(PlainsLootMotion.restore(w.wallet.unit,0))
		visual = PlainsStageVisual.new()
		visual.configure(self)
		visual.z_as_relative = false
		visual.z_index = 4
		visual.hide()
		add_child(visual)
	whole = str(w.args.get("pan","0")) == "1"
	var stacks := Node2D.new()
	stacks.show_behind_parent = true
	stacks.draw.connect(_stacks.bind(stacks))
	add_child(stacks)
	cargo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	cargo.z_as_relative = false
	cargo.z_index = 3
	cargo.draw.connect(_wind_cargo)
	add_child(cargo)

func after() -> void:
	t = w.tick / 60.0
	signal_age += 1.0/60
	load_age += 1.0/60
	sweep_age += 1.0/60
	for ev in w.events:
		match ev.kind:
			"flock", "bell":
				if ev.data.get("i",-1) == 1:
					signal_age = 0
					signal_hold = 1.16 if ev.kind=="flock" else .48
			"load":
				load_age = 0
				loaded = true
			"unload":
				loose_hay = Vector2(ev.x,ev.y)
				release_time = t
			"arrive": sweep_age = 0
			"restock": loaded = false
	# A bell can answer the flushed flock while the hand is still raised.
	var target := 1. if signal_age<signal_hold else 0.
	signal_lift = move_toward(signal_lift,target,.14 if target>0 else .067)
	approaching = 0
	if w.beasts and w.beasts.herd.size() > 1:
		if w.beasts.cargo == "wind":
			trail.push_front(w.beasts.cargo_p)
		if trail.size() > 10 or (w.beasts.cargo != "wind" and not trail.is_empty()):
			trail.pop_back()
		var carrier = w.beasts.herd[1]
		if carrier.state == "deliver" and not loaded:
			approaching = clampf((2360-carrier.p.x)/160,0,1)
	wind.after()
	cargo.z_index = 3 if loaded or approaching>.3 else -9
	cargo.queue_redraw()
	if visual: _sync_coin()
	queue_redraw()

func global_player_position() -> Vector2:
	return w.player.global_position

func _barn_bale() -> Vector2:
	return Vector2(2289-161*approaching,542-74*approaching-74*sin(approaching*PI))

# The carrier owns the path until the coin rests on the rack. The formal
# visual owns the spin, scale, shader and final collection animation.
func _sync_coin() -> void:
	var coin := pickups[0]
	var carrier = w.beasts.herd[1]
	coin.position = w.beasts.cargo_p
	coin.loot_settled = w.beasts.cargo != "wind"
	coin.claimed = w.wallet.claimed
	visual.visible = true
	visual.modulate = Color.WHITE
	match w.beasts.cargo:
		"barn":
			coin.position = _barn_bale()-Vector2(0,15)
			visual.visible = approaching > .1
		"bale":
			var fade := smoothstep(0,.54,carrier.age) if carrier.state == "sink" else 0.0
			coin.position += Vector2(-78,60)*fade
			visual.modulate.a = 1.0-fade
			visual.visible = carrier.state != "gone"

func _poly(points: Array, color: Color) -> void:
	var p := PackedVector2Array()
	for i in range(0,points.size(),2):
		p.append(Vector2(points[i],points[i+1]))
	draw_colored_polygon(p,color)

func _stacks(n: Node2D) -> void:
	var i := 0
	for p in [Vector2(418,518),Vector2(876,634),Vector2(1464,842),Vector2(1524,842),
			Vector2(1995,568),Vector2(2055,568),Vector2(2006,542),Vector2(2259,568),
			Vector2(2319,568),Vector2(3231,768)]:
		n.draw_line(p-Vector2(29,1),p+Vector2(32,-1),Color(INK,.51),4,true)
		var tilt := -.17 if p.y==542 else sin(i*4.3)*.055
		BALE.draw(n,p-Vector2(0,15),tilt,1.,i+1)
		i += 1

func _flag(top: Vector2, base: float, size: float, dark := false) -> void:
	if not bounds.intersects(Rect2(top-Vector2(110,16),Vector2(126,base-top.y+30))):
		return
	draw_line(top,Vector2(top.x,base),INK,5.5,true)
	draw_line(top-Vector2(1,0),Vector2(top.x-1,base),STRAW,2.7,true)
	draw_line(top-Vector2(2,0),Vector2(top.x-2,base),GOLD,.9,true)
	for p in [top,top+Vector2(0,22)*size,Vector2(top.x,base-8)]:
		draw_line(p+Vector2(0,1),p+Vector2(0,7),DEEP,8,true)
		for j in 3:
			draw_line(p+Vector2(-4,j*2+1),p+Vector2(4,j*2+3),GOLD,1.2,true)
	draw_circle(top-Vector2(0,3),5.8,INK,true,-1,true)
	draw_circle(top-Vector2(0,3),4.4,STRAW,true,-1,true)
	draw_circle(top-Vector2(1.4,4),2.8,GOLD,true,-1,true)
	draw_circle(top-Vector2(2,5),1.7,LIGHT)
	# A travelling fold tightens the hoist before reaching the two tails.
	draw_set_transform(top,0,Vector2.ONE*size)
	var upper := Vector2(-3,7)
	var lower := Vector2(-3,25)
	var phase := t*5.4+top.x*.031
	var last := SEA if dark else GOLD
	for i in range(1,18):
		var u := i/17.
		var fold := sin(phase-7*u)
		var v := 7+u*(5+6*fold+3*sin(phase*1.6-u*11))
		var a := Vector2(-3-i*5,v)
		var b := a+Vector2(0,18-7*u+2*u*cos(phase-7*u))
		var tint := SEA if dark else GOLD
		var col := tint.lerp(DEEP if dark else STRAW,.32+.29*fold)
		if i == 4 or i == 6: col = LIGHT.lerp(tint,.28)
		if i <= 13:
			var c := col if i in [4,5,6,7] else last
			draw_polygon([upper,a,b,lower],[c,col,col.darkened(.16),c.darkened(.16)])
			last = col
			draw_line(upper,a,Color(LIGHT,.72),1.15,true)
			draw_line(lower,b,Color(INK,.48),.95,true)
		elif i == 17:
			var c := (upper+lower)*.5
			draw_colored_polygon([upper,a,c],tint)
			draw_colored_polygon([lower,b,c],col)
			draw_line(upper,a,Color(LIGHT,.72),1.15,true)
		if i <= 13:
			upper = a
			lower = b
	draw_set_transform(Vector2.ZERO)

func _barn() -> void:
	_flag(Vector2(748,379),518,.78,true)
	_flag(Vector2(2468,381),568,1.)
	_flag(Vector2(2920,643),768,.74,true)
	if not bounds.has_point(BARN): return
	var raise := smoothstep(0.,1.,signal_lift)
	var shake := raise*sin(t*27)*(1.-smoothstep(.41,.68,signal_age))
	var dip := maxf(approaching,1-smoothstep(0,.41,load_age))
	var bell := hands.draw(self,BARN,t,false,raise,dip,shake)
	if signal_age > .12 and signal_age < .44:
		var u := (signal_age-.12)/.32
		for j in 2:
			var r := 11+15*u+j*5
			draw_arc(bell,r,-1.45+j*.22,.63-j*.16,12,Color(LIGHT,1.-u),1.94,true)

func _rack() -> void:
	_flag(Vector2(1520,172),212,.85)
	var age := t-release_time
	var reach := smoothstep(.48,.91,age)*(1-smoothstep(1.19,1.64,age)) if release_time>=0 else 0.
	var dip := sin(clampf(sweep_age*2.1,0.,1.)*PI)
	hands.draw(self,RECEIVER,t,true,reach,dip,0.)
	draw_set_transform(Vector2(1492,278),.18*sin(t*3.8)-.24-dip*.43)
	draw_line(Vector2.ZERO,Vector2(0,12),INK,2,true)
	_poly([-11,33,-5,8,5,8,10,34,4,29,-1,33,-4,27],STRAW)
	_poly([-9,31,-4,9,3,9,-1,29,-4,24],GOLD)
	_poly([-8,27,-4,9,-2,10],LIGHT)
	draw_line(Vector2(-6,10),Vector2(6,10),DEEP,5)
	draw_line(Vector2(-6,8),Vector2(6,8),GOLD,1.5)
	# Woven receiving basket. Leave the full diameter of the spinning coin clear.
	draw_set_transform(LAND.RACK)
	_poly([-23,8,-12,13,2,16,15,12,24,8,19,21,11,29,-13,29,-20,21],INK)
	_poly([-20,12,-11,15,0,18,21,12,13,24,-13,24],STRAW)
	for x in range(-16,17,4):
		draw_line(Vector2(x,17-absf(x)*.17),Vector2(x*.64,25),GOLD,2,true)
	for y in [12,17,21]:
		draw_polyline([Vector2(-19,y),Vector2(-8,y+4),Vector2(6,y+4),Vector2(19,y)],LIGHT if y==12 else STRAW,1.45,true)
	_poly([-14,24,14,24,12,27,-11,27],SEA)
	draw_set_transform(Vector2.ZERO)

func _wisp(p: Vector2, angle: float, tint: Color, radius: float) -> void:
	var a := Vector2.from_angle(angle)*radius
	var h := a.orthogonal()*.22
	cargo.draw_colored_polygon([p-a,p+h,p+a,p-h*.72],tint)
	cargo.draw_line(p-a,p+h,Color(LIGHT,tint.a),.95,true)

func _wind_cargo() -> void:
	if not loaded and bounds.has_point(Vector2(2210,490)):
		var bale := _barn_bale()-Vector2(0,15)
		BALE.draw(cargo,bale,-.51*sin(TAU*approaching),w.beasts.herd[1].returning)
	if release_time < 0: return
	var age := t-release_time
	if age < .45:
		# Two bindings spring open and stream west ahead of the chaff.
		for side in [-1,1]:
			var tie := PackedVector2Array()
			for j in 11:
				var u := j*.1
				var drift := Vector2(-age*(157+side*43), -sin(age*6)*(46+side*17))
				var uncoil := smoothstep(0,.16,age)
				var knot := loose_hay+drift+Vector2(side*12,-14+28*u)
				knot.x += sin(age*16+u*8)*7-44*uncoil*u
				knot.y += 9*uncoil*sin(age*13+6*u)
				tie.append(knot)
			var opacity := 1.-smoothstep(.16,.45,age)
			cargo.draw_polyline(tie,Color(DEEP,opacity),2.9,true)
			cargo.draw_polyline(tie,Color(LIGHT,.88*opacity),1.,true)
	if age < .78:
		# Straw fans out from the two opened ties as the sheaf breaks apart.
		for i in 24:
			var phase := i*18.73
			var x := loose_hay.x+24*cos(phase)-age*(60+i*19)
			var y := loose_hay.y+10*sin(phase)-sin(age*4.9)*(12+(i*19)%75)+age*age*40
			var c := GOLD if i%3 else STRAW
			_wisp(Vector2(x,y),phase+age*7,Color(c,1.-smoothstep(.22,.78,age)),5+i%6)
	for i in range(1,trail.size()):
		var fade := (trail.size()-i)*.084
		cargo.draw_line(trail[i-1],trail[i],Color(GOLD,fade*.43),2+fade*12,true)
		cargo.draw_line(trail[i-1],trail[i],Color(LIGHT,fade),1.5+fade*3,true)
		if i%2 == 0:
			_wisp(trail[i]+Vector2(0,11*sin(t*17+i)),.43*sin(t*17+i),Color(LIGHT,fade),6.)
	if w.beasts.cargo == "wind":
		# A small cool occlusion behind the turning edge, below the formal sprite.
		var p: Vector2 = w.beasts.cargo_p
		var fade := smoothstep(0.,.12,age)*(1.-smoothstep(.9,1.,age))
		cargo.draw_texture_rect(wind.radial,Rect2(p-Vector2(15,18),Vector2(31,39)),false,Color(DEEP,.63*fade))
	if sweep_age < .68:
		for i in 12:
			var x := (i-7)*18*sweep_age
			var y := -sin(sweep_age*4.2)*(12+(i*13)%44)+sweep_age*26.
			_wisp(LAND.RACK+Vector2(x,y),i+sweep_age*9,Color(GOLD,1.-smoothstep(.26,.68,sweep_age)),4.7)

func _draw() -> void:
	if not w: return
	bounds = Rect2(-200,-200,3800,1590) if whole else Rect2(w.camera-Vector2(560,365),Vector2(1120,730))
	_barn()
	if bounds.intersects(Rect2(1170,160,402,350)):
		_rack()
