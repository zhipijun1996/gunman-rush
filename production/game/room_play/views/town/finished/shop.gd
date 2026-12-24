extends "mason.gd"

func markers() -> void:
	post(125,793,868,10)
	rivet(125,795,4)
	patch([92,801,140,801,158,813,140,827,92,827],INDIGO)
	patch([94,803,139,803,154,813,140,824,94,824],GOLD,OAK)
	line([95,804,139,804,152,813],1.6,MILK)
	for i in 3:
		box(105,808+5*i,25-i*5,2,LOG)
	for x in [99,137]: rivet(x,814,1.8)
	spray(133,867,-17)
	# Travel bell. The little inset is lit only if this station is on the ledger.
	post(230,738,868,14)
	board(206,755,48,6)
	patch([192,757,225,729,235,729,266,757],INDIGO)
	patch([197,755,230,731,261,755],GREEN,LEAF,true)
	line([195,756,228,731,232,731,263,756],1.8,GOLD)
	rivet(230,731,4)
	box(195,754,70,3,COPPER)
	bell(230,784,21)
	wash(217,824,26,44,INDIGO,GREEN,true)
	board(211,857,38,10)
	dot(230,824,17,INK)
	rim(230,824,14,3,COPPER)
	rim(230,824,15,1.3,MILK,3.9,6.1)
	dot(230,824,11,GREEN)
	var on := session.state.has("travel_P08")
	patch([230,815,237,824,230,833,223,824],MILK if on else LEAF,MINT if on else INDIGO)
	if on: halo(230,824,38,Color("8cffe495"))
	for x in [1395,1680,1918,2208,2490,2680]:
		post(x,705,868,8)
		rivet(x,705,5)
		for y in [707,710,714]:
			stroke(x-5,y+1,x+5,y-1,2,GOLD)
		board(x-7,855,14,11)
		spray(x+6,867,-26)

func stores() -> void:
	post(915,761,868)
	board(835,768,84,5)
	for x in [864,887,906]:
		var y := 789 if x==887 else 799
		stroke(x,772,x,y,1.7,INK)
		bell(x,y,9)
	# Mira's counter. The same gold cloth selvedge recurs downstairs.
	board(837,841,85)
	patch([842,842,887,842,884,863,874,860,861,863,843,861],RED,BERRY)
	box(843,856,42,2,GOLD)
	for j in 2: bell(895+j*15,835,6)
	_canopy(821,766,108,25,false)
	# Travelling merchant's wheelbarrow and bundled fabrics.
	for x in [1790,1854]:
		spoke(x,851,15)
		post(x-11,771,819,7)
	patch([1768,813,1875,813,1868,842,1776,842],INK)
	wash(1774,818,96,19,OAK,LOG)
	for i in 6:
		var x := 1776+i*15
		box(x,818,1,18,LOG)
		rivet(x+6,822,1.6)
		rivet(x+6,833,1.6)
	board(1766,813,112,5)
	board(1776,836,93,4)
	for i in 4:
		var x := 1789+i*22
		dot(x,803,11,LOG)
		dot(x,803,9,[RED,LEAF,COPPER,MAUVE][i])
		rim(x,803,7,2,GOLD,-1,3.4)
		rim(x,803,4,1.5,HAY)
	_canopy(1753,785,137,42,true)

func _canopy(x: float,y: float,w: float,h: float,stripe: bool) -> void:
	var step := w/7
	var a := x+step
	patch([x-3,y+1,a+3,y-h-3,x+w-17,y-h-3,x+w+2,y+1],INK)
	for i in 7:
		var u := a+5+i*step*.64
		var v := x+i*step
		var pale := stripe and i%2
		var c := MILK if pale else LEAF if stripe else Color("bd6358")
		var d := COPPER if pale else GREEN if stripe else BERRY
		patch([u,y-h,u+step*.64,y-h,v+step,y,v,y],c,d)
		patch([u+1,y-h,u+step*.3,y-h,v+5,y-4],HAY)
		oval(v+step*.5,y,step*.5+1,7,d)
		line([v,y,v+step*.28,y+5,v+step*.76,y+5,v+step,y],1.3,GOLD)
	box(a+5,y-h,step*4.5,2,GOLD)
	stroke(x,y-2,x+w,y-2,2,COPPER)

func _workshop(x: float) -> void:
	wash(x-34,742,68,110,INK,MAUVE)
	spoke(x,765,31,.25)
	for u in [2290,2305,2326,2343]:
		stroke(u,801,u,830,3,LOG)
		box(u-6,815,13,6,INDIGO)
		box(u-5,815,11,2,COPPER)
	for u in [2269,2356]: post(u,843,868)
	board(2265,842,97,9)
	patch([2320,828,2355,828,2348,836,2342,836,2347,842,2327,842,2333,836],GREEN,INK)
	box(2321,828,36,2,GOLD)
	box(2406,765,62,103,LOG)
	wash(2410,768,54,96,INDIGO,MAUVE)
	for j in 3:
		board(2405,795+j*30,63,6)
		spoke(2425,783+j*30,11,.32*j)
		spoke(2447,787+j*30,7)
	board(2400,762,72,8)

func gallery() -> void:
	# The high landing hangs from the north cornice. Only the sill takes weight.
	for x in [853,947,1067,1127]:
		post(x,-15,77 if x<1000 else 49,13)
		if x>1000:
			var y := 140 if x==1127 else 99
			stroke(x,49,x,y,3,INK)
			stroke(x+1,49,x+1,y,1,GOLD)
			bell(x,y,17)
	board(1056,43,87,7)
	for x in [875,924]:
		stroke(x,89,x-81,159,12,INK)
		stroke(x,89,x-81,159,7,OAK)
		stroke(x,87,x-82,157,2,COPPER)
	post(843,82,169,13)
	board(837,86,106,7)
	for x in [859,900]: post(x,38,73,6)
	board(851,34,59,10)
	for i in range(830,909,12): spray(maxi(839,i),91,rng.randf_range(15,72))
	for i in range(1152,1245,12): spray(i,18,rng.randf_range(22,81))
