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
	streamers(Vector2(175,454),Vector2(725,293),113,53)
	streamers(Vector2(970,282),Vector2(1749,0),204,65)
	_mast(725,293,1)
	_mast(970,282,-1)
	rays(sun,695,.127)
	glow(Vector2(779,949),153,"ffdeb6",.6)
	# Late shafts through the west seam fall into the hollow.
	for i in 5:
		var a := Vector2(194+i*51,549)
		var b := Vector2(484+i*64,1095)
		var lit := Color(Color("ffe5ac"),.12+.043*sin(2*i+clock))
		var dim := Color(lit,0)
		draw_polygon([a,a+Vector2(18,0),b+Vector2(91,0),b],[dim,dim,lit,dim])

func _mast(x: float, cleat: float, side: int) -> void:
	if not view.intersects(Rect2(x-50,243,100,178)): return
	var elbow := Vector2(x+side*40,315)
	var truss := [Vector2(x,263),elbow,Vector2(x,373)]
	line(truss,"373049b0",5)
	line(truss,"af67568a",2.3)
	l(Vector2(x+1,262),elbow+Vector2(1,-1),"ffd389c1",.9)
	dot(elbow,4,"393951")
	dot(elbow,2,"f8bd76")
	box(x-5,252,10,162,"342b45cb")
	box(x-3,253,6,158,"ae6557a5")
	box(x+2,253,1.4,157,"ffde8cd3")
	for y in [254,cleat-4,cleat+2,370,402]:
		box(x-6,y,12,4,"373149")
		box(x-5,y,10,1.5,"e7a364")
	dot(Vector2(x,cleat),3.8,"23293e")
	dot(Vector2(x,cleat),1.9,"ffcf84")
	p([Vector2(x-6,252),Vector2(x,245),Vector2(x+6,252)],"614352")
	l(Vector2(x,245),Vector2(x+6,252),"ffe098",1.25)
