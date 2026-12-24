extends "shop.gd"
## Three silhouettes in the same street. The two arches sit over real thresholds.
const Vault := preload("vault.gd")

func _ready() -> void:
	add_child(Vault.new())

func _draw() -> void:
	rng.seed = 809
	_facade(345,100,738,284,614,0)
	_facade(1260,123,732,1176,608,1)
	_facade(2310,154,725,2195,601,2)
	stores()
	markers()
	gallery()

func _facade(x: float,w: float,y: float,flue: float,top: float,kind: int) -> void:
	var l := x-w
	var r := x+w
	# Lime wash, diagonal shadow under the roof and brick quoins.
	box(l-2,y,w*2+4,868-y,INDIGO)
	wash(l,y,w*2,868-y,Color("ac7262"),Color("ffda96"),true)
	wash(l,y,w*2,868-y,Color("68394e77"),Color("e77f5000"))
	patch([l,y,r,y,r,y+14,r-29,y+18,x+54,y+29,x-21,y+28,l,858],Color("49344991"))
	patch([x+19,868,r,776,r,868],Color("ffefad4c"))
	for i in 49:
		var u := rng.randf_range(l+2,r-16)
		var v := rng.randf_range(y,861)
		patch([u,v,u+15,v-2,u+9,v+2,u,v+3],Color("7a38411b") if i%3 else HAY)
	for side in [-1,1]:
		var edge: float = x+side*(w-7)
		for i in 8:
			var a := 12+(i%2)*8
			var v := 856-i*14
			wash(edge-a*.5,v,a,11,MAUVE if side<0 else OAK,COPPER,true)
			box(edge-a*.5,v,a,1,HAY)
		post(edge,y,868,11)
		stroke(edge,y+35,edge-side*36,y+3,10,LOG)
		stroke(edge+1,y+32,edge-side*36,y,3,OAK)
		post(x+side*39,y+8,868)
	board(l,852,w*2,14)
	for side in [-1,1]:
		_window(x+side*w*.68,kind)
	if kind!=2:
		_door(x)
	else:
		_workshop(x)
	_chimney(flue,top-27)
	_roof(x,w,y,kind)

func _chimney(x: float,y: float) -> void:
	box(x-14,y+7,28,98,LOG)
	for i in 9:
		var v := y+i*10.0
		wash(x-13,v,26,9,MAUVE,OAK,true)
		box(x+5,v,8,9,COPPER)
		box(x-9+10*(i%2),v,1,9,LOG)
		box(x+9,v,4,1,GOLD)
	board(x-18,y+7,36,5)
	wash(x-17,y,34,8,GREEN,LEAF,true)
	box(x+9,y,8,8,GOLD)
	box(x-17,y,34,2,MILK)
	oval(x,y,11,2,LOG)

