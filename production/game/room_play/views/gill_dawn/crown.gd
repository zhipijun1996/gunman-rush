extends "pigment.gd"
## A fleshy rolled edge hides the roots of the flutes. Everything in this
## batch is rigid and drawn once, including the broken glazes and scales.
const INK := Color("13152d")
const PEARL := Color("dffff1")
const YELLOW := Color("fff2bc")
const Cap := preload("profile.gd")
var cap: Cap

func _draw() -> void:
	rng.seed = int(cap.neck.x*101)
	draw_colored_polygon(cap.rim,INK)
	_fan()
	_skin()
	_roll()
	marks.finish(self)
	var border := cap.rim.duplicate()
	border.append(border[0])
	draw_polyline(border,INK,2.,true)
	_turn()
	_seam()
	marks.finish(self)

func _fan() -> void:
	for j in 58:
		var a := j/58.
		var b := (j+1)/58.
		var x := cap.hem(a)
		var y := cap.hem(b)
		wash(x,y,cap.lower(b),cap.lower(a),Color("1c203d"),Color("256371"))
	# Dark outer and partial inner ribs alternate between the main lamellae.
	# Each projecting face turns from lilac deep in the slit to mint below.
	for j in cap.count:
		var u := cap.fringe[j]
		var v := cap.fringe[j+1]
		var luster := .62+.21*cos(8.8*u-2.1)+jitter(-.14,.16)
		var hue := Color("8475ad").lerp(Color("58dec8"),luster)
		var width := jitter(.42,.79)
		var white := hue.lerp(PEARL,jitter(.46,.81)*(.67+.33*sin(u*PI)))
		var length := jitter(.78,.998)
		var old := cap.fold(u,0.)
		var back := cap.fold(v,0.)
		for k in 8:
			var a := length*k/8.
			var b := length*(k+1)/8.
			var x := cap.fold(u,b)
			var y := cap.fold(v,b)
			var da := width*(1.-a*a*a)
			var db := width*(1.-b*b*b)
			var e := old.lerp(back,da)
			var f := x.lerp(y,db)
			var c := smoothstep(.03,.35,a)*(1.-smoothstep(.5,1.,a))
			var d := smoothstep(.03,.35,b)*(1.-smoothstep(.5,1.,b))
			var dark := Color("323257")
			var pale := dark.lerp(white,c)
			var lit := dark.lerp(white,d)
			marks.face([old,e,f,x],[pale,dark.lerp(hue,c*.76),dark.lerp(hue,d*.76),lit])
			thread(old,x,.06+.42*c,.06+.42*d,Color(PEARL,.56*c))
			if k<5:
				thread(e.lerp(back,.43),f.lerp(y,.43),.35,.24,Color(hue,.57*c))
			old = x
			back = y
		# Short, irregular flutes only reach halfway to the socket.
		if j%3 and v-u>.025:
			var mid := lerpf(u,v,.86)
			flick(cap.fold(mid,.12),cap.fold(mid,jitter(.39,.64)),.79,Color(PEARL,.87),.41)
	# Lip seen from beneath, with spots of blue against the dark perimeter.
	for j in 66:
		var a := cap.lower(j/66.)
		var b := cap.lower((j+1)/66.)
		var at := a+Vector2(0,-2.)
		thread(at,b+Vector2(0,-2.),1.,.86,Color("5ac6bf",.26+.19*sin(j*.36)))
		if j%5==3:
			flick(at-Vector2(2,.6),b-Vector2(1,3.),.7,Color(PEARL,.57))

