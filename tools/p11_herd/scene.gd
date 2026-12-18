extends Node2D

const MEADOW = preload("res://field_meadow.gd")
const LAND = preload("res://level.gd")
const WOOD := Color("#765139")
const GOLD := Color("#f6bd55")
const LIGHT := Color("#fffaba")
const STRAW := Color("#be7534")
const COAT := Color("#865437")

var w
var t := 0.0
var whole := false
var bounds := Rect2()
var clumps := PackedVector3Array()
var load_age := 9.0
var loaded := false
var signal_age := 9.0
var sweep_age := 9.0
var crystal_age := 9.0
var trail: Array[Vector2] = []
var loose_hay := Vector2.ZERO
var release_time := -1.0
var approaching := 0.0
var wake := Vector2(-2000,-2000)

func setup(world) -> void:
	w = world
	z_index = -10
	var backdrop := MEADOW.new()
	backdrop.z_index = -1
	add_child(backdrop)
	whole = str(w.args.get("pan","0")) == "1"
	var rng := RandomNumberGenerator.new()
	rng.seed = 43
	for f in LAND.FLOORS:
		var x: float = f.x + 15
		while x < f.y - 12:
			clumps.append(Vector3(x,f.z,rng.randf_range(11,21)))
			x += rng.randf_range(15,29)

func after() -> void:
	t = w.tick / 60.0
	signal_age += 1.0/60
	load_age += 1.0/60
	sweep_age += 1.0/60
	crystal_age += 1.0/60
	for ev in w.events:
		match ev.kind:
			"flock", "bell":
				if ev.data.get("i",-1) == 1:
					signal_age = 0
			"load":
				load_age = 0
				loaded = true
			"unload":
				loose_hay = Vector2(ev.x,ev.y)
				release_time = t
			"arrive": sweep_age = 0
			"restock": loaded = false
			"crystal": crystal_age = 0
	approaching = 0
	wake = Vector2(-2000,-2000)
	if w.beasts and w.beasts.herd.size() > 1:
		if w.beasts.cargo == "wind":
			trail.push_front(w.beasts.cargo_p)
		if trail.size() > 10 or (w.beasts.cargo != "wind" and not trail.is_empty()):
			trail.pop_back()
		var carrier = w.beasts.herd[1]
		if carrier.state == "deliver" and not loaded:
			approaching = clampf((2360-carrier.p.x)/160,0,1)
		for animal in w.beasts.herd:
			if animal.state in ["charge","deliver"] and absf(animal.p.x-w.camera.x) < 560:
				wake = animal.p
	queue_redraw()

func _poly(points: Array, color: Color) -> void:
	var p := PackedVector2Array()
	for i in range(0,points.size(),2):
		p.append(Vector2(points[i],points[i+1]))
	draw_colored_polygon(p,color)

func _windmill(i: int) -> void:
	var p: Vector2 = MEADOW.MILLS[i]
	if not bounds.has_point(p):
		return
	var scale_factor: float = MEADOW.SCALE[i]
	for blade in 4:
		draw_set_transform(p,blade*PI*.5-.52*t+i,Vector2.ONE*scale_factor)
		_poly([0,-2,54,-2,58,9,18,5],Color("#b9ab78"))
	draw_set_transform(Vector2.ZERO)
	draw_circle(p,6*scale_factor,Color("#ffedc1"))

func _wind() -> void:
	for c in clumps:
		var p := Vector2(c.x,c.y)
		if not bounds.has_point(p):
			continue
		var wave := sin(c.x*.024+t*4.4)*.8 + sin(c.x*.059+t*6.1)*.2
		var force := maxf(0,1.0-p.distance_to(wake)/99)
		var lean := c.z*(.78+.3*wave+force*.8)
		var h := c.z*(.94-.18*wave-.57*force)
		draw_set_transform(p)
		_poly([-4,0,-lean-6,-h*.83,0,-4,2,0],Color("#a29f5a"))
		_poly([1,0,2-lean,-h,6,-6,8,0],Color("#dca64b"))
		_poly([6,0,8-lean*.75,-h*.88,12,0],Color("#ffdc73"))
	draw_set_transform(Vector2.ZERO)
	# Bands of airborne straw travel parallel to the gap, below the actors.
	for j in 30:
		var x := fposmod(j*753.0-t*(133+j%4*22),3400)
		var y := 312 + (j*163)%352 + sin(t*1.7+j)*9
		if x > 2480: y = 620 + (j*37)%112 + sin(t*1.7+j)*8
		if x < 800: y = 383 + (j*37)%106 + sin(t*1.7+j)*6
		if not bounds.has_point(Vector2(x,y)) or (x >= 1930 and x <= 2580 and y > 530):
			continue
		var l := 20 + 5*cos(t*4+j)
		_poly([x,y,x+l*.6,y-4,x+l,y-3,x+l*.6,y-2],Color("#fff8ca"))
		if j%7 == 0:
			draw_polyline(PackedVector2Array([Vector2(x+28,y-1),Vector2(x+77,y-7),Vector2(x+121,y-7)]),Color("#fff5cf99"),1.5,true)

