extends "animal.gd"

func _court() -> void:
	var lower := .5+.5*sin(age*2)
	var keeper := Vector2(1094,1146)
	if south_open:
		var palm := Vector2(20,-33+26*lower)
		var drop := Vector2(25+3*lower,-28+61*lower)
		villager(keeper,Who.KEEPER,-1,Vector2(10,8)*lower,.24*lower,lower<.4)
		arm(Vector2(4+9*lower,-25),palm,LAGOON)
		stroke([palm,drop],1.7,GILT,1.1)
		place(keeper.x-drop.x,keeper.y+drop.y,1,1,.16*sin(age*2))
		for i in 7:
			dot(0,0,12+i*3,Color("ffc85510"))
		fill([-7,-7,-4,-12,4,-12,7,-7,7,8,2,10,-5,9,-7,5],WOOD,1.6,BRASS)
		fill([-6,-6,5,-6,6,2,4,6,-4,6,-6,3],BRASS,1,LIGHT)
		oval(0,1,3.5,5,LIGHT)
		for y in [-7,7]:
			line([-8,y,8,y],3,INDIGO,1)
			line([-5,y-1,4,y-1],1.1,BRASS)
	else:
		villager(keeper,Who.KEEPER,-1,Vector2(2,3*lower),.11*lower)
		arm(Vector2(-6,-22),Vector2(6,-17),LAGOON)
		arm(Vector2(5,-25),Vector2(18,-20),LAGOON)
		chime(Vector2(1081,1124),1.1,-.2)
	place(1360,1146)
	var repaired := bool(home.get(DULAN,false))
	for i in range(-3,4):
		var x := i*10
		var mid := x-8 if i == 2 and not repaired else x
		line([x,-39,mid,-20,x,-2],2.6,INDIGO,1.05)
		line([x+1,-39,mid+1,-20,x+1,-2],.77,CELADON)
	for y in [-40,-4]:
		line([-35,y,35,y],5,WOOD,1.3)
		line([-34,y-1,34,y-1],2.6,COPPER)
		line([-33,y-2,30,y-2],1,GILT)
		for x in [-30,0,30]: stud(x,y,1.45)
	if repaired:
		var tap := pow(absf(sin(age*2.4)),6)
		var looks := _attending(DULAN)
		villager(Vector2(1417,1146),Who.DULAN,-1,Vector2(5,2*tap),.08*tap,looks)
		var hand := Vector2(17,-32+10*tap)
		_hammer(hand,Vector2(11,-10+10*tap))
		arm(Vector2(7,-23),hand,INDIGO)
	place(1696,1120)
	if home.get(ADA,false):
		fill([-53,-6,-25,-8,-21,-6,5,-6,6,10,-21,12,-25,10,-51,12],Color("dcaf8d"),1.5,LIGHT)
		line([-24,-6,-22,10],1.15,COPPER)
		for i in 3:
			var y := -3+i*4
			line([-46,y,-27,y],1.1,WOOD)
			line([-18,y,-2-i*3,y],1.1,WOOD)
		place(1727,1146,-1)
		var write := Vector2(24+4*sin(age*4),-32+lower*4)
		villager(Vector2(1727,1146),Who.ADA,-1,Vector2(4,1+2*lower),.12*lower,_attending(ADA))
		stroke([write-Vector2(5,10),write+Vector2(10,7)],1.8,PEN)
		patch([write-Vector2(4,6),write-Vector2(8,17),write+Vector2(1,-12),write+Vector2(1,-4)],CELADON,1.3)
		arm(Vector2(5,-24),write,MULBERRY)
	else:
		line([-29,-6,1,-6],9,Color("ce9773"),1.4)
		line([-29,-8,1,-8],4.5,LINEN)
		dot(1,-6,4,CREAM,1.35)
		dot(1,-6,2,WOOD)
		line([-13,-12,-13,-1],4,SCARLET,.8)
		stud(-13,-6,1.7)

func _hammer(hold: Vector2, offset: Vector2) -> void:
	var head := hold+offset
	var edge := offset.normalized().orthogonal()*5.3
	stroke([hold-offset*.52,head],3,COPPER,1.2)
	stroke([head-edge,head+edge],7,INDIGO,1.45)
	stroke([head-edge+Vector2(2,0),head+edge+Vector2(2,0)],1.3,CELADON)
	spot(head,1.8,BRASS,.8)

func _street() -> void:
	var air := sin(age*3)
	var frame := get_global_transform_with_canvas().affine_inverse() * get_viewport_rect()
	if frame.intersects(Rect2(1440,790,194,89)): _sheet(1480,1596,false)
	if frame.intersects(Rect2(2730,790,144,89)): _sheet(2772,2835,true)
	if frame.intersects(Rect2(1938,814,170,58)):
		_sheep(1978,1,age*2)
		_sheep(2062,-1,age*1.5+PI)
	if frame.intersects(Rect2(1704,788,74,84)) and home.get(LEON,false):
		var wave := _attending(LEON)
		villager(Vector2(1740,868),Who.LEON,1,Vector2(2,air),.1*air,wave)
		arm(Vector2(-5,-25),Vector2(4,-19),INDIGO)
		arm(Vector2(7,-26),Vector2(18,-41+3*air if wave else -23),INDIGO)
		chime(Vector2(1730,844),.69,air*.2)
	if frame.intersects(Rect2(2334,788,85,84)) and home.get(NORA,false):
		var work := pow(absf(sin(age*2)),4)
		villager(Vector2(2380,868),Who.NORA,-1,Vector2(4,work*3),work*.15,_attending(NORA))
		var grip := Vector2(20,-39+work*10)
		_hammer(grip,Vector2(11,-8+work*6))
		arm(Vector2(6,-25),grip,LAGOON)

func _sheet(left: float, right: float, east: bool) -> void:
	var motion := sin(age*2+(1 if east else 0))
	var lift := 3*motion if east else 8*motion
	var a := Vector2(left+17,842+lift)
	var b := Vector2(right-17,842-lift)
	for side in [1,-1]:
		var start: bool = side == 1
		var root := Vector2(left if start else right,868)
		var hand := a if start else b
		var who := Who.WASHER if start else Who.MENDER
		if east: who = Who.KEEPER if start else Who.SIS
		villager(root,who,side,Vector2(2+side*motion,2*side*motion),side*motion*.12,motion>.5)
		arm(Vector2(4,-25),(hand-root)*Vector2(side,1),coat_of(who))
	place(0,0)
	var border := SCARLET if east else LAGOON
	var panel := PackedVector2Array()
	var h := 13 if east else 18
	for i in 13:
		var u := i/12.
		var slack := sin(PI*u)*(3+5*motion)+sin(PI*2*u)*cos(age*2)*2
		panel.append(a.lerp(b,u)+Vector2(0,slack))
	var strip := panel.duplicate()
	for i in 13:
		strip[i].y += h-4
		panel.append(panel[12-i]+Vector2(0,h))
	patch(panel,Color("f5d5ac"),1.85)
	var face := panel.slice(0,13)
	stroke(face,2,LIGHT)
	for i in [3,7,10]:
		var point := panel[i]
		patch([point+Vector2(-2,1),point+Vector2(2,1),strip[i]],Color("b6887777"))
	stroke(strip,2.5,border)
