extends "ink.gd"
## The tiled backs of the dyers' houses. Taller, inhabited gables shelter
## the wash line to the west. The eastern roofs recede towards open country.
const YARDS := [Vector3(28,733,.75),Vector3(138,713,.63),Vector3(466,633,.53),
	Vector3(389,660,.78),Vector3(298,669,.84),Vector3(201,727,1.16)]
const MILL_END := [Vector3(1246,422,.41),Vector3(1313,409,.42),Vector3(1629,412,.59),
	Vector3(1545,417,.74),Vector3(1446,427,.69),Vector3(1724,423,.48)]
var east := false

func _draw() -> void:
	rng.seed = 735 if east else 183
	var houses := MILL_END if east else YARDS
	for foot: Vector3 in houses:
		place(foot.x,foot.y,0,foot.z)
		_cypress(Vector2(-61,5),r(.59,1.2))
		_cypress(Vector2(-38,11),r(.57,.82))
	for i in houses.size():
		var foot: Vector3 = houses[i]
		place(foot.x,foot.y,0,foot.z)
		if (i==1 or i==4 or i==2 and east) or (i==3 and not east):
			_drying_shed(i in [2,4])
		else:
			_house(i)
	reset()
	for foot: Vector3 in houses:
		_hedge(foot)

func _cypress(foot: Vector2,k: float) -> void:
	var top := foot+Vector2(7,-164)*k
	var width := Vector2(13*k,0)
	var side := foot.lerp(top,.34)
	var green := Color("486767")
	var honey := Color("dec089")
	marks.face([top,side+width,foot,side-width],[Color("95a27b"),green,green,honey])
	for i in 68:
		var u: float = r(.08,1.)
		var q := foot.lerp(top,u)
		var tip := q+Vector2(-k*r(5,22)*(1.-u*.8),k*r(6,38))
		var color := green.lerp(honey,r(.12,.68))
		if i%3==0:
			tip.x = q.x+(q.x-tip.x)*.93
			color = green.lerp(Color("7a846a"),.42)
		flick(q,tip,k*r(.68,3.8),color,1.5)
	marks.finish(self)

func _face(coords: Array, ink: String) -> void:
	var corners := PackedVector2Array()
	for i in range(0,coords.size(),2):
		corners.append(Vector2(coords[i],coords[i+1]))
	p(corners,ink)

func _house(id: int) -> void:
	var wood := Color("936b5f")
	var dark := Color("606471")
	var tile := Color("b46152") if id%2 else Color("bf7356")
	var gold := Color("ffdf9c")
	# Crooked chimney with two courses visible above the tile.
	box(38,-170,14,50,wood)
	box(38,-169,8,49,"e79568")
	box(35,-173,20,6,"9d5c50")
	box(35,-173,12,4,"fcc78a")
	for i in 4:
		box(40+i%2*3,-165+6*i,5,2,"b66752")
	_face([-40,28,-40,-87,-5,-151,38,-95,44,19],"ffdda0")
	_face([33,-95,95,-90,95,5,33,22],"bd8771")
	_face([32,-86,95,-92,95,-61,33,-72],"90676a")
	_face([-43,-81,-4,-153,39,-87,34,-75,-6,-132],"c88e67")
	_face([-39,-68,-4,-136,30,-77,-5,-123],"ffedae")
	for k in 54:
		var q := Vector2(r(-40,28),r(-79,2))
		flick(q,q+Vector2(r(3.,14.),r(-1.,1.)),r(.45,1.86),Color("d6845d4d"))
	for k in 37:
		var q := Vector2(r(34,84),r(-85,2))
		flick(q,q+Vector2(r(3.,13.),r(-1.,2.)),r(.5,1.82),Color("e6b48766"))
	marks.finish(self)
	for x in [-40,31,89]:
		box(x,-90,4,109,wood)
		box(x,-90,1.5,109,"f6c582")
	for x in [45,67]:
		box(x,-56,10,19,"715965")
		box(x,-56,2,18,"eeb077")
		box(x+4,-48,4,7,"f9b782")
		box(x-2,-39,15,3,wood)
	# Rolled eaves and an uneven ridge, a slim line of sun on each facing.
	var peak := Vector2(-6,-159)
	var back := Vector2(52,-155)
	var eave := Vector2(41,-91)
	var end := Vector2(103,-88)
	p([peak,back,end,eave],tile)
	for i in 9:
		var t := i/9.
		var q := peak.lerp(back,t)
		var b := eave.lerp(end,t)
		var left := q
		for j in 10:
			var z := (j+1)/10.
			var v := q.lerp(b,z)
			var col := tile.lerp(wood,r(.06,.45))
			marks.face([left,left+Vector2(7,0),v+Vector2(7,0),v],
					[col,col,tile.lerp(gold,r(.05,.34)),col])
			flick(v,v+Vector2(6,0),.85,Color("884d506b"))
			left = v
	marks.finish(self)
	_face([26,-97,97,-96,109,-89,104,-84,40,-87],"834e4e")
	_face([-56,-85,-42,-99,-8,-160,2,-158,37,-102,49,-92,42,-87,32,-90,-7,-146,-42,-84],"a0584d")
	line([Vector2(-54,-86),Vector2(-39,-105),peak,back,end],gold,2.5)
	line([Vector2(-42,-84),Vector2(-6,-145),Vector2(34,-87)],wood,3.3)
	line([Vector2(-6,-152),Vector2(28,-103),Vector2(43,-90),end],"ea9762",2.)
	for j in 8:
		var s := peak.lerp(back,j/8.)
		dot(s,1.67,"ffd88a")
	# Half timber braces and the round attic vent.
	box(-38,-88,72,4,wood)
	box(-39,-84,71,2,"ffe4a2")
	for side in [-1,1]:
		l(Vector2(-5+side*33,-86),Vector2(-5+side*19,-67),wood,3.)
		l(Vector2(-5+side*16,-86),Vector2(-5+side*16,-112),wood,3.)
	dot(Vector2(-5,-106),9,wood)
	dot(Vector2(-5,-105),7,"ffb05e")
	l(Vector2(-5,-114),Vector2(-5,-97),dark,1.8)
	l(Vector2(-13,-105),Vector2(3,-105),dark,1.8)
	for x in [-25,1]:
		box(x-2,-74,19,30,"f1ae73")
		box(x,-72,14,22,dark)
		box(x+1,-71,5,10,"bbcaad")
		box(x+8,-71,5,10,"ffdda4")
		box(x+1,-59,5,8,"ec9565")
		box(x+8,-59,5,8,"efb579")
		box(x-3,-49,20,4,wood)
		box(x-3,-49,20,1.3,"ffecb5")
		for j in 12:
			var sprout := Vector2(x+r(-2,15),r(-54,-49))
			dot(sprout,r(1,3),pick(["6a7961","d76757","ffba6d"]))
	box(-17,-29,23,45,wood)
	dot(Vector2(-6,-29),11,wood)
	box(-14,-29,17,41,"647978")
	for j in 4: box(-13+j*4,-27,1,29,"ca986c")
	if id%2==0:
		_face([-47,-39,32,-39,45,-26,-59,-26],"bb6151")
		for i in 9:
			var x := -46+i*9
			_face([x,-39,x+4,-39,x+i*2-6,-26,x+i*2-11,-26],"f8d998")
		box(-57,-27,102,3,wood)

