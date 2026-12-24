extends "geometry.gd"
## P12 working view. The room owns the pendulum, spikes, sentry and pickup.
## Reuse their actual floor and anchor positions for the tower's architecture.
const INK := Color("171c37")
const INDIGO := Color("252f50")
const SLATE := Color("354970")
const SEA := Color("39778c")
const GLASS := Color("5993a0")
const SKY := Color("b3ddcc")
const BONE := Color("ffeec2")
const IVORY := Color("fff9da")
const GOLD := Color("ffc45f")
const BRONZE := Color("bc7646")
const COPPER := Color("c69a73")
const STRAW := Color("ffd578")
const RED := Color("d74832")
var wind: Node2D
var clock: Vector2
var lamp: Vector2
var bearings: Array[Vector2]
var bridge: Rect2
var beam: Rect2
var pillar: Rect2
var basket: Rect2
var long_drop: Rect2
var brake: Rect2
var lip: Rect2
var ledge: Rect2
var meadow: Rect2

func setup(data: Dictionary, options: Dictionary) -> void:
	super(data,options)
	var s: Array = data.solids
	meadow = FixedWorldProvider.rect(s[5])
	bridge = FixedWorldProvider.rect(s[6])
	pillar = FixedWorldProvider.rect(s[7])
	beam = FixedWorldProvider.rect(s[8])
	basket = FixedWorldProvider.rect(s[9])
	long_drop = FixedWorldProvider.rect(s[10])
	brake = FixedWorldProvider.rect(s[11])
	lip = FixedWorldProvider.rect(s[12])
	ledge = FixedWorldProvider.rect(data.ledges[0])
	clock = ledge.get_center() - Vector2(0,23)
	lamp = FixedWorldProvider.point(data.entrance.right) - Vector2(0,159)
	for fixture: Dictionary in data.devices:
		if fixture.id == "hazard.gear": bearings.append(Vector2(fixture.x,fixture.y))
	wind = Node2D.new()
	add_child(wind)
	wind.draw.connect(_wind)
	set_process(options.get("visible",true))

func _process(_delta: float) -> void:
	if is_visible_in_tree(): wind.queue_redraw()

func _box(x: float,y: float,w: float,h: float,c: Color) -> void:
	draw_rect(Rect2(x,y,w,h),c)

func _poly(v: Array, c: Color) -> void:
	var points := PackedVector2Array()
	for i in range(0,v.size(),2): points.append(Vector2(v[i],v[i+1]))
	draw_colored_polygon(points,c)

func _kite(x: float,y: float,w: float,h: float,c: Color) -> void:
	_poly([x-w,y,x,y-h,x+w,y,x,y+h],c)

func _arch(x: float,y: float,w: float,bottom: float,c: Color) -> void:
	var shape := PackedVector2Array([Vector2(x-w,bottom)])
	var rise := minf(w*1.3,bottom-y)
	for i in range(-14,15):
		var a := i*PI/28
		shape.append(Vector2(x+w*sin(a),y+rise*(1-cos(a)+absf(sin(2*a))*.16)))
	shape.append(Vector2(x+w,bottom))
	draw_colored_polygon(shape,c)