func _skin() -> void:
	var sun := Color("d690b6").lerp(Color("fdb164"),cap.heat)
	var skin := Color("845693").lerp(Color("ca4b4d"),cap.heat)
	var plum := Color("4b3a68").lerp(Color("822d49"),cap.heat)
	var wine := Color("302549")
	var steps := ceili(cap.size*.79)
	for i in steps:
		var u := i/float(steps)
		var v := (i+1)/float(steps)
		var glow := clampf(1.-absf(u-.34)*1.5+.06*sin(u*31.),.08,1.)
		var hue := skin.lerp(sun,glow*.52)
		var a := .16+.032*cos(21.*u)+jitter(-.045,.051)
		var b := .58+.08*cos(16.*u)+jitter(-.10,.046)
		var tones := [sun.lerp(YELLOW,.32*glow),hue,
			plum.lerp(hue,glow*.55),wine.lerp(plum,.44*glow)]
		var span := [0.,a,b,1.]
		for k in 3:
			wash(cap.back(u,span[k]),cap.back(v,span[k]),cap.back(v,span[k+1]),
				cap.back(u,span[k+1]),tones[k],tones[k+1])
	# Broken long strokes follow the direction of growth. Keep the larger
	# flecks in family groups, so the whole shelf isn't fringed with dots.
	for i in int(cap.size*1.64):
		var u := jitter(.014,.986)
		var a := jitter(.15,.89)
		var b := minf(.977,a+jitter(.1,.42))
		var tint := [sun,plum,YELLOW,wine][i%4] as Color
		flick(cap.back(u,a),cap.back(u+.009,b),jitter(.17,1.44),Color(tint,jitter(.10,.41)),jitter(-.74,.69))
	var groups := 5 if cap.size>260. else 4 if cap.size>201. else 3
	for i in groups:
		var u := (i+jitter(.31,.66))/groups
		var s := jitter(.7,1.15) if i!=1 else 1.28
		_scale(cap.back(u,.47),s*5.1,skin,sun)
		for j in 7:
			var v := clampf(u+jitter(-.33,.41)/groups,.054,.944)
			var d := jitter(.3,.73)
			if absf(v-u)*cap.size<7.*s: continue
			_scale(cap.back(v,d),s*jitter(.62,2.34),skin,sun)
	for i in 49:
		var q := cap.back(jitter(.05,.95),jitter(.23,.73))
		flick(q-Vector2(1.1,-.5),q+Vector2(.73,.24),jitter(.37,.91),Color(YELLOW,jitter(.39,.87)))

func _scale(q: Vector2, radius: float, skin: Color, sun: Color) -> void:
	var c := Vector2(1.,jitter(-.33,.26))*radius
	var n := c.orthogonal()*.57
	var a := q-c
	var b := q+n-c*.38
	var d := q+c*.84+n*.61
	var e := q+c*1.16-n*.23
	var f := q-n*.91-c*.25
	marks.mark([a+Vector2(0,1.2),e,e+Vector2(0,1.5),f+Vector2(0,1.5)],Color(INK,.63))
	marks.face([a,b,d,f],[sun,YELLOW,YELLOW,sun.lerp(skin,.63)])
	marks.mark([d,e,f],sun)
	thread(a,b,.29,.59,Color(YELLOW,.97))
	thread(b,d,.57,.18,Color(YELLOW,.89))

func _roll() -> void:
	# A narrow strip of reflected light under the rolled skin.
	var n := ceili(cap.size)
	var a := cap.hem(0.)
	for i in n:
		var v := (i+1)/float(n)
		var b := cap.hem(v)
		var thick := (1.51+.69*cos(21.*v)+.33*sin(v*142.))*sin(PI*v)
		var rim := Color("9187b5").lerp(Color("ffc881"),cap.heat)
		thread(a,b,thick,thick,Color(INK,.95))
		thread(a-Vector2(0,thick),b-Vector2(0,thick),.71,.76,Color(rim,.74))
		if sin(41.*v)>.3:
			thread(a+Vector2(0,thick+.4),b+Vector2(0,thick+.4),.54,.54,Color(PEARL,.73))
		a = b

func _seam() -> void:
	# The only continuous warm edge is the boot line. Downturned tips and
	# the fan keep the darker, cool contour of an obstacle.
	var blush := Color("ffbdc5").lerp(Color("ffad54"),cap.heat)
	var n := ceili(cap.size/4.)
	var a := cap.top(0.)
	for i in n:
		var b := cap.top((i+1)/float(n))
		var u := i/float(n)
		var tint := blush.lerp(YELLOW,.69+.22*sin(u*13.))
		wash(a,b,b+Vector2(1.,3.),a+Vector2(0,2.4),tint,blush)
		thread(a,b,.74,.77,YELLOW)
		if i%5!=0:
			flick(a+Vector2(-1.,1.),b+Vector2(0,jitter(2.,5.)),jitter(.27,1.29),Color(INK,jitter(.28,.74)))
		if i%6==0:
			flick(a-Vector2(1,0),b+Vector2(4,-.55),.82,Color("fffde0"))
		a = b


func _turn() -> void:
	# Curl a ragged second fold inwards where the rim narrows to a point.
	# Only these few glassy scales interrupt the dark side contour.
	for side: float in [0.,1.]:
		if side==1. and cap.rim[1].x==cap.rim[2].x: continue
		var a := cap.top(side)
		var b := cap.hem(side)
		var inward := (b-a).normalized().orthogonal()*(1.-2.*side)
		var dye := Color("b98dc4").lerp(Color("ffa37f"),cap.heat)
		for i in 16:
			var t := i/16.
			var start := a.lerp(b,t)
			var q := start+inward*(1.5+sin(t*PI)*jitter(2.2,6.3))
			flick(start,q+Vector2(0,-3),jitter(.6,1.56),Color(dye,jitter(.22,.66)),.7)
			if i%5==2:
				thread(start,q,.29,.8,Color("fff1b9",.82))
