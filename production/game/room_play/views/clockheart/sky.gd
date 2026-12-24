extends "../dawn/vista.gd"
## The sun and high cirrus, four receding ridges and the flower heads use
## the same brushwork as the other dawn rooms. The valley belongs to P12.
const SUN := Vector2(570,566)
const DRIFT := Vector2(.104,.079)

func build(data: Dictionary, _room: FixedWorldRoom, light: Texture2D, veil: Texture2D) -> void:
	g = data
	halo = light
	shadows = veil
	view = FixedWorldProvider.rect(data.bounds)
	for raw in data.solids.slice(0,6): edges.append(FixedWorldProvider.rect(raw))

func animate(t: float, camera: Rect2, offset: Vector2, _hero: Node2D) -> void:
	clock = t
	travel = offset
	view = camera
	queue_redraw()

func landscape() -> void:
	_daybreak()
	rays(sun,1850,.086)
	_gulls()
	# Atmospheric washes continue through the gate and down past the well.
	wash(Rect2(-850,1090,3700,760),Color("eeb7ac00"),Color("efc6ae"))
	wash(Rect2(-850,1850,3700,873),Color("efc6ae"),Color("659ea6"))
	if view.end.y < 690: return
	var high := travel*Vector2(.095,.071)
	_city(high)
	_bank(0,-640,1130,1.2,1.05,.081,Color("fff3e9d8"))
	# The causeway comes apart where the light spills into the lower valley.
	var middle := travel*Vector2(.066,.055)
	_viaduct(middle+Vector2(38,1457),6,206,.26)
	_belfry(middle+Vector2(251,1149),.56,.30)
	_belfry(middle+Vector2(1055,1025),.87,.36)
	_bank(1,-692,1304,1.2,1.13,.064)
	wash(Rect2(-850,1400,3700,484),Color("ffd8ae00"),Color("fdd8b4b8"))
	wash(Rect2(-850,1884,3700,498),Color("fdd8b4b8"),Color("88b6b900"))
	var near := travel*Vector2(.045,.035)
	_viaduct(near+Vector2(335,1627),5,274,.28)
	_belfry(near+Vector2(472,1372),.88,.44)
	_bank(2,-671,1568,1.18,1.21,.041)
	glow(Vector2(1050,1650)+near,347,"ffe8b8",.51)
	_bank(3,-705,1775,1.2,1.13,.035)
	mill(862,2160,.275,.41,Vector2(.032,.027))
	_bank(4,-780,2068,1.25,1.22,.021)
	wash(Rect2(-850,1885,3700,860),Color("28788a00"),Color("306a81ac"))

# On the plains plate the painted disc is centred at x=1064. Lay the
# two outer cloud wings separately so the aureole stays circular.
func _daybreak() -> void:
	sun = SUN+travel*DRIFT
	box(-900,-700,5000,4300,"efbea2")
	place(sun.x,sun.y,0,1.24)
	var sx := [0,825,1300,1672]
	var dx := [-3150,-478,472,2545]
	for j in 3:
		draw_texture_rect_region(Dawn.SKY,Rect2(dx[j],-520,dx[j+1]-dx[j],1440),
			Rect2(sx[j],0,sx[j+1]-sx[j],720))
	wash(Rect2(-3150,590,5695,330),Color("efbea200"),Color("efbea2"))
	draw_arc(Vector2.ZERO,109,0,TAU,96,Color("fff2ba52"),.8,true)
	reset()

func _bank(index: int, x: float,y: float,w: float,h: float,depth: float,tint:=Color.WHITE) -> void:
	var drift := Vector2(depth,depth*.84)
	field(index,Vector2(x,y)+travel*(drift-Dawn.PARALLAX[index]),Vector2(w,h),tint)

func _gulls() -> void:
	if view.position.y>980: return
	for bird: Vector3 in [Vector3(134,379,19),Vector3(184,402,15),Vector3(238,385,11),
			Vector3(326,796,11),Vector3(364,765,16),Vector3(294,763,9)]:
		var a := Vector2(bird.x,bird.y)+travel*DRIFT+Vector2(10*sin(clock*.39+bird.x),6*sin(clock*.7+bird.y))
		var lift := .31+.16*sin(clock*1.76+bird.y)
		place(a.x,a.y,-.11,bird.z)
		p([Vector2(-1,-lift),Vector2(-.53,-lift*.89),Vector2.ZERO,
			Vector2(.39,-lift*1.16),Vector2(1,-lift*1.34),Vector2(.42,-lift*.87),
			Vector2(.01,.14),Vector2(-.56,-lift*.67)],"fffadbca")
		reset()

func _city(offset: Vector2) -> void:
	for peak: Vector3 in [Vector3(-46,1100,.46),Vector3(147,1050,.47),Vector3(208,1112,.32),
			Vector3(278,1206,.21),Vector3(379,1176,.36),Vector3(476,1128,.42),
			Vector3(628,1145,.35),Vector3(685,1196,.24),Vector3(889,1126,.32),
			Vector3(952,935,.64),Vector3(1076,809,.75)]:
		_belfry(offset+Vector2(peak.x,peak.y),peak.z,.21)
	_belfry(offset+Vector2(84,854),.89,.44)
	_belfry(offset+Vector2(557,1003),.72,.34)
	wash(Rect2(-800,1010,3720,396),Color("ffe5ad00"),Color("f9d2a4d1"))
	wash(Rect2(-800,1406,3720,164),Color("f9d2a4d1"),Color("f9d2a400"))

