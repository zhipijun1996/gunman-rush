extends "mason.gd"
## Longitudinal section through the bakehouse and the cooler lower court.
## This static layer survives service changes. Nothing here owns interaction.

func _draw() -> void:
	rng.seed = 815
	wash(240,868,1780,320,INDIGO,MAUVE)
	wash(885,1146,255,650,SHADE,INDIGO)
	for i in 3:
		var y := 1233+i*178
		_arch(1010,y,89,y+99,Color("60445a"))
		_lamp(1090 if i%2 else 932,y,y-76)
	for x in [356,552,752]:
		_arch(x,968,96,1040,Color("de9163") if x!=752 else Color("bd765e"))
	for x in [1010,1278,1546,1814,2082]:
		_arch(x,1027,131,1146,Color("8d5860"))
	_oven()
	_pantry()
	_archive()
	wash(256,884,1760,79,Color("19203993"),Color("19203900"))
	for x in [280,461,652,876,1146,1412,1680,1946]:
		_lamp(x,918 if x<800 else 954,882)

func _arch(x: float,y: float,r: float,base: float,tone: Color) -> void:
	var p := Vector2(x,y)
	var a := x-r
	var w := r*2
	# Spandrel shadow, plaster and the quiet recess behind the actors.
	dot(x,y,r-6,INK)
	box(a+6,y,w-12,base-y,INK)
	dot(x,y,r-14,tone.darkened(.19))
	wash(a+14,y,w-28,base-y,tone.darkened(.19),tone)
	var h := base-y
	for i in 30:
		var u := rng.randf_range(a+19,x+r-34)
		var v := rng.randf_range(y-r*.5,base-8)
		patch([u,v,u+17,v-3,u+12,v+2,u,v+3],Color("ffcd8215"))
	for i in 5:
		var u := x+(i-2)*r*.31
		wash(u-2,y-r*.65,5,h+r*.65,Color("30193809"),SOOT)
		wash(u+3,y-r*.65,2,h+r*.65,Color("ffda8500"),HAY)
	halo(x,base-39,r,Color("ffb66561"))
	box(a+7,base-10,w-14,10,LOG)
	# Each voussoir has a short warm inner arris.
	for i in 19:
		var left := Vector2.from_angle(PI+i*PI/19+.008)
		var right := Vector2.from_angle(PI+(i+1)*PI/19)
		var depth := 21.0 if i==9 else rng.randf_range(11,16)
		var b := p+right*(r-depth)
		var c := p+left*(r-depth)
		var tint := MAUVE.lerp(SHADE,rng.randf_range(.1,.8))
		draw_polygon(PackedVector2Array([p+left*r,p+right*r,b,c]),PackedColorArray([INDIGO,SHADE,tint,tint]))
		draw_line(b,c,tone.lerp(OAK,.5),1.6,true)
		draw_line(b,b+right*7,HAY,1,true)
	for side in [-1,1]:
		var u: float = x+side*(r-8)
		wash(u-6,y,13,h,SHADE,MAUVE,true)
		box(u-6*side,y,2,h,OAK)
		for v in [y-4,base-14]:
			wash(u-11,v,22,11,LOG,SHADE)
			box(u-11,v,22,2,COPPER)
			box(u-10,v+9,20,3,INK)

func _lamp(x: float,y: float,root: float) -> void:
	stroke(x,root,x,y,2,INK)
	rim(x,y-16,4,2,OAK)
	patch([x-11,y-9,x,y-19,x+11,y-9,x+8,y+11,x,y+17,x-8,y+11],INDIGO)
	patch([x-7,y-8,x+7,y-8,x+5,y+9,x-5,y+9],COPPER,MILK)
	stroke(x-8,y-9,x+9,y-9,2,GOLD)
	stroke(x-7,y+9,x+7,y+9,2,COPPER)
	oval(x,y,3,8,MILK)
	halo(x,y,87,Color("ffb45588"))
	halo(x,y,30,Color("ffdc8589"))

func _oven() -> void:
	wash(352,880,68,106,SHADE,OAK,true)
	for j in 6:
		for i in 3:
			var u := 356+i*20
			var v := 886+j*11
			box(u,v,19,10,SOOT if (i+j)%3 else HAY)
	board(346,925,80,7)
	patch([321,1040,326,975,340,952,367,938,402,935,427,942,449,956,459,983,459,1040],LOG,MAUVE)
	dot(390,987,48,LOG)
	box(343,986,94,41,LOG)
	var p := Vector2(390,987)
	for i in 13:
		var a := Vector2.from_angle(PI+i*PI/13)
		var b := Vector2.from_angle(PI+(i+1)*PI/13-.023)
		draw_polygon(PackedVector2Array([p+a*47,p+b*47,p+b*34,p+a*34]),
			PackedColorArray([LOG,OAK,COPPER,GOLD]))
	dot(390,987,34,INK)
	wash(356,986,68,29,INK,RED)
	for x in [347,425]:
		wash(x,986,10,32,OAK,COPPER)
	for i in 15:
		var x := 329+i*8
		var y := 1035-11*(i%2)
		oval(x,y,6,6,INK)
		oval(x+1,y-1,4,4,OAK)
		dot(x+1,y,2,LOG)
	board(324,1012,134,8)
	box(327,1012,127,2,GOLD)