func _roof(x: float,w: float,y: float,kind: int) -> void:
	var base: Color = [Color("254357"),Color("612f48"),Color("37374f")][kind]
	var tile: Color = [Color("52877e"),Color("b95951"),Color("62657c")][kind]
	var ridge := y-101+kind*4
	var span := w+18
	var l := x-span
	var r := x+span
	# Glazed fish scales spread outward and curl up at the eaves.
	patch([l-3,y-6,x-w*.73,y-50,x-w*.51,ridge+1,x+w*.64,ridge-2,x+w*.8,y-48,r+5,y-5,r+2,y+6,l,y+7],INDIGO)
	var n := roundi(span/10)
	for j in 7:
		var t := (j+1)/7.0
		var a := span*(.52+.24*t+.24*t*t*t)
		var step := a*2/n
		for i in n:
			var u := x-a+step*i
			var lip := y-(y-ridge)*(1-t)-pow(absf((u+step*.5-x)/a),4)*8
			var d := 13 if j==0 else 23
			var shift := (x-u)*(.035+.09*t*t)
			var hue := tile.lerp(base,rng.randf_range(.02,.46))
			if i>n*.62:
				hue = hue.lerp(COPPER,.38)
			patch([u-1,lip-3,u+shift,lip-d,u+step+shift+1,lip-d,u+step,lip-3,u+step*.62,lip+2,u+step*.23,lip+1],base,hue)
			line([u+1,lip-3,u+step*.26,lip,u+step*.68,lip+.7,u+step,lip-3],1.1,HAY if i<n*.6 else Color("ffc57d80"))
			if rng.randf()<.55:
				patch([u+step*.5,lip-1,u+step*.7+shift,lip-d*.62,u+step*.77,lip-2],HAY)
	# The sunny hip catches streaks at the change of plane.
	patch([x+w*.46,ridge,x+w*.63,ridge-7,r,y-9,x+w*.67,y],Color("ffdc9225"),Color("ffdd9742"))
	line([x+w*.43,ridge,x+w*.66,y-2],3,SOOT)
	stroke(x+w*.46,ridge,x+w*.69,y-3,1.3,GOLD)
	# An iron-bound verge ties the staggered tile ends together.
	for side in [-1,1]:
		var seam := PackedVector2Array()
		for j in range(8):
			var t := j/7.0
			seam.append(Vector2(x+side*span*(.53+.24*t+.23*t*t*t),
					lerpf(ridge-9,y-6,t)))
		draw_polyline(seam,base,4.2,true)
		draw_polyline(seam,COPPER if side==1 else tile,1.6,true)
		for j in [1,4,6]:
			var u := seam[j]
			stroke(u.x,u.y,u.x-side*4,u.y+2,1.4,GOLD if side==1 else tile)
	for i in 3:
		var a := w*(.57-i*.024)
		board(x-a,ridge-7*i-4,a*2,6)
	for u in [x-w*.56,x+w*.56]:
		rivet(u,ridge-16,4)
		stroke(u,ridge-13,u,ridge+5,3,COPPER)
	for u in range(int(l+14),int(r-6),24):
		box(u-5,y+3,10,12,LOG)
		box(u+1,y+5,4,7,OAK)
	board(l,y,span*2,7)
	for side in [-1,1]:
		var u: float = x+span*side
		line([u-side*37,y+3,u,y-1,u+side*6,y-8],7,LOG)
		line([u-side*37,y,u-2*side,y-4,u+side*4,y-10],2,GOLD)
		rivet(u+side*5,y-10,3.5)
	if kind<2: _gable(x,y,kind)
	else: _vent(x,ridge)

func _gable(x: float,y: float,kind: int) -> void:
	# A projecting bargeboard frames the sign. The inn offers a bed, Mira casts bells.
	draw_set_transform(Vector2(x,y))
	patch([-58,3,-39,-40,-24,-84,0,-111,32,-80,43,-34,53,4],LOG,COPPER,true)
	patch([-45,2,-34,-52,-1,-98,36,-50,44,1],GREEN if kind==0 else BERRY,INK)
	for s in [-1,1]:
		var slope := [0,-111,28*s,-77,42*s,-36,61*s,-11,72*s,-12]
		line(slope,11,INK)
		line(slope,7,OAK)
		line([-1,-115,30*s,-79,46*s,-38,61*s,-15,71*s,-16],2,GOLD if s==1 else COPPER)
		line([42*s,-8,29*s,-13,15*s,-6],3,OAK)
		rivet(69*s,-12,3.4)
		rivet(27*s,-75)
	rivet(0,-113,5)
	stroke(0,-115,0,-125,2,GOLD)
	dot(0,-126,2,MILK)
	dot(0,-46,33,INK)
	rim(0,-46,30,4,OAK)
	rim(0,-46,31,1.6,GOLD,3.5,6.53)
	dot(0,-46,27,GREEN if kind==0 else LOG)
	rim(0,-46,26,1.1,COPPER,1,3.47)
	if kind==0:
		dot(6,-57,9,MILK)
		dot(10,-60,8,GREEN)
		for p in [Vector2(-11,-60),Vector2(-4,-65),Vector2(17,-52)]:
			dot(p.x,p.y,1.3,GOLD)
		oval(-10,-44,5,3,MILK)
		patch([-6,-40,-2,-46,9,-46,16,-44,17,-39],MILK,GOLD)
		box(-17,-41,35,5,GOLD)
		for s in [-1,1]:
			stroke(s*17,-37,s*17,-31,3.3,GOLD)
		stroke(-17,-50,-17,-37,4,GOLD)
		rivet(-17,-50,2.3)
	else:
		bell(x,y-46,20)
		draw_set_transform(Vector2(x,y))
	board(-49,-4,98,9)
	for s in [-1,1]:
		spray(s*47,-8,30)
		spray(s*54,-9,16)
	draw_set_transform(Vector2.ZERO)