func _draw() -> void:
	_sky()
	_facade()
	_dial()
	_belfry()
	_supports()
	for shape: PackedVector2Array in contours: draw_colored_polygon(shape,INDIGO)
	# A diagonal section of the dial casing closes the upper right boundary.
	if not contours.is_empty():
		var rim := contours[0]
		for i in range(1,rim.size()):
			var a := rim[i-1]
			var b := rim[i]
			if b.x<=a.x or b.y<=a.y or b.x>bounds.end.x: continue
			var n := (b-a).normalized().orthogonal()
			for k in [0.0,12.0,42.0,49.0]:
				draw_line(a+n*k,b+n*k,BRONZE if k>24 else GOLD,3,true)
			for j in range(13):
				var hub := a.lerp(b,(j+.5)/13)+n*27.0
				_kite(hub.x,hub.y,5,10,GLASS)
	var rng := RandomNumberGenerator.new()
	rng.seed = 473
	for i in room.platforms.size():
		var r := room.platforms[i]
		if i in room.one_way_indices:
			_grating(r)
		elif r == bridge:
			_pier(r)
		elif r == beam or r == lip:
			_cornice(r)
		elif r == pillar or r == brake or r == long_drop or r == basket:
			_weight(r)
		elif r.position.y>=1350:
			_grass(r,rng)
		else:
			draw_rect(r,INK)
	for center in bearings:
		draw_circle(center,26,INK)
		draw_arc(center,22,0,TAU,40,GOLD,4,true)
	for spike: Dictionary in room.spike_strips:
		var teeth := FixedWorldProvider.rect(spike.bounds)
		draw_rect(teeth,Color("c92c253b"))
		if teeth.end.x == pillar.position.x:
			_box(teeth.end.x,teeth.position.y,14,teeth.size.y,RED)
			_poly([teeth.end.x,teeth.end.y,teeth.end.x+14,teeth.end.y,teeth.end.x,teeth.end.y+68],RED)

