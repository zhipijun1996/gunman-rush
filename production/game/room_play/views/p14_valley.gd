extends "p14_ink.gd"

func _draw() -> void:
	_farm()
	_works()

func _farm() -> void:
	patch([-60,455,50,447,190,453,282,469,496,480,760,462,929,402,1210,399,1210,660,-60,660],Color("c9d27a"))
	for x in [114,138,148,212,406,414,469,509,516,777,853,870,882]:
		var h := 23+10*cos(x*.27)
		var y := 468+10*sin(x*.013)-maxf(0,x-700)*.16
		draw_set_transform(Vector2(x,y))
		draw_rect(Rect2(0,-h,2,h),Color("719678"))
		patch([-3,-4,-6,-h*.48,-2,-h*1.26,6,-h*.72,9,-9],Color("74a083"))
		patch([-2,-h*1.26,6,-h*.72,9,-9,4,-9],Color("99b47b"))
	draw_set_transform(Vector2.ZERO)
	patch([330,424,363,424,374,489,320,489],Color("fff0bb"))
	patch([352,424,363,424,374,489,358,489],Color("ceab79"))
	patch([323,426,345,407,361,415,369,426],Color("b86550"))
	draw_rect(Rect2(342,467,10,18),Color("786d5c"))
	draw_rect(Rect2(344,446,6,8),Color("97765d"))
	for home: Vector3 in [Vector3(231,472,1.3),Vector3(283,478,.75),Vector3(416,482,.9),Vector3(448,483,.5),Vector3(735,451,.65),Vector3(763,449,.46)]:
		draw_set_transform(Vector2(home.x,home.y),0,Vector2.ONE*home.z)
		draw_rect(Rect2(-15,-14,30,16),Color("fff1b4"))
		draw_rect(Rect2(-10,-11,6,10),Color("987052"))
		draw_rect(Rect2(8,-26,4,10),Color("b47652"))
		patch([-21,-13,-11,-24,9,-24,19,-13],Color("bd6550"))
		patch([4,-12,10,-22,18,-12,18,0,4,0],Color("dba76a"))
	draw_set_transform(Vector2.ZERO)
	patch([-32,501,117,481,237,468,356,480,461,477,631,462,729,441,777,442,955,427,1140,440,1150,690,-32,690],Color("9cba62"))
	patch([372,478,473,478,657,459,733,441,813,443,615,478,438,493],Color("e9d77b"))
	patch([352,481,438,479,527,485,615,484,653,488,664,496,637,509,539,542,468,544,622,504,636,495,614,490,504,490,433,481],Color("ffe8a1"))
	patch([0,517,165,474,292,472,485,505,577,539,610,659,-40,664],Color("618d69"))
	patch([418,534,636,514,747,472,843,443,983,439,1210,444,1210,674,376,680],Color("e9cb68"))
	patch([430,550,636,525,747,495,865,460,947,452,1210,478,1210,678,380,682],Color("aaba59"))
	patch([0,537,98,507,219,493,341,510,500,555,660,530,830,490,1014,478,1165,478,1165,668,-30,688],Color("6d995b"))
	wash(Rect2(-40,523,1210,142),Color("497e6900"),Color("385d5c"))

func _works() -> void:
	# Break the skyline to let the field light come through the spokes.
	for stack: Vector2 in [Vector2(1149,295),Vector2(1268,208),Vector2(1307,238),Vector2(1430,153)]:
		draw_set_transform(stack)
		patch([-9,0,9,0,20,222,-20,222],Color("838481"))
		draw_rect(Rect2(-11,0,22,6),Color("526875"))
		draw_rect(Rect2(-9,6,4,128),Color("e2ab72"))
		for y in [24,54]:
			draw_rect(Rect2(-11,y,22,11),Color("b16c50"))
	draw_set_transform(Vector2.ZERO)
	for i in 11:
		var start := Vector2(1083+i*46,195-23*sin(i))
		draw_line(start,start+Vector2.DOWN*342,Color("38566a30"),11)
	for building: Vector3 in [Vector3(1107,389,92),Vector3(1184,330,110),Vector3(1280,294,130),Vector3(1385,312,145)]:
		draw_set_transform(Vector2(building.x,building.y))
		var w := building.z
		patch([0,0,w*.45,-31,w*.45,-3,w,-31,w,220,0,220],Color("70808a"))
		for j in 4:
			draw_rect(Rect2(0,4+43*j,w,38),Color("536b79"))
			for k in 5:
				var x := 7+k*.18*w
				draw_rect(Rect2(x,9+43*j,w*.13,22),Color("e4a566") if (j*3+k*5)%7>1 else Color("9b8174"))
				draw_rect(Rect2(x,16+43*j,w*.13,2),Color("89695d"))
				draw_rect(Rect2(x+w*.07,9+43*j,1,22),Color("89695d"))
	draw_set_transform(Vector2.ZERO)
	for point: Vector2 in [Vector2(1400,161),Vector2(1468,202)]:
		draw_line(point,point+Vector2.DOWN*270,IRON,22)
		draw_line(point+Vector2.LEFT*9,point+Vector2(-9,257),BRASS,3)
		for y in [32,160,187]:
			draw_rect(Rect2(point+Vector2(-15,y),Vector2(30,9)),INK)
	draw_polygon([Vector2(1177,82),Vector2(1510,82),Vector2(1510,517),Vector2(1177,517)],
		[Color("34546f00"),Color("2e546baf"),Color("2e546b73"),Color("34546f00")])