func _flag(top: Vector2, base: float, size: float) -> void:
	if not bounds.intersects(Rect2(top-Vector2(110,16),Vector2(126,base-top.y+30))):
		return
	draw_line(top,Vector2(top.x,base),WOOD,7)
	draw_line(top+Vector2(-2,0),Vector2(top.x-2,base),Color("#af7e4c"),2)
	draw_circle(top,6,WOOD)
	draw_set_transform(top,0,Vector2.ONE*size)
	var a := sin(t*6+top.x)*4
	var b := sin(t*6+top.x-1.7)*7
	_poly([-3,5,-45,6+a,-94,14+b,-71,21+b,-86,30+b,-42,24+a,-3,23],Color("#f2a532"))
	_poly([-11,5,-21,5,-31,23+a*.7,-21,23+a*.5],Color("#fffad0"))
	draw_set_transform(Vector2.ZERO)

func _bale(x: float,y: float,angle := 0.0,opacity := 1.0) -> void:
	draw_set_transform(Vector2(x,y-13),angle)
	_poly([-29,13,-28,-2,-18,-13,18,-13,28,-3,30,13],Color(WOOD,opacity))
	_poly([-26,10,-25,-1,-17,-11,17,-11,25,-2,27,10],Color(GOLD,opacity))
	_poly([-26,10,-25,-1,-15,-9,-12,4,26,3,27,10],Color(STRAW,opacity))
	for a in [-10,11]:
		draw_line(Vector2(a,-12),Vector2(a,11),Color(WOOD,opacity),3)
	draw_set_transform(Vector2.ZERO)

# Keep the same faceted silhouette in the thrown bale, on the animal and on the rack.
static func draw_crystal(canvas: Node2D, p: Vector2, size := 1.0, opacity := 1.0) -> void:
	canvas.draw_set_transform(p,0,Vector2.ONE*size)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(0,-24),Vector2(18,-2),Vector2(0,24),Vector2(-18,-2)]),Color(WOOD,opacity))
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(0,-18),Vector2(13,-2),Vector2(0,18),Vector2(-13,-2)]),Color("#ffb321",opacity))
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(0,-18),Vector2(4,-3),Vector2(0,18),Vector2(-13,-2)]),Color("#ffec60",opacity))
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(0,-16),Vector2(-3,-2),Vector2(-12,-2)]),Color(Color.WHITE,opacity))
	canvas.draw_set_transform(Vector2.ZERO)

func _worker(origin: Vector2, action: float, fork: bool) -> void:
	var bob := sin(t*3.2)*1.2 + (4 if fork else -4)*action
	var lean := (6 if fork else -4)*action
	draw_set_transform(origin)
	for a in [-7,6]:
		draw_line(Vector2(a,-1),Vector2(a*.56,-18),WOOD,6)
	draw_set_transform(origin+Vector2(lean,bob))
	_poly([-10,-13,-6,-29,6,-29,11,-13],WOOD)
	_poly([-10,-15,-6,-28,0,-28,4,-15],STRAW)
	draw_circle(Vector2(2,-32),7,WOOD)
	_poly([-11,-26,-3,-29,7,-26,0,-23],LIGHT)
	_poly([-13,-35,-6,-39,-3,-44,5,-44,8,-39,16,-35],GOLD)
	draw_line(Vector2(-13,-35),Vector2(16,-35),WOOD,2)
	draw_line(Vector2(-2,-24),Vector2(-12,-21),WOOD,3)
	if fork:
		draw_line(Vector2(2,-25),Vector2(15,-22),COAT,4)
		draw_set_transform(origin+Vector2(lean,bob-21),-.32+.5*action)
		draw_line(Vector2(-16,0),Vector2(33,0),WOOD,3)
		for a in [-4,0,4]:
			draw_line(Vector2(30,0),Vector2(36,a),WOOD,2)
			draw_line(Vector2(36,a),Vector2(44,a),WOOD,2)
	else:
		var hand := Vector2(14,-26-18*action)
		draw_line(Vector2(3,-25),hand,COAT,5)
		draw_set_transform(origin+Vector2(lean,bob)+hand,action*(2.8+.35*sin(23*t)))
		draw_line(Vector2.ZERO,Vector2(0,7),WOOD,3)
		_poly([-8,18,-5,6,5,6,8,18],WOOD)
		_poly([-5,16,-3,8,3,8,5,16],GOLD)
		draw_line(Vector2(-8,18),Vector2(8,18),LIGHT,2)
		draw_circle(Vector2(0,20),2.5,WOOD)
	draw_set_transform(Vector2.ZERO)