func _belfry(at: Vector2, k: float, opacity: float) -> void:
	if not view.intersects(Rect2(at+Vector2(-80,-25)*k,Vector2(160,756)*k)): return
	place(at.x,at.y,0,k)
	var cool: Color = fade("766381",opacity)
	var roof: Color = fade("736078",opacity*1.62)
	var lit: Color = fade("ffdda1",opacity*1.14)
	var rim: Color = fade("ffeab6",opacity*1.42)
	var fog := Color(Color("eac2a8"),0)
	# A needle, a swept four-sided cap and three shafts of arched glass.
	l(Vector2(0,-15),Vector2(0,74),roof,1.9)
	dot(Vector2(0,2),4,lit)
	var apex := Vector2(0,10)
	p([apex,Vector2(14,97),Vector2(31,134),Vector2(55,160),Vector2(-55,160),
			Vector2(-31,133),Vector2(-14,97)],roof)
	var side := -1 if at.x>740 else 1
	p([apex,Vector2(14*side,97),Vector2(31*side,134),Vector2(55*side,160),Vector2(9*side,160)],lit)
	line([apex,Vector2(9*side,113),Vector2(27*side,160)],rim,2.2)
	for y in [93,126,144]:
		l(Vector2(-y*.14,y),Vector2(y*.14,y),cool,2.1)
	var stone := Color(Color("b48d8b"),minf(.94,opacity*2.1))
	var shade := Color(Color("695977"),opacity*.81)
	for j in 3:
		var y := 160+j*99
		var w := 40+j*6
		var d := 93-j*8
		wash(Rect2(-w,y,2*w,99),stone,stone.lightened(.08))
		box(-w if side>0 else -3,y,w+3,99,shade)
		box(-w if side>0 else w-9,y,9,99,cool)
		box(-w,y,w*2,13,shade)
		box(-w if side<0 else w-16,y,16,99,lit)
		for i in range(-1,2):
			var x := i*22
			p([Vector2(x-6,y+d),Vector2(x-6,y+24),Vector2(x,y+14),Vector2(x+6,y+24),
					Vector2(x+6,y+d)],rim if j==0 or i==side else cool)
		box(-w-7,y,2*w+14,8,roof)
		box(-w-8,y,2*w+16,2.5,rim)
		for s in [-1,1]:
			l(Vector2((w-3)*s,y+10),Vector2((w-3)*s,y+96),lit,2.4)
			if j==1:
				l(Vector2((w+11)*s,y-42),Vector2((w+11)*s,y+31),cool,3.6)
				l(Vector2((w+11)*s,y+31),Vector2(w*s,y+54),cool,3.6)
	wash(Rect2(-56,457,112,249),stone,fog)
	for x in [-48,-22,22,48]:
		wash(Rect2(x,457,6,215),lit,Color(lit,0))
	reset()

func _viaduct(origin: Vector2, count: int, pitch: float, opacity: float) -> void:
	var c: Color = fade("5f5878",opacity)
	var edge: Color = fade("ffcc9c",opacity*1.2)
	var w := pitch*.5
	var inner := w-14
	var stone := Color(Color("987b83"),opacity*.83)
	for i in count:
		var center := origin+Vector2(i*pitch,w)
		if not view.intersects(Rect2(center-Vector2(w,w+40),Vector2(pitch,535))): continue
		var first := .26 if i==2 else 0.
		var last := .41 if i==1 else 1.
		var start := PI*(1+first)
		var end := PI*(1+last)
		# One filled spandrel per span. Adjacent halves meet on the pier's
		# centreline, so the fog cannot darken twice at the springing.
		var span := PackedVector2Array()
		var left := -w if i!=2 else inner*cos(start)
		var right := w if i!=1 else inner*cos(end)
		span.append(center+Vector2(left,-w-12))
		span.append(center+Vector2(right,-w-12))
		if i!=1: span.append(center+Vector2(w,0))
		for j in 33:
			span.append(center+Vector2.from_angle(lerpf(end,start,j/32.))*inner)
		if i!=2: span.append(center-Vector2(w,0))
		draw_colored_polygon(span,stone)
		draw_arc(center,inner+8,start,end,36,c,15,true)
		draw_arc(center,inner+2,start,end,36,edge,2.4,true)
		for j in range(1,15):
			var u := j/15.
			if u<first or u>last: continue
			var n := Vector2.from_angle(PI*(1+u))
			draw_line(center+n*inner,center+n*(inner+15),c,2,true)
		if i==2: continue
		wash(Rect2(center-Vector2(w+14,0),Vector2(28,347)),stone,Color(stone,0))
		wash(Rect2(center-Vector2(w+13,0),Vector2(5,257)),edge,Color(edge,0))
		draw_rect(Rect2(center-Vector2(w+20,4),Vector2(40,11)),c)
