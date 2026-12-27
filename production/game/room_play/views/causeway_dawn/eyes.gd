extends "res://rooms/plains/p06/visual/paint.gd"
## Old pale limestone. The voussoirs follow two different cubic spring lines.
## Their intrados turns into the shade a little behind the face of the pier.
const DUSK := "566175"
const SLATE := "597383"
const MOSS := "6b8c8d"
const SAND := "9ca994"
const DAWN := "f5cc9e"
var lit_side := 1.
const WEST := [Vector2(678,500),Vector2(758,334),Vector2(1087,334),Vector2(1131,500)]
const EAST := [Vector2(1207,500),Vector2(1252,375),Vector2(1503,375),Vector2(1545,500)]

func _arch(curve: Array,t: float) -> Vector2:
	return curve[0].bezier_interpolate(curve[1],curve[2],curve[3],t)

func _normal(curve: Array,t: float) -> Vector2:
	return (_arch(curve,t+.001)-_arch(curve,t-.001)).normalized().orthogonal()

func _draw() -> void:
	rng.seed = 4587
	# The wheel hangs in open sky. Let the western crown show between
	# two worn spandrels, well below the three playable metal treads.
	var wall := PackedVector2Array([
		Vector2(605,402),Vector2(612,389),Vector2(625,383),Vector2(642,379),
		Vector2(654,381),Vector2(661,387),Vector2(670,388),Vector2(679,403),
		Vector2(693,408),Vector2(702,420),Vector2(713,426)
	])
	for i in range(8,32):
		var t := i/48.
		wall.append(_arch(WEST,t)+_normal(WEST,t)*15.)
	wall.append_array([Vector2(1004,366),Vector2(1014,359),Vector2(1026,361),
			Vector2(1033,352),Vector2(1045,350),Vector2(1055,342),Vector2(1065,342)])
	var top := PackedVector2Array([Vector2(1073,336),Vector2(1184,354),
			Vector2(1650,354),Vector2(1773,328)])
	wall.append_array(top)
	for i in range(1,23):
		wall.append(top[-1].bezier_interpolate(Vector2(1662,378),Vector2(1638,423),Vector2(1615,500),i/22.))
	for curve in [EAST,WEST]:
		for i in range(48,-1,-1): wall.append(_arch(curve,i/48.))
	wall.append(Vector2(605,500))
	p(wall,MOSS)
	var tones := PackedColorArray()
	for v in wall:
		tones.append(mix("5a667a","91a39a",inverse_lerp(335,491,v.y)))
	draw_polygon(wall,tones)
	_grain(wall)
	_runoff()
	var canopy := PackedVector2Array([Vector2(1060,343),Vector2(1130,374),Vector2(1650,374),Vector2(1734,359)])
	var cast := Vector2(-9,25)
	for i in range(1,canopy.size()):
		var u := canopy[i-1]
		var v := canopy[i]
		var ink := Color("342c4e96")
		var pale := Color(ink,0)
		draw_polygon([u,v,v+cast,u+cast],[ink,ink,pale,pale])
	line(top,"6d7883",4)
	for j in [9,17]:
		var ledge := top.duplicate()
		for i in ledge.size():
			ledge[i].y += j
			if i==0: ledge[i].x += j*.5
		line(ledge,"526476",6.0)
		if j==9: line(ledge,"c5b398",2)
	# A short, cool bevel turns around the rose, never along the gap.
	line([wall[0],wall[1],wall[2],wall[3],wall[4]],"748587",3)
	beam(wall[1],wall[3],1.6,"baa990")
	beam(Vector2(606,404),Vector2(605,459),3,SAND)
	_vault(WEST,23,23.)
	_vault(EAST,17,20.)
	# The eastern spring dies into the battered, projecting end of the road.
	var tangent := PackedVector2Array()
	for i in 21:
		tangent.append(Vector2(1605,495).bezier_interpolate(Vector2(1630,409),Vector2(1651,397),Vector2(1755,343),i/20.))
	line(tangent,DUSK,22)
	line(tangent,SAND,12)
	line(tangent,"d1b694",2.5)
	for pair in [[640,675,66],[1170,725,83],[1580,785,70]]:
		_pier(pair[0],pair[1],pair[2])

func _grain(poly: PackedVector2Array) -> void:
	var coords := PackedVector2Array()
	for a in poly: coords.append(a/366.)
	draw_colored_polygon(poly,Color("fff5e721"),coords,ART.basalt)

