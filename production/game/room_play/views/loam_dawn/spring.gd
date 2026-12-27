extends "ink.gd"
## Water behind the curtain of roots. Most of its movement is visible
## through the negative spaces to either side of the basket, then below it.
const FALLS := [Vector4(401,826,39,471),Vector4(654,750,168,766),
	Vector4(1011,884,52,446),Vector4(761,1363,72,623),Vector4(1051,1413,103,745)]
const DRIFT := Vector2(.106,.087)

var water := false

func _draw() -> void:
	if water:
		cataracts()
		return
	wash(Rect2(-50,655,1850,206),Color("90aea600"),Color("72b9b3"))
	wash(Rect2(-50,861,1850,473),Color("72b9b3"),Color("357886"))
	wash(Rect2(-50,1334,1850,519),Color("357886"),Color("4a5985"))
	wash(Rect2(-50,1853,1850,346),Color("4a5985"),Color("9586bc"))
	flare(Vector2(736,913),Vector2(591,596),Color("ffe1a8b8"))
	flare(Vector2(751,1327),Vector2(532,490),Color("a7d8ce69"))
	flare(Vector2(864,1869),Vector2(532,372),Color("8dd8ea7c"))
	flare(Vector2(840,2192),Vector2(389,347),Color("ffdda7ae"))

func cataracts() -> void:
	rng.seed = 3177
	for run: Vector4 in FALLS:
		_fall(run)
	marks.finish(self)
	flare(Vector2(635,1254),Vector2(343,119),Color("83dbcc74"))
	flare(Vector2(834,1397),Vector2(471,154),Color("ffdeba39"))
	flare(Vector2(961,1684),Vector2(259,136),Color("91fee840"))
	flare(Vector2(830,1917),Vector2(189,136),Color("e9c6ef67"))

func _fall(run: Vector4) -> void:
	var dim := Color("236781") if run.y<1200 else Color("51518a")
	var white := Color("eaffd2") if run.y<1200 else Color("bee6ef")
	var shine := white.lerp(Color("5cbdbb"),.35)
	var origin := Vector2(run.x,run.y)
	for i in range(43):
		var u := i/42.
		var dx := u-.5
		var x := run.z*dx
		var width := Vector2(run.z/38.,0)
		var glow_color := shine.lerp(white,r(.05,.67)) if i%4 else dim
		var strength: float = r(.045,.29)*(.5+.5*sin(u*PI))
		var a := origin+Vector2(x*.82,r(-8,14))
		var b := origin+Vector2(x,.45*run.w)
		var c := origin+Vector2(1.53*x,run.w)
		var middle := Color(glow_color,strength)
		var end := Color(glow_color,0)
		marks.face([a,a+width,b+width,b],[end,end,middle,middle])
		marks.face([b,b+width,c+width*1.62,c],[middle,middle,end,end])
		for j in 7:
			var q := a.lerp(b,r(.13,1.98))
			flick(q,q+Vector2(r(-1.,1.),r(36.,126.)),r(.26,2.1),Color(white,r(.014,.087)))
	for i in 160:
		var spot := Vector2(origin.x+r(-.97,.97)*run.z,origin.y+run.w*r(.66,1.))
		var length: float = r(9.,run.z*.87)
		flick(spot,spot+Vector2(length,-.23*length),r(.66,3.73),Color(shine,r(.012,.095)),2.5)
