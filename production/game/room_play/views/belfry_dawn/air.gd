extends "res://rooms/plains/p06/visual/paint.gd"
## Fixed window, turning sail shadow, and the air it draws down the well.
## The clapper shares the jolt from the real shutters and the last chime.
const Strokes = preload("res://game/room_play/views/causeway_dawn/strokes.gd")
const SUN := Color("ffe5a1")
const SHADE := Color("111631")
const CRADLE := Vector2(494,0)
const WINDOW := Vector2(211,12)
var blade: Texture2D
var paint := Strokes.new()
var time := 0.
var seal := -1.
var release := -1.
var chime := -1.
var wind := 0.
var motes: Array[Vector4] = []

func setup() -> void:
	rng.seed = 37757
	for i in 92:
		motes.append(Vector4(r(0,864),r(0,502),r(16,46),r(.6,2.3)))

func _draw() -> void:
	var contest := smoothstep(0.,.32,seal)*(1.-smoothstep(0.,.78,release))
	var calm := smoothstep(0.,1.76,release)
	_clapper()
	# Reduced direct daylight while the street baffle is across the shaft.
	if contest>0:
		draw_polygon([Vector2(-14,-14),Vector2(814,-14),Vector2(814,462),Vector2(-14,462)],
			[Color(SHADE,.37*contest),Color(SHADE,.22*contest),Color(SHADE,.05*contest),Color(SHADE,.06*contest)])
	_sails(contest,calm)
	_pennant(Vector2(59,107),33.,123.,true)
	_pennant(Vector2(709,107),43.,137.,false)
	_dust(contest,calm)

func _clapper() -> void:
	var angle := -.04+.014*sin(1.5*time)
	for age: float in [seal,release,chime]:
		if age>0 and age<8:
			angle += .42*exp(-1.05*age)*sin(age*4.86)
	var pin := CRADLE+Vector2(0,110).rotated(-.058)
	draw_set_transform(pin,angle)
	draw_polygon([Vector2(-9,0),Vector2(9,0),Vector2(9,70),Vector2(-9,70)],
		[Color("1c2036"),Color("121b32"),Color("566064"),Color("334154")])
	box(-6,1,3,62,"664d4e")
	beam(Vector2(-5,8),Vector2(-5,55),1.4,"99705a")
	for y in [52.,58.,64.]:
		oval(Vector2(0,y),12,4,"24253a")
		oval(Vector2(-2,y-2),10,3,"96695b")
		oval(Vector2(3,y-2),7,3,"51434b")
		l(Vector2(-8,y-4),Vector2(-3,y-3),"db9b66",.85)
		l(Vector2(7,y),Vector2(11,y-2),"517579",.9)
	for i in 7:
		var a := i/7.
		oval(Vector2(-a*10,82-a*4),17.-14*a,20.-16*a,Color("304151").lerp(Color("926b57"),a))
	oval(Vector2(3,85),10,13,"354253")
	oval(Vector2(-11,78),2.4,5,"b28264")
	draw_arc(Vector2(-1,82),16,1.04,2.4,15,Color("62908070"),1.65,true)
	draw_arc(Vector2(0,82),17,3.37,4.87,15,Color("ffc7805e"),1.4,true)
	reset()

func _sails(contest: float, calm: float) -> void:
	var turn := .8+time*.173+.025*sin(time*1.4)
	for i in 4:
		draw_set_transform(WINDOW,turn+i*PI*.5)
		draw_texture_rect(blade,Rect2(6,-63,125,126),false,Color("69314e",.24-.08*calm))
	reset()
	var sunlit := .76-.36*contest+.39*calm
	for i in 11:
		var x := 147.+i*16+13*cos(i*3.1-time*.75)
		var a := Vector2(x,-9)
		var b := a+Vector2(188+27*cos(i*5.2),460)
		var w := Vector2(19+14*cos(i*1.4),0)
		var pulse := .5+.5*cos(4.*turn+4.73*i)
		var lit := Color(SUN,sunlit*(.017+.073*pulse))
		var dim := Color(SUN,0)
		paint.face([a,a+w,b+w*1.7,b],[lit,lit,dim,dim])
		paint.face([a,a+w*.12,b+w*.18,b],[lit,lit,dim,dim])
	paint.finish(self)
	glow(WINDOW,174,"fff7ad",sunlit*.23)
	glow(Vector2(317,186),156,"ffc577",.1+.04*sin(4.*turn))
	if calm>0:
		var pos := Vector2(310,308)
		draw_texture_rect(halo,Rect2(pos-Vector2(335,205),Vector2(670,410)),false,Color("ffd28f",.28*calm))