func _vault(curve: Array,count: int,depth: float) -> void:
	var inner := PackedVector2Array()
	var outer := PackedVector2Array()
	for i in range(65):
		var t := i/64.
		var q := _arch(curve,t)
		inner.append(q)
		outer.append(q+_normal(curve,t)*depth)
	line(inner,"4e6378",7)
	var exposed := curve==WEST
	if not exposed:
		line(outer,"445f74",6)
		line(outer,"c2afa0",2)
	for i in count:
		var a := i/float(count)
		var b := (i+1)/float(count)
		var mid := (a+b)*.5
		var key := 2*i+1==count
		var h := depth*(1.02 if key else .88)
		var q := _arch(curve,mid)
		var n := _normal(curve,mid)
		var u := _arch(curve,a)
		var v := _arch(curve,b)
		var j := _normal(curve,a)
		var k := _normal(curve,b)
		var s := u+j*(h-1)
		var e := v+k*(h-1)
		var glow_at: float = .55+.27*n.x+r(-.16,.16)
		var fill: Color = mix("768d8d","cdb59c",glow_at)
		var blue: Color = mix(SLATE,"a29f92",glow_at)
		draw_polygon([u,s,e,v],[blue,fill,fill,blue])
		line([s,u,v],SLATE,1.55)
		beam(s.lerp(u,.15),u.lerp(v,.24),2.4,SAND)
		if exposed and a<.68:
			beam(s,e,1.8,mix(MOSS,"b1b39f",glow_at))
		else:
			l(s,e,mix(MOSS,DAWN,glow_at),2.25)
		l(u+j*3,v+k*3,SAND,2)
		for scratch in 5:
			var at: Vector2 = u.lerp(v,r(.09,.85))+n*r(4,h-1)
			slash(at,at-n*r(2,7),r(.5,1.8),pick(["ffda973c","4c637c5f","e4b78448"]))
		var skew := Vector2(-8*n.x,12)
		draw_polygon([u,v,v+skew,u+skew],[Color("45586e"),Color("45586e"),Color("557e88"),Color("708989")])
		l(u,u+skew,SLATE,2)
		var warmth := clampf(.63-n.x*.4,.26,.95)
		l(u+skew,v+skew,mix(MOSS,DAWN,warmth),1.65)
		if i%3:
			beam(u+skew*.8,v+skew*.81,1.5,"d6aa7c8c")
		var toe := u.lerp(v,.08)
		if i%5 in [0,3]:
			var cut := toe+n*7
			beam(cut,toe,2.4,"5f6f7e")
			line([toe,cut,cut+Vector2(-3,-6)],"64717a",1.25)
			beam(toe+Vector2(1,0),cut+Vector2(1,0),.96,"dfbb87")
		if i%4==1:
			var chip := q+n*4
			beam(chip,chip+n*r(4,10),2.2,"62777c")
	# A continuous slim glancing edge survives the worn stones.
	line(inner,"e3bd94",1.7)

func _pier(x: float,foot: float,width: float) -> void:
	place(x,0)
	lit_side = signf(1380.-x)
	var w := width*.5
	var low := foot-30
	var cuts := [-1.,-.83,-.49,.18,.62,.87,1.]
	var colors := ["557382","8c9c94","95a398","6c8889","607b84","8c9c94"]
	var footcuts := [-.85,-.68,-.45,.22,.55,.73,.85]
	for i in colors.size():
		var a := Vector2(w*cuts[i],503)
		var b := Vector2(w*cuts[i+1],503)
		var c := Vector2(w*footcuts[i+1],low)
		var d := Vector2(w*footcuts[i],low)
		var tint := Color(colors[i])
		draw_polygon([a,b,c,d],[tint.darkened(.26),tint.darkened(.26),tint,tint.lightened(.08)])
		for j in 18:
			var f: float = r(.1,.94)
			var t: float = r(.16,.98)
			var at := a.lerp(d,t).lerp(b.lerp(c,t),f)
			slash(at,at-Vector2(r(-.3,1.5),r(4,26)),r(.2,2.1),pick(["31536739","e5bd7c2a","60707f46"]))
		if i in [1,2,4]:
			beam(a,d,1.6,"c1ab94")
	# One narrow warm facet opposite the blue cast shadow of the capital.
	var lit := Vector2(w*lit_side*.99,510)
	var end := Vector2(w*lit_side*.83,low)
	var amber := Color("ffbe7ea3")
	var dim := Color(amber,0)
	var inset := Vector2(-12*lit_side,0)
	draw_polygon([lit,lit+inset,end+inset*.86,end],[amber,dim,dim,amber])
	beam(end,lit,2.1,"ffdd9d")
	var dark := Color("333657a9")
	var clear := Color(dark,0)
	draw_polygon([Vector2(-w,514),Vector2(w,514),Vector2(w*.93,542-19*lit_side),
			Vector2(-w*.93,542+19*lit_side)],[dark,dark,clear,clear])
	_grain([Vector2(-w,508),Vector2(w,508),Vector2(.86*w,low),Vector2(-.86*w,low)])
	for y in range(564,int(foot)-60,61):
		var d := w*lerpf(1.,.85,inverse_lerp(502,low,y))
		l(Vector2(-d,y),Vector2(d,y),SLATE,1.3)
		beam(Vector2(d*lit_side,y+2),Vector2(.14*d,y+2),1.1,"c8b697")
		var seam := Vector2(d*r(-.41,.52),y)
		line([seam,seam+Vector2(-6,4),seam+Vector2(-5,9),seam+Vector2(-9,21)],SLATE,1.2)
	# An uneven trace of lichen grows above the splash line.
	for i in 19:
		var q := Vector2(r(-.7,.7)*w,low-11)
		var stain := q-Vector2(r(-4,2),r(3,31))
		beam(q,stain,r(2,5),pick(["48676872","5182776b","62766e69"]))
	_cap(foot-42,w*1.12,29)
	_cap(foot-18,w*1.32,18)
	_cap(496,w*1.16,19)
	_cap(474,w*1.43,24)
	_cap(465,w*1.18,10)
	_rose()
	reset()