func _drying_shed(grey: bool) -> void:
	var roof := Color("846d76") if grey else Color("bf6e59")
	var wood := Color("846463")
	var straw := Color("ffcd86")
	_face([-48,-66,82,-70,82,17,-48,22],"d7a16f")
	_face([-49,-77,56,-70,56,21,-51,21],"ffda96")
	for j in 6:
		var x := -43+j*17
		box(x,-64,13,49,wood)
		for i in 6:
			box(x+1,-55+i*6,12,2,"da9962")
		box(x,-66,2,92,"e7af78")
		box(x+1,-75,2,93,"f7ca82")
		l(Vector2(x,-60),Vector2(x+14,-49),straw,1.5)
	box(-52,-17,109,4,wood)
	_face([-71,-63,-28,-118,58,-118,100,-64,58,-56,-59,-58],"955152")
	p([Vector2(-71,-65),Vector2(-28,-118),Vector2(58,-118),Vector2(61,-65)],roof)
	for j in 16:
		var t := j/16.
		var a := Vector2(-27+83*t,-116)
		var b := Vector2(-66+125*t,-66)
		l(a,b,roof.lerp(wood,.63),2.1)
		for i in 6:
			var q := a.lerp(b,i/6.)
			flick(q,q+Vector2(6.,-.5),1.1,Color("ffe3a654"))
	marks.finish(self)
	line([Vector2(-70,-64),Vector2(-27,-117),Vector2(57,-117),Vector2(97,-66)],straw,3.)
	line([Vector2(-73,-64),Vector2(60,-63),Vector2(103,-67)],straw,1.8)
	if grey:
		box(2,-140,24,47,"d3ad77")
		box(6,-133,15,25,"6e696a")
		for i in 3: box(6,-129+i*8,15,2,"bc945f")
		_face([-5,-137,13,-156,31,-137],"876677")
		l(Vector2(-6,-137),Vector2(13,-156),straw,2.)
		l(Vector2(-6,-137),Vector2(31,-137),straw,2.)
	else:
		_face([-7,-76,-7,-111,12,-130,31,-111,31,-77],"eeb97a")
		_face([-13,-106,12,-136,36,-106,29,-107,12,-126,-4,-106],"9c6257")
		box(5,-109,14,23,"756570")
		box(11,-109,2,23,"e5af70")
		box(5,-98,14,2,"fbd38e")
		l(Vector2(-12,-106),Vector2(12,-134),straw,2.)

func _hedge(foot: Vector3) -> void:
	var root := Vector2(foot.x+17.*foot.z,foot.y-4.)
	var green := Color("456a70")
	var ochre := Color("b98864")
	for i in 244:
		var u: float = r(-1.,1.)
		var h := 1.-u*u
		var a := root+Vector2(110.*u,r(-15.,29.)*h+6.*sin(7.*u))*foot.z
		var b := a+Vector2(r(7.,34.),r(-15.,.4))*foot.z
		var color := green.lerp(ochre,r(.01,.77))
		if i%6==0: color = color.lerp(Color("ffd588"),.43)
		flick(a,b,r(.84,4.47)*foot.z,Color(color,.59*h),1.4)
	marks.finish(self)
