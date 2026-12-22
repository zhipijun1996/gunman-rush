extends "vista.gd"
## Two wind scoops among a forest of deep struts. The gold shaft opens to a
## distant gap in the rolling fields at the same height as the valley floor.
func landscape() -> void:
	sky(Vector2(859,390),Vector2(.57,.39),.89)
	mill(1361,613,.27,.52,Vector2(.29,.31))
	field(0,Vector2(-706,394),Vector2(1,.98))
	mill(376,886,.42,.59,Vector2(.18,.25))
	field(2,Vector2(-348,672),Vector2(.96,1.08))
	mill(1740,1012,.21,.63,Vector2(.13,.18))
	field(3,Vector2(-660,875),Vector2(.91,1.14))
	wash(Rect2(-30,377,2000,1250),Color("386a8500"),Color("2572808c"))
	for post in [Vector2(321,698),Vector2(477,697),Vector2(1105,727),Vector2(1190,725),Vector2(671,994),Vector2(1592,966)]:
		_strut(post)
	field(4,Vector2(-714,1160),Vector2(.97,1.21),Color("e8e9f8"))
	streamers(Vector2(594,8),Vector2(1093,-2),61,49)
	streamers(Vector2(396,317),Vector2(1176,153),135,76)
	streamers(Vector2(1193,352),Vector2(1781,438),77,60)
	# Below d005 the last bank of P06 fades into the light between the scoops.
	draw_polygon([Vector2(531,-8),Vector2(1198,-8),Vector2(1198,155),Vector2(531,155)],
		[Color.WHITE,Color.WHITE,Color("ffffff00"),Color("ffffff00")],
		[Vector2(.16,.58),Vector2(.41,.58),Vector2(.41,1),Vector2(.16,1)],Dawn.BANKS[4])
	rays(Vector2(858,14),1350,.067)

func _strut(pos: Vector2) -> void:
	for i in range(0,1460-int(pos.y),66):
		var a := pos+Vector2(-i*.042,i)
		var b := a+Vector2(24+i*.088,0)
		var d := Vector2(0,66)
		var color := Color(Color("272444"),.36*exp(-i/380.))
		l(a,a+d-Vector2(3,0),color,5)
		l(b,b+d+Vector2(3,0),color,5)
		l(a,b+d,color,3)
		l(b,a+d,color,3)
		l(a,b,color,6)
		l(a,b,Color("ffdc8952"),1.2)