func _barn() -> void:
	_flag(Vector2(810,341),634,1.0)
	_flag(Vector2(2215,403),568,1.0)
	_flag(Vector2(3035,600),768,.89)
	for p in [Vector2(418,518),Vector2(882,634),Vector2(1464,842),Vector2(1525,842),Vector2(1995,568),Vector2(2056,568),Vector2(2025,542),Vector2(2259,568),Vector2(2320,568),Vector2(3231,768)]:
		if bounds.has_point(p):
			_bale(p.x,p.y)
	if bounds.has_point(Vector2(2178,568)):
		var raised := smoothstep(0,.19,signal_age)*(1-smoothstep(.45,.7,signal_age))
		var lift := maxf(raised,maxf(approaching,clampf(1-load_age*2.5,0,1)))
		_worker(Vector2(2178,568),lift,false)
		if signal_age > .18 and signal_age < .43:
			var r := 12+68*(signal_age-.18)
			draw_arc(Vector2(2183,507),r,-2.68,-.45,14,LIGHT,2,true)
			draw_arc(Vector2(2183,507),r+6,-2.4,-.72,14,LIGHT,2,true)
		if not loaded:
			var x := 2289-161*approaching
			var y := 542-74*approaching-74*sin(approaching*PI)
			_bale(x,y,-approaching*TAU,w.beasts.herd[1].returning)
			if approaching > .1 and w.beasts.cargo == "barn":
				draw_crystal(self,Vector2(x,y-15),.6*smoothstep(.1,.5,approaching))


func _rack() -> void:
	_flag(Vector2(1520,172),212,.92)
	var action := sin(clampf(sweep_age*1.8,0,1)*PI)
	_worker(Vector2(1367,360),action,true)
	draw_set_transform(Vector2(1492,278),.14*sin(t*3)+action*.45)
	_poly([-10,34,-4,0,5,0,11,34,0,29],Color("#d69942"))
	draw_line(Vector2(-7,7),Vector2(7,7),WOOD,3)
	draw_set_transform(Vector2.ZERO)
	draw_set_transform(LAND.CRYSTAL)
	_poly([-23,7,-15,7,0,21,15,7,23,7,13,23,16,29,-16,29,-13,23],WOOD)
	_poly([-18,11,0,24,18,11,10,25,-10,25],GOLD)
	draw_set_transform(Vector2.ZERO)
	if w.beasts.cargo == "rack":
		draw_crystal(self,LAND.CRYSTAL+Vector2(0,sin(t*4)*2))
	elif crystal_age < .45:
		for i in 8:
			var n := Vector2.RIGHT.rotated(i*PI/4)
			var p := LAND.CRYSTAL+n*(16+crystal_age*60)
			draw_line(p,p+n*(11-20*crystal_age),LIGHT,3)
	# Grain drifts from the teeth even before the first unloading.
	for i in 21:
		var age := sweep_age-i*.009
		if i < 4:
			age = fposmod(t+i*.33,1.32)
		if age < 0 or age > 1.32:
			continue
		var x := 1460+(i*29)%43 - age*(161+i*7)
		var y := 446-3*(i%6)-sin(age*5)*(7+2*(i%4))+age*age*24
		_poly([x,y,x+8,y-4,x+13,y-3,x+4,y+1],GOLD if i%2 else LIGHT)

func _wind_cargo() -> void:
	var age := t-release_time
	if age < .45:
		for i in 10:
			var x := loose_hay.x+(i*19)%48-28-age*(280+i*28)
			var y := loose_hay.y+(i*7)%20-9-sin(age*6)*(16+i*5)
			var c := GOLD if i%2 else STRAW
			_poly([x,y,x+9,y-5,x+17,y-4,x+5,y+1],Color(c,1-smoothstep(.12,.45,age)))
	for i in range(1,trail.size()):
		var fade := (trail.size()-i)*.08
		draw_line(trail[i-1],trail[i],Color(LIGHT,fade),3+fade*11,true)
	if w.beasts.cargo == "wind":
		draw_crystal(self,w.beasts.cargo_p,.75+.25*smoothstep(0,10,trail.size()))

func _draw() -> void:
	if not w:
		return
	bounds = Rect2(-200,-200,3800,1590) if whole else Rect2(w.camera-Vector2(560,365),Vector2(1120,730))
	for i in MEADOW.MILLS.size():
		_windmill(i)
	_wind()
	_barn()
	if bounds.intersects(Rect2(1170,160,402,350)):
		_rack()
	_wind_cargo()