func _vent(x: float,y: float) -> void:
	for s in [-1,1]:
		var u: float = x+s*32
		box(u-14,y-34,28,43,INDIGO)
		wash(u-9,y-34,20,37,MAUVE,OAK,true)
		for j in 3:
			box(u-6,y-27+j*9,15,6,INDIGO)
			stroke(u-8,y-27+j*9,u+10,y-27+j*9,1,COPPER)
		board(u-18,y-38,36,6)

func _door(x: float) -> void:
	dot(x,807,35,LOG)
	box(x-35,806,70,62,LOG)
	rim(x,806,34,2.3,COPPER,PI,TAU)
	dot(x,806,28,INDIGO)
	wash(x-28,806,56,62,INDIGO,Color("fa945b"))
	wash(x-21,817,43,51,Color("ffdb7600"),GOLD)
	rim(x,806,29,3,GOLD,PI,TAU)
	for s in [-1,1]:
		var u: float = x+s*30
		box(u-2,805,4,60,GOLD)
		board(u-5,804,10,5)
		board(u-5,854,10,11)
		for i in 3:
			var d := Vector2.from_angle((i+1)*.38*s-PI*.5)
			var p := Vector2(x,806)
			draw_line(p+d*29,p+d*35,Color("764741"),2)
	patch([x-27,807,x-10,815,x-10,860,x-27,866],OAK,LOG,true)
	line([x-27,806,x-10,815,x-10,860,x-27,866],1.5,GOLD)
	line([x-24,813,x-16,818,x-16,854,x-24,858,x-24,813],1,LOG)
	rivet(x-14,839,2.5)
	patch([x+25,837,x+25,865,x-6,865],Color("fff0b983"))
	box(x-33,865,66,3,MILK)
	halo(x,863,57,Color("ffbd6266"),.46)
	stroke(x,744,x,754,2.5,INK)
	bell(x,759,10)
	halo(x,757,24,Color("ffd37548"))

func _window(x: float,kind: int) -> void:
	patch([x-30,788,x-16,773,x+18,795,x+15,838,x-34,855],SOOT)
	dot(x,785,20,LOG)
	box(x-20,784,40,42,LOG)
	dot(x,786,16,COPPER)
	wash(x-16,785,32,36,COPPER,MILK)
	for side in [-1,1]:
		var u: float = x+22*side
		wash(u-4,779,8,43,INDIGO,LEAF,true)
		box(u-4,784,8,3,COPPER)
		box(u-4,810,8,3,OAK)
		stroke(x,784,x+side*11,774,1.4,LOG)
	box(x-16,783,32,3,LOG)
	box(x-16,798,32,2,OAK)
	box(x-2,784,4,39,LOG)
	patch([x-14,800,x-3,787,x-3,799,x-14,817],HAY)
	halo(x,799,57,Color("ffc8678d"))
	board(x-24,823,48,7)
	if kind==2: return
	board(x-19,830,38,8)
	for i in 13:
		var u := x+rng.randf_range(-21,20)
		var v := rng.randf_range(814,826)
		spray(u,826,rng.randf_range(-24,-6),false)
		if i<6: spray(u,825,rng.randf_range(8,35))
		dot(u,v,3.6,RED if i%3 else COPPER)
		dot(u+1,v-1,2.5,ROSE if i%3 else MILK)
		dot(u-1,v-2,1,MILK)
