extends "../dawn/vista.gd"
## Across the headrace the hills are high enough to show through three
## storeys. View-relative slip is small at the lintels and largest beyond.
func sun_position() -> Vector2:
	var shift := (travel.y+1075.)*.76 if view.size.y<2999 else 0.
	return Vector2(566+travel.x*.42,210+shift*.33)

func landscape() -> void:
	var slip := travel
	travel.y = (travel.y+1075.)*.76 if view.size.y<2999 else 0.
	sky(Vector2(566,210),Vector2(.42,.33),.8)
	var cap := sun.y+610
	wash(Rect2(-300,cap-160,2100,720),Color("ffc48f00"),Color("578997"))
	wash(Rect2(-300,cap+560,2100,574),Color("578997"),Color("689b9b"))
	wash(Rect2(-300,cap+1134,2100,1580),Color("689b9b"),Color("2b626f"))
	mill(1088,830,.26,.46,Vector2(.21,.24))
	field(1,Vector2(-572,501),Vector2(.74,1.02),Color("fff3e5f3"))
	field(3,Vector2(-321,741),Vector2(.69,1.22),Color("f6e7d8ce"))
	wash(Rect2(-300,947,2100,260),Color("527d8800"),Color("638992"))
	wash(Rect2(-300,1207,2100,777),Color("638992"),Color("9bc3aa"))
	travel = Vector2(slip.x,slip.y-377)
	mill(1304,1881,.275,.6,Vector2(.23,.2))
	mill(458,1709,.21,.29,Vector2(.2,.185))
	field(2,Vector2(-624,1417),Vector2(.77,1.08),Color("ffeedadd"))
	field(4,Vector2(-205,1644),Vector2(.7,1.27),Color("fff6eded"))
	wash(Rect2(-220,1854,1890,196),Color("98b1a400"),Color("95b2a2"))
	wash(Rect2(-220,2050,1890,744),Color("95b2a2"),Color("4c8289"))
	wash(Rect2(-220,2794,1890,540),Color("4c8289"),Color("e8c18e"))
	travel = Vector2(slip.x,slip.y-1191)
	mill(475,2410,.41,.18,Vector2(.16,.13))
	mill(674,2785,.32,.48,Vector2(.14,.12))
	field(3,Vector2(-806,2490),Vector2(.81,.99),Color("ffe5ccc5"))
	field(4,Vector2(-110,2683),Vector2(.66,1.13),Color("fff2d9da"))
	wash(Rect2(-220,2763,1890,299),Color("efe4aa00"),Color("ffdb99a8"))
	travel = slip
	rays(Vector2(559,-120),1360,.038)
	glow(Vector2(712,1931)+slip*.08,607,"ffdfa7",.47)
	glow(Vector2(341,2250)+slip*.15,442,"ffc499",.26)
	glow(Vector2(879,2466)+slip*.07,545,"fff4c4",.51)
	glow(Vector2(877,2981),333,"fff3ba",.72)