func _pantry() -> void:
	for j in 4:
		var u := 470+j*21
		var v := 967+j%2*9
		stroke(u,943,u,v,3,LOG)
		dot(u,v,12,INK)
		dot(u,v,10,GREEN if j%2 else OAK)
		dot(u,v,7,INDIGO if j%2 else LOG)
		rim(u,v,10,1.4,GOLD,.6,2.7)
		rim(u,v,7,1.2,COPPER,3.5,4.8)
	board(451,943,95,5)
	for x in [301,478,1864,1947]:
		_cask(x,1040 if x<800 else 1146)
	_table(636,1014,78)
	_table(1440,1120,266)
	# Two brass terminals bracket the existing rest seat.
	for x in [604,636]:
		post(x,994,1040,6)
		dot(x,1000,7,INDIGO)
		rim(x,1000,5,1.8,GOLD)
		dot(x,1000,3.5,MINT)
		halo(x,1000,15,Color("93fad451"))
	board(598,1014,44,6)
	box(603,1010,34,5,GREEN)
	box(604,1010,32,2,MINT)

func _cask(x: float,y: float) -> void:
	patch([x-18,y,x-21,y-22,x-18,y-43,x+18,y-43,x+21,y-20,x+18,y],LOG,OAK,true)
	for j in range(-2,3):
		line([x+j*6,y,x+j*8,y-22,x+j*6,y-43],1.4,SOOT)
	oval(x,y-43,18,5,LOG)
	oval(x,y-43,15,3,COPPER)
	for v in [y-38,y-9]:
		box(x-21,v,42,6,INDIGO)
		box(x-21,v,42,2,LEAF)
		rivet(x+7,v+2,1.6)

func _table(x: float,y: float,w: float) -> void:
	for u in [x+7,x+w-7]: post(u,y,y+26)
	board(x,y,w,7)
	patch([x+7,y,x+w*.4,y,x+w*.4,y+16,x+10,y+14],BERRY,RED,true)
	box(x+10,y+10,w*.4-10,2,GOLD)
	for j in 2:
		var u := x+w*.61+j*17
		oval(u,y-4,9,5,GREEN)
		box(u-9,y-8,18,3,MILK)

func _archive() -> void:
	# Freight ropes, the archivist's star chart and light from a high oculus.
	for x in [1244,1294]:
		stroke(x,941,x,1014,3,LOG)
		for r in range(12,29,4):
			rim(x,1033,r,3,OAK)
			rim(x,1033,r,1,GOLD,1.5,3)
		board(x-6,1006,12,7)
	for i in 3:
		var x := 1466+i*37
		wash(x,996-i*8,33,76,COPPER,Color("f5d795"))
		for j in 8:
			box(x+4,1007-i*8+j*6,21-(j%3)*4,1,SOOT)
		board(x-3,992-i*8,39,5)
		rivet(x+14,996-i*8)
	dot(1810,1011,57,INK)
	dot(1810,1011,53,GREEN)
	dot(1810,1011,45,Color("a3af9d"))
	oval(1810,1024,41,24,Color("f8bd82"))
	dot(1828,1007,9,MILK)
	for i in [-1,0,1]: box(1808+24*i,965,4,90,GREEN)
	box(1765,1009,90,5,GREEN)
	rim(1810,1011,46,5,INDIGO)
	rim(1810,1011,50,2,COPPER)
	halo(1810,1011,98,Color("ffe18e55"))
	patch([1775,980,1845,1039,1760,1146,1544,1146],Color("ffe79b55"),Color("ffe79b00"))
	# Root the eight stems in the inner course of the archivist's arch.
	for i in 8:
		var dx := 33.0+7*i
		var root_y := 1027.0-sqrt(121.0*121.0-dx*dx)
		var length := minf(rng.randf_range(34,119),(104.0-dx)/.67)
		spray(1814+dx,root_y,length)
	for x in [1161,1233,1537,1600,1825,1901]:
		wash(x-23,1121,46,24,OAK,LOG)
		for j in 4: box(x-21+j*12,1121,1,24,LOG)
		stroke(x-21,1142,x+20,1125,4,LOG)
		stroke(x-21,1140,x+20,1123,1.4,COPPER)
		board(x-24,1119,48,4)
		oval(x,1144,26,2,SOOT)
