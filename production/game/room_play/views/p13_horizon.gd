extends "p14_ink.gd"
## The horizon stays in the clear behind the sail tips and chapel roofs.

func _draw() -> void:
	wash(Rect2(-450,-160,2650,600),Color("519cb5"),Color("fff3cd"))
	wash(Rect2(-450,440,2650,320),Color("fff3cd"),Color("9dcaca"))
	var sun := Vector2(1084,250)
	for i in range(22,0,-1):
		draw_circle(sun,85+10*i,Color("fff3bc0f"))
	draw_circle(sun,85,MILK,true,-1,true)
	for p: Vector3 in [Vector3(105,161,1.42),Vector3(795,117,1.18),Vector3(1073,197,.73),Vector3(1401,268,.95),Vector3(340,331,1.39),Vector3(140,365,.86)]:
		draw_set_transform(Vector2(p.x,p.y),-.055,Vector2.ONE*p.z)
		patch([-254,0,-94,-13,-64,-22,-12,-21,58,-39,106,-37,156,-19,208,-11,330,0,111,-7,55,-5,8,-11,-124,-5],Color("fffbe4ac"))
		patch([-88,12,135,8,176,11,6,12],Color("fffbe6ae"))
	draw_set_transform(Vector2.ZERO)
	_ridge(489,159,33,180,Color("c7d3ae"))
	_ridge(551,176,31,104,Color("94b69c"))
	_ridge(571,173,16,178,Color("79a695"))
	patch([-360,604,44,545,277,503,475,501,772,530,1001,475,1210,419,1620,347,2048,339,2048,844,-360,844],Color("9cbb64"))
	patch([593,550,751,521,996,471,1292,398,1561,389,1849,354,1964,382,1521,410,1210,448,921,518,750,540],Color("e5d477"))
	patch([775,570,1100,471,1487,375,1773,370,2060,360,2060,565,1292,640],Color("739756"))
	patch([-360,531,197,540,476,587,683,600,1017,506,1559,457,2021,422,2021,950,-360,950],Color("618e79"))
	for i in 22:
		var x := 818+42*i
		var y := 534-173*smoothstep(705,1663,x)+19*sin(3.7*i)
		var h := 17+18*cos(i*.93)
		if h<8: continue
		draw_set_transform(Vector2(x,y))
		patch([-7,0,-9,-h*.5,-1,-h,6,-h*.78,11,-4],Color("789975"))
		draw_rect(Rect2(0,-6,2,8),Color("61836d"))
	draw_set_transform(Vector2.ZERO)
	draw_polygon([Vector2(-300,160),Vector2(576,160),Vector2(804,744),Vector2(-300,900)],
		[Color("92c7ce00"),Color("a4cfd500"),Color("a4cfd539"),Color("a4cfd5de")])

func _ridge(start: float, climb: float, height: float, period: float, color: Color) -> void:
	var path := PackedVector2Array([Vector2(-360,930)])
	for x in range(-360,2061,20):
		path.append(Vector2(x,start-climb*smoothstep(180,1740,x)+height*sin(x/period+start*.14)))
	path.append(Vector2(2060,930))
	draw_colored_polygon(path,color)