func _sky() -> void:
	draw_rect(bounds.grow(640),Color("f8f1c5"))
	for y in range(0,1560,10):
		_box(0,y,bounds.size.x,11,Color("3dabcc").lerp(Color("fff5c8"),pow(y/1560.0,.85)))
	for r in [330,278,230,155]: draw_circle(Vector2(662,678),r,IVORY if r==155 else Color("fffdd728"))
	for p: Vector3 in [Vector3(223,278,338),Vector3(0,730,507),Vector3(945,851,300),Vector3(365,1185,589)]:
		for j in range(3):
			var width := p.z*(1+j*.22)
			var row := PackedVector2Array()
			for i in range(-35,36):
				var a := i/35.0
				var h := (1-absf(a))*(.14+.05*cos(13*a+j)+.02*cos(22*a))
				row.append(Vector2(p.x+a*width,p.y+28*j-h*p.z))
			draw_colored_polygon(row,Color("fff9e27c"))
	for p: Vector3 in [Vector3(88,1077,31),Vector3(341,1290,15),Vector3(564,1254,39),Vector3(860,1297,19),Vector3(981,1150,27),Vector3(1080,1001,32)]:
		_spire(p.x,p.y,p.z,Color("b2cdb7"),Color("d1dfbc"))
	for i in 6:
		var band := PackedVector2Array([Vector2(0,2350)])
		for x in range(0,2200,38):
			var y := 1380+i*151+sin(.004*x+i*1.37)*66+sin(.008*x+i*.7)*27
			band.append(Vector2(x,y))
		band.append(Vector2(2200,2350))
		draw_colored_polygon(band,Color("b1cfad").lerp(Color("466979"),i/5.0))
		if i==0:
			for p: Vector3 in [Vector3(645,1481,27),Vector3(860,1512,20),Vector3(1090,1387,36)]:
				_spire(p.x,p.y,p.z,Color("81b4a2"),Color("96bca6"))
		if i==1:
			for j in range(5):
				var center := Vector2(233+j*265,1810)
				draw_arc(center,135,-PI,0,30,Color("739e96"),24,true)
				_box(center.x+119,1777,32,160,Color("739e96"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 214
	for i in 80:
		var p := Vector2(rng.randf_range(-83,1160),rng.randf_range(0,2270))
		draw_line(p,p+Vector2(rng.randf_range(62,216),-rng.randf_range(0,48)),Color("fff5d53c"),rng.randf_range(1,3),true)
	for p: Vector3 in [Vector3(210,398,33),Vector3(318,436,37),Vector3(403,367,20),Vector3(562,1095,29),Vector3(442,1162,24),Vector3(913,1317,21),Vector3(802,1398,16),Vector3(866,2014,17),Vector3(945,1979,25),Vector3(1032,2098,18)]:
		var x := p.x
		var y := p.y
		var w := p.z
		_poly([x-w,y-w*.31,x-w*.47,y-w*.26,x,y,x+w*.42,y-w*.47,x+w,y-w*.62,x+w*.42,y-w*.27,x,y+w*.23,x-w*.5,y-w*.15],STRAW if y>1500 else SEA)

func _spire(x: float,y: float,w: float,c: Color,lit: Color) -> void:
	_box(x-w,y,2*w,390,c)
	_box(x-w,y,w*.58,390,lit)
	_poly([x-w*1.4,y,x-w*.37,y-w*1.5,x,y-w*4.4,x+w*.37,y-w*1.5,x+w*1.4,y],c)
	_box(x-1,y-w*5,2,w*2,c)
	for j in 2:
		var top := y+j*123
		_box(x-w-2,top,w*2+4,5,lit)
		for i in range(-1,2): _arch(x+w*.56*i,top+11,w*.14,top+2*w,IVORY)

func _facade() -> void:
	for p: Vector3 in [Vector3(1064,552,27),Vector3(1122,423,28),Vector3(1164,333,43),Vector3(1204,701,39)]:
		_spire(p.x,p.y,p.z,GLASS,SKY)
	_box(1245,0,860,1812,SEA)
	for i in 6:
		var x := 1245+i*171
		_box(x,0,121,1740,GLASS)
		_box(x,0,41,1750,COPPER)
		_box(x,0,15,1750,BONE)
		for j in 3:
			_arch(x+58+j*33,920,12,1620,SEA)
			for k in 4: _kite(x+58+j*33,1012+k*150,6,24,SKY)
	# Recessed left transept. The repeated bays give the bell its scale.
	for i in range(5):
		var x := 1039+i*46
		if i==4:
			_poly([x,1620,x+97,1620,x+97,1740,x+63,1740,x,1646],COPPER)
			_poly([x,1635,x+35,1644,x+66,1738,x+44,1717],BONE)
		var y := -78+i*346
		_box(x,y,105,358,COPPER)
		_box(x,y,78,358,BONE)
		for k in range(3):
			_arch(x+16+31*k,y+24,12,y+331,SEA)
			_box(x+12+31*k,y+76,5,247,GLASS)
		_box(x-10,y,122,17,COPPER)
		_box(x-10,y,122,6,IVORY)
		for k in 4: _kite(x+7+k*28,y+13,6,10,GOLD)

func _dial() -> void:
	var outer := beam.position.y-clock.y-19
	# Nested drum, minute marks and brass spokes all terminate at the hub.
	for pair in [[1.0,SEA],[.975,BONE],[.941,COPPER],[.927,IVORY],[.91,SEA],[.85,BONE],[.838,SLATE],[.82,GLASS],[.683,SEA],[.66,BONE],[.645,SEA],[.57,GLASS],[.39,SKY]]:
		draw_circle(clock,outer*pair[0],pair[1])
	for i in 60:
		var a := TAU*i/60
		var d := Vector2.from_angle(a)
		var outer_mark := clock+d*outer*.876
		draw_circle(outer_mark,8 if i%5==0 else 4,BONE)
		draw_line(clock+d*outer*.812,clock+d*outer*(.694 if i%5==0 else .766),IVORY,10 if i%5==0 else 4,true)
		if i%5==0:
			var n := d.orthogonal()
			var rib := clock+d*outer*.583
			draw_colored_polygon(PackedVector2Array([clock+d*27,rib+n*46,rib+d*44,rib-n*46]),BONE)
			draw_line(clock+d*80,rib,Color("d2c7a0"),5,true)
	for f in [.89,.78,.605,.49,.4]:
		draw_arc(clock,outer*f,0,TAU,160,Color("fff4c997"),3,true)
	for a in [1.26,2.76]:
		var d := Vector2.from_angle(a)
		var n := d.orthogonal()
		var tip := clock+d*outer*.81
		var joint := clock+d*outer*.57
		draw_line(clock,joint,SEA,30,true)
		draw_line(clock,joint,GOLD,18,true)
		draw_line(clock,joint,IVORY,3,true)
		draw_colored_polygon(PackedVector2Array([joint-n*32,tip,joint+n*32,joint-d*33]),GOLD)
		draw_circle(joint,18,SEA)
		draw_circle(joint,10,IVORY)
	for p in [[106,SEA],[94,COPPER],[78,BONE],[71,GOLD],[56,SEA],[45,INDIGO]]: draw_circle(clock,p[0],p[1])

func _belfry() -> void:
	var x := lamp.x
	var bottom := bridge.position.y
	var foot := pillar.get_center().x
	_arch(x,bottom-897,x-foot+39,bottom,Color("3e647d"))
	_arch(x,bottom-871,x-foot+18,bottom,BONE)
	_arch(x,bottom-845,x-foot,bottom,GLASS)
	for i in 12:
		var bx := foot+60+i*47
		_box(bx,1030,12,540,SEA)
	var bell := x-34
	draw_arc(Vector2(bell,982),96,0,TAU,72,GOLD,32,true)
	draw_arc(Vector2(bell,982),99,0,TAU,72,IVORY,4,true)
	var waist := PackedVector2Array()
	for i in range(-36,37):
		var a := i/36.0
		waist.append(Vector2(bell+355*a,958+345*pow(absf(a),2.38)))
	waist.append(Vector2(bell+355,1364))
	waist.append(Vector2(bell-355,1364))
	draw_colored_polygon(waist,Color("eca254"))
	_poly([bell-294,1299,bell-204,1093,bell-98,982,bell-167,1091,bell-207,1294],Color("ffdc83"))
	for j in range(-4,5): _kite(bell+j*52,1138+2*j*j,15,39,BONE)
	for y in [1058,1199,1221,1298,1335]:
		var width := minf(344,355*pow((y-951)/345.0,.42))
		var rim := PackedVector2Array()
		for i in range(-20,21): rim.append(Vector2(bell+i*width/20,y+pow(i/20.0,2.0)*35))
		draw_polyline(rim,IVORY if y<=1221 else BRONZE,8 if y<=1221 else 26,true)
	_box(bell-354,1364,708,16,Color("ae6446"))
	_box(bell-362,1350,724,14,GOLD)
	_box(bell-362,1350,724,4,IVORY)
	for p in [[278,463,SEA],[251,435,BONE],[226,397,COPPER],[209,382,IVORY],[181,355,SEA],[152,330,SLATE],[133,304,GOLD],[119,292,BONE],[104,273,Color("793d44")],[91,260,INK]]:
		_arch(x,bottom-p[1],p[0],bottom,p[2])
	_box(x-230,bottom-249,27,249,COPPER)
	_box(x-230,bottom-249,12,249,IVORY)
	_kite(x-217,bottom-249,31,71,GOLD)
	_kite(x-217,bottom-249,16,46,IVORY)
	for i in 4:
		var w := 87+14*i
		_box(x-w,bottom-32+8*i,w*2,8,GOLD if i%2 else BRONZE)
	draw_line(lamp-Vector2(0,129),lamp,GOLD,3,true)
	_kite(lamp.x,lamp.y,15,29,IVORY)

func _supports() -> void:
	# The broken arch is split at the exact lips of the crossing.
	var a := meadow.end
	var b := bridge.position
	_poly([a.x-182,a.y,a.x-11,a.y,a.x-75,a.y+22,a.x-101,a.y+41,a.x-119,a.y+72],Color("6b8986"))
	_poly([a.x-124,a.y,a.x-16,a.y,a.x-80,a.y+17,a.x-113,a.y+50],Color("9ca996"))
	_poly([b.x,b.y+76,b.x-54,b.y+88,b.x-59,b.y+116,b.x-39,b.y+120,b.x-15,b.y+148,b.x,b.y+189],Color("65878b"))
	_poly([b.x,b.y+82,b.x-48,b.y+94,b.x-53,b.y+111,b.x-32,b.y+108,b.x,b.y+127],Color("9ca996"))
	var hinge := pillar.get_center().x
	var y := beam.end.y
	_poly([hinge-235,y,hinge,y,hinge,y+312,hinge-84,y+149,hinge-134,y+87],Color("97b4ac"))
	_box(hinge-28,pillar.end.y,56,bridge.position.y-pillar.end.y,Color("8caaab"))
	_box(hinge-16,pillar.end.y,8,bridge.position.y-pillar.end.y,Color("c3cfad"))
	_poly([lip.position.x,lip.end.y,lip.end.x,lip.end.y,clock.x+32,lip.end.y+84,clock.x,lip.end.y+189,clock.x-32,lip.end.y+84],Color("658d96"))
	for r in [basket,long_drop,brake]:
		for x in [r.position.x+19,r.end.x-19]:
			var start := beam.end.y if r==basket else -30.0
			_box(x-3,start,6,r.position.y-start,Color("956643"))
			_box(x-2,start,2,r.position.y-start,IVORY)
			for at in range(int(start+19),int(r.position.y),114):
				_kite(x,at,6,13,GOLD)

func _grass(r: Rect2, rng: RandomNumberGenerator) -> void:
	draw_rect(r,INK)
	var x := maxf(r.position.x,0)
	var y := r.position.y
	while x<r.end.x-8:
		var w := minf(r.end.x-x,rng.randf_range(9,24))
		_box(x,y,w,minf(r.size.y,rng.randf_range(26,116)),SLATE if rng.randf()<.22 else INDIGO)
		_box(x,y,w,minf(r.size.y,rng.randf_range(12,39)),Color("75434c") if rng.randf()<.5 else Color("995040"))
		x+=w
	x = maxf(r.position.x,0)
	while x<r.end.x-4:
		var h := rng.randf_range(7,29)
		if rng.randf()<.14: h*=1.85
		var c := IVORY if rng.randf()<.35 else STRAW
		_poly([x,y,x-h*.2,y-h*.55,x-h,y-h,x-h*.12,y-h*.57,x+5,y],c)
		if h>30:
			draw_line(Vector2(x-h*.6,y-h*.8),Vector2(x-h,y-h),c,4,true)
		x+=rng.randf_range(3,9)
	_box(r.position.x,y,r.size.x,9,Color("eb8c38"))
	_box(r.position.x,y,r.size.x,4,IVORY)

func _cornice(r: Rect2) -> void:
	draw_rect(r,INK)
	draw_rect(r.grow(-3),BRONZE,false,3)
	draw_rect(r.grow(-9),SLATE,false,3)
	for i in range(int(r.position.x+24),int(r.end.x-11),47):
		_kite(i,r.get_center().y+2,13,r.size.y*.27,SEA)
		_kite(i,r.get_center().y+2,6,r.size.y*.15,GOLD)
		draw_circle(Vector2(i+19,r.get_center().y+2),2,IVORY)
	_box(r.position.x,r.position.y,r.size.x,9,GOLD)
	_box(r.position.x,r.position.y,r.size.x,4,IVORY)
	_box(r.position.x,r.end.y-4,r.size.x,4,GOLD)

func _pier(r: Rect2) -> void:
	draw_rect(r,INK)
	for x in range(int(r.position.x+59),int(r.end.x),120):
		_box(x-52,r.position.y+45,104,r.size.y-45,INDIGO)
		_arch(x,r.position.y+111,44,r.end.y,SLATE)
		_arch(x,r.position.y+124,37,r.end.y,INK)
		_kite(x,r.position.y+218,23,67,SLATE)
		_kite(x,r.position.y+218,8,41,SEA)
		_box(x-49,r.position.y+90,5,r.size.y-90,SLATE)
	_cornice(Rect2(r.position,Vector2(r.size.x,68)))

func _weight(r: Rect2) -> void:
	var c := r.get_center()
	draw_rect(r,INK)
	draw_rect(r.grow(-4),GOLD,false,4)
	draw_rect(r.grow(-12),SLATE,false,4)
	var w := r.size.x*.5-18
	if r.size.y>350:
		_box(c.x-3,r.position.y+8,6,r.size.y-14,SLATE)
		for side: int in [-1,1]:
			var y := c.y+side*(r.size.y*.5-61)
			_kite(c.x,y,w,39,SEA)
			_kite(c.x,y,w-11,29,INK)
			_kite(c.x,y,8,19,IVORY)
			for j in 3:
				var at := c.y+side*(r.size.y*.5-30)*j/3.0
				_kite(c.x-w+6,at,5,13,GLASS)
				_kite(c.x+w-6,at,5,13,GLASS)
		_kite(c.x,c.y,w,w+73,GOLD)
		_kite(c.x,c.y,w-3,w+61,SLATE)
		draw_circle(c,w,BRONZE)
		draw_circle(c,w-4,INK)
		draw_arc(c,w-11,0,TAU,54,SEA,4,true)
		_kite(c.x,c.y,w*.27,w-6,GOLD)
		_kite(c.x,c.y,w*.14,w*.58,IVORY)
	else:
		var h := r.size.y*.5-30
		_kite(c.x,c.y,w,h,GOLD)
		_kite(c.x,c.y,w-4,h-9,INK)
		_kite(c.x,c.y,w*.65,h*.68,SEA)
		_kite(c.x,c.y,w*.34,h*.37,IVORY)
	for y in [r.position.y+15,r.end.y-19]:
		_box(r.position.x+5,y,r.size.x-10,5,BRONZE)
		for x in [r.position.x+16,r.end.x-16]: draw_circle(Vector2(x,y+2),4,IVORY)
	_box(r.position.x,r.position.y,r.size.x,5,IVORY)

func _grating(r: Rect2) -> void:
	draw_rect(r,BRONZE)
	for x in range(int(r.position.x),int(r.end.x),16):
		_box(x,r.position.y,13,6,GOLD)
		_box(x,r.position.y,13,2,IVORY)

func _wind() -> void:
	var t := float(room.get_meta("tick",0))/60
	_scarf(long_drop.position+Vector2(0,24),416,46,t)
	_scarf(long_drop.position+Vector2(0,34),313,33,t+.53)
	_scarf(Vector2(1038,125),633,74,t+1.2)
	_scarf(Vector2(1242,1280),413,47,t+.67)
	_scarf(Vector2(pillar.position.x,pillar.end.y-14),381,49,t+.8)
	for i in 145:
		var y := fposmod(i*237+t*13,2230)
		var x := fposmod(i*591-t*(73+23*(i%5)),1340)
		var a := Vector2(x,y+cos(i+3*t)*11)
		var shift := Vector2(6+i%7,-3-sin(i*4.0+2*t)*4)
		wind.draw_line(a,a+shift,Color("ffb63dc5") if i%2 else Color("fff9ded7"),1+i%2,true)
	for i in 4:
		var p := PackedVector2Array()
		for j in 61:
			var x := j*19.0-70
			p.append(Vector2(x,418+i*476+49*sin(t*.61+x*.005)-x*.091))
		wind.draw_polyline(p,Color("fffbde66"),1.5,true)
	wind.draw_circle(lamp,37+sin(t*3)*4,Color("ffd06824"))
	wind.draw_circle(lamp,65+sin(t*3)*11,Color("ffd06817"))
	wind.draw_circle(lamp,7+sin(t*3)*2,IVORY)
	for i in range(26):
		var p := clock+Vector2(26*sin(i+t),fposmod(53*i+t*73,lip.position.y-clock.y-55)+42)
		wind.draw_line(p,p+Vector2(0,5),IVORY,2,true)

func _scarf(pin: Vector2,length: float,height: float,t: float) -> void:
	var front := PackedVector2Array()
	var back := PackedVector2Array()
	for j in range(33):
		var u := j/32.0
		var wave := sin(u*8-t*3.65)+.33*sin(u*13-t*5)
		var p := pin+Vector2(-length*u,wave*height*sqrt(u)*.55)
		front.append(p)
		var tail := (u-.81)*height*1.45 if u>.81 else 0.0
		back.append(p+Vector2(0,height*(.67+.25*sin(u*5+t)-u*.31)+tail))
	front.append(front[-2].lerp(back[-2],.52))
	back.reverse()
	var silk := front.duplicate()
	silk.append_array(back)
	wind.draw_colored_polygon(silk,RED)
	wind.draw_polyline(front,STRAW,3,true)