func _cap(y: float,w: float,h: float) -> void:
	var cornice := y<=500
	var shade := Color("45627a") if cornice else Color("546c77")
	var face := Color("86958e") if cornice else Color("98a08e")
	var height := minf(3.5,h*.21)
	# The top light falls off towards the far bevel, leaving oblique
	# tool marks in the broad facet. Do not trace a bright horizontal rim.
	var corners := PackedVector2Array([Vector2(-w,y),Vector2(.88*w,y),
			Vector2(w,y+1),Vector2(w,y+h-3),Vector2(w*.89,y+h),
			Vector2(-.92*w,y+h),Vector2(-w,y+h-2)])
	p(corners,DUSK)
	var q := Vector2(-w+2,y+height)
	var b := Vector2(w-2,y+height)
	var lip := Vector2(2,h-height-3)
	var left: Color = face if lit_side<0 else shade
	var right: Color = shade if lit_side<0 else face
	draw_polygon([q,b,b+lip-Vector2(4,0),q+lip],[left,right,right.darkened(.08),left.darkened(.08)])
	var gleam := Vector2(w*lit_side*.96,y+height)
	var blind := Vector2(-w*lit_side*.86,y+height)
	var cut := Vector2(-lit_side*w*.28,0)
	var d := Vector2(0,h-height-3)
	p([gleam,gleam+cut,gleam+cut*1.27+d,gleam+d],mix(SAND,"d4ac88",.29))
	p([blind,blind-cut*.5,blind-cut*.8+d,blind+d],"476375")
	beam(gleam,gleam+cut*2.76,height*.82,"eed196")
	l(gleam,gleam+d,DAWN,1.45)
	beam(blind,blind-cut*2,height*.62,"768786")
	_grain(corners)
	for i in int(w*.35):
		var root := Vector2(r(-w+8,w-3),y+height)
		var tip := root+Vector2(-3,r(2,h*.77))
		beam(root,tip,r(.42,2.7),pick(["57808452","c98f7041","4f5d7563"]))
		if chance(.25): beam(root+Vector2.LEFT,tip,1.3,"cab58eac")
	if h>20:
		var seam := Vector2(.36*w*lit_side,y+height)
		line([seam,seam+Vector2(-3,8),seam+Vector2(-1,h-height-2)],DUSK,1.3)
		beam(seam+Vector2(1,0),seam+Vector2(-1,9),1.5,"d4b69e")

func _runoff() -> void:
	for pair in [[611,397,7,67],[654,395,15,28],[1035,353,18,22],
			[1068,369,10,18],[1140,387,13,34],[1558,387,11,27],[1612,393,17,45]]:
		var anchor := Vector2(pair[0],pair[1])
		for i in pair[2]:
			var q := anchor+Vector2(r(0,18),r(0,6))
			var tail := q+Vector2(r(-9,3),r(7,pair[3]))
			beam(q,tail,r(.7,4),pick(["3e667757","c49e782b","3977795b","bea88a3a"]))
			slash(q,q.lerp(tail,.52),.82,"adb18b63")
	for origin in [Vector2(682,413),Vector2(1124,385),Vector2(1616,387)]:
		var q: Vector2 = origin
		for i in 5:
			var tip := q+Vector2(r(-5,6),r(4,8))
			l(q,tip,"44566d",1.22)
			beam(q+Vector2.RIGHT,tip,1.13,"b5a089")
			q = tip

func _rose() -> void:
	var at := Vector2(0,422)
	dot(at+Vector2(0,3),34,"637482")
	dot(at,32,"9aa498")
	dot(at,28,"657b83")
	ring(at,24,SAND,1.5)
	for i in 4:
		var v := Vector2.from_angle(PI*.5*i)
		var n := v.orthogonal()
		var tip := at+v*21
		var wing := at+v*6+n*6
		p([tip,wing,at],"c9b79a")
		p([tip,at,wing-n*12],"8c9f96")
		p([at+v*12+n*2,at+v*14+n*14,at+v*2+n*12,wing],"889789")
		var rivet := at+v*30
		dot(rivet,2,DUSK)
		dot(rivet+Vector2.LEFT,1.4,DAWN)
	draw_arc(at,31,PI,PI*1.84,24,Color("e7c298"),1.6,true)
