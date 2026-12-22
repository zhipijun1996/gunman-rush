extends "vista.gd"
## From the sheltered wake-up hollow the sails are seen in fragments.
## The same rotor is revealed in full after climbing out of the mill.
func landscape() -> void:
	sky(Vector2(1644,605),Vector2(.47,.61),.98)
	mill(2180,723,.21,.51,Vector2(.3,.31))
	field(0,Vector2(-740,596),Vector2(1.16,1))
	mill(1143,852,.263,.66,Vector2(.16,.22))
	field(1,Vector2(-727,695),Vector2(1.16,1.05))
	mill(431,1078,.55,.84,Vector2(.12,.16))
	mill(177,990,.21,.57,Vector2(.12,.16))
	field(3,Vector2(-725,792),Vector2(1.15,1.08))
	field(4,Vector2(-653,984),Vector2(1.14,1.12))
	wash(Rect2(-650,589,3310,820),Color("37457000"),Color("46587746"))
	# Receding legs do not intrude into the path to the gun.
	for x in [721,965]:
		box(x,250,10,176,"34364b7b")
		l(Vector2(x+5,253),Vector2(x+5,421),"ffdb8943",2)
		line([Vector2(x,260),Vector2(x+46,315),Vector2(x,374)],"4238527b",5)
	streamers(Vector2(175,454),Vector2(725,293),113,53)
	streamers(Vector2(970,282),Vector2(1749,0),204,65)
	rays(sun,695,.127)
	glow(Vector2(779,949),153,"ffdeb6",.6)
	# Late shafts through the west seam fall into the hollow.
	for i in 5:
		var a := Vector2(194+i*51,549)
		var b := Vector2(484+i*64,1095)
		var lit := Color(Color("ffe5ac"),.12+.043*sin(2*i+clock))
		var dim := Color(lit,0)
		draw_polygon([a,a+Vector2(18,0),b+Vector2(91,0),b],[dim,dim,lit,dim])