func _pennant(at: Vector2, width: float, height: float, warm: bool) -> void:
	var hue := Color("ae4e43") if warm else Color("31636d")
	var phase := time*2.8-at.x*.009
	var breeze := 1.+.29*sin(phase*.43)
	var old := PackedVector2Array()
	var tones: Array[Color] = []
	var seams: Array[PackedVector2Array] = []
	for i in 11: seams.append(PackedVector2Array())
	for i in 17:
		var v := i/16.
		var row := PackedVector2Array()
		var colors: Array[Color] = []
		for j in 11:
			var u := j/10.
			# Parameterize the split hem along the cloth itself. The two
			# tails can stream out at different angles without turning over.
			var fork := maxf(0.,1.-absf(u-.6)*2.)
			var drop := v-fork*.21*v*v*v
			var fold := phase-drop*5.1
			var sweep := drop*drop*(19.+sin(fold)*8.)*breeze+6*drop*sin(fold*.7)
			var center := at+Vector2(sweep,drop*height-drop*drop*(6.+5.*cos(fold)))
			var rib := sin(u*14.4+fold*.63)
			var point := center+Vector2(width*(u-.5)*(1.-.04*drop)+drop*rib*1.4,drop*rib*1.3)
			row.append(point)
			seams[j].append(point)
			var color := hue.lerp(Color("20223c"),.28+.2*rib+.04*sin(u*23.1))
			color = color.lerp(Color("738b90"),drop*.57)
			colors.append(color)
			if i and j:
				paint.face([old[j-1],old[j],point,row[j-1]],[tones[j-1],tones[j],colors[j],colors[j-1]])
				if j==1 or j==9 or j==5:
					paint.mark([old[j-1],old[j],row[j-1]],Color("ffc17e",.034+.017*sin(i*5.17)))
		old = row
		tones = colors
	paint.finish(self)
	var gold := Color("ffc06f9d")
	for j in [0,1,9,10]:
		line(seams[j],gold if j in [1,9] else Color("36324f85"),1.1)
	var hem := seams[5]
	for j in range(2,7):
		var a := hem[j]
		var b := hem[j+1]
		for side: float in [-1.,1.]:
			slash(b,a+Vector2(side*width*(.07+.025*j),1),width*.047,Color("ffc379aa"),-side*1.2)
	line(hem.slice(2,9),Color("f1ad687e"),1.3)
	var border := PackedVector2Array()
	for j in 11: border.append(seams[j][15])
	line(border,Color("ebac7395"),1.3)
	for j in [0,1,2,8,9,10]:
		var root := old[j]
		var d := Vector2(2+sin(phase-j*.5)*2,4+cos(j*1.73)*3)
		l(root,root+d,Color("ddb575a6"),1.1)
	for end_x in [-.45,.45]:
		var end := at+Vector2(width*end_x,0)
		dot(end,3.8,"352940")
		dot(end,2.2,"c27c47")
		dot(end-Vector2(.7,.7),1,"ffd883")

func _dust(contest: float, calm: float) -> void:
	# One curved draught through the room, with faster grains near the lens.
	for i in motes.size():
		var m := motes[i]
		var x := fposmod(m.x+wind*m.z,864.)-30
		var theta := wind*1.8+i*1.29-x*.004
		var y := fposmod(m.y+wind*8.4+12*sin(theta),502.)-23
		var opacity := .18+.54*exp(-pow((x-y*.48-182.)*.007,2))
		opacity *= (.72+.2*sin(3.2*theta))*(1.-smoothstep(300.,424.,y))
		var near := i%5==0
		var point := Vector2(x,y)
		var tint := Color("fff1ad") if i%3 else Color("ffa781")
		var side := Vector2(.27*cos(theta),1)*m.w*(.29 if not near else .6)
		var dir := Vector2(1,.2*cos(theta))*(m.w*(1.6+contest)*(.6+cos(theta)*.4))
		var tip := point+dir
		var color := Color(tint,opacity)
		paint.face([point-dir*1.8,point+side,tip,point-side],[Color(tint,0),color,color,color])
		if near:
			paint.mark([tip,point,point+side*1.6],Color("fffbe6",opacity*(.83+.17*calm)))
	paint.finish(self)
