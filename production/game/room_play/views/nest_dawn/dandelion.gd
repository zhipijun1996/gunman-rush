extends "res://rooms/plains/p06/visual/paint.gd"
## Mature seed heads. A spiral of florets wraps around a rounded receptacle.
## A widening gap on the leeward half exposes the ribs. The papery tufts
## keep their individual silhouette as the whole flower nods on its stem.
var brush := preload("../causeway_dawn/strokes.gd").new()
var seed_id: int
var radius: float
var shedding := false

func p(points,ink):
	brush.mark(points,co(ink))

func _draw() -> void:
	rng.seed = seed_id
	var count := clampi(int(radius*2.8),105,281)
	glow(Vector2.ZERO,152,"ffe5ae",.34)
	glow(Vector2(-9,-17),114,"fffcdd",.35)
	for i in count:
		if i == floori(count*.5): _calyx()
		var z := i*2./count-1.
		var angle: float = i*2.39996+r(-.047,.047)
		var outward := Vector2.from_angle(angle)
		var axis := outward*sqrt(1.-z*z)
		var radial: float = r(84,99)
		var opening: float = .96 if not shedding else .54
		if axis.x+.62*axis.y < -opening and chance(.8): continue
		if axis.x > .05 and axis.y>.6 and chance(.66): continue
		if chance(.063): continue
		var core := axis*15
		var tip := axis*radial+Vector2(r(-6,3),r(-5,5))
		var warm := clampf(.47+.49*z-.18*axis.y-.16*axis.x,.04,1.)
		var straw: Color = mix("aa8b74","ffe09e",warm)
		var silk: Color = mix("fdc092","fff9da",warm)
		var air := .31+.49*warm
		var thickness := 1.+.75*(1.-smoothstep(28,115,radius))
		var grain := core.lerp(tip,.13)
		slash(core,grain,1.65,Color(straw,.68))
		slash(grain,tip,1.08*thickness,Color(silk,air*.69),1.3)
		beam(tip,grain.lerp(tip,.35),.71*thickness,Color(silk,air*.7))
		_floret(tip,outward,z,air,silk)
	brush.finish(self)

func _calyx() -> void:
	for i in 34:
		var n := Vector2.from_angle(i*2.3999)
		var q: Vector2 = n*r(9,20)
		var ink: Color = pick(["aa8b70","957165","bb8568","ffd99a","7a7963"])
		slash(-n*6,q,r(1,4.7),Color(ink,.72),.79)
		if i%3: beam(q,q+n*3,1.23,"f2ce99cd")

func _floret(tip: Vector2,n: Vector2,z: float,air: float,silk: Color) -> void:
	var scale_f: float = r(.72,1.36)
	var spread := n.orthogonal()*scale_f
	var thickness := 1.+.88*(1.-smoothstep(26,112,radius))
	slash(tip-spread*11,tip+spread*12,7.*thickness,Color(silk,.15*air),2.2)
	var lean := Vector2(-1.77,-.39)*scale_f
	# Look down on the filaments nearest us, edge-on round the silhouette.
	var phase: float = r(0,PI)
	var step := TAU/9.
	for j in 9:
		var a := j*step+phase
		var fibre := spread*cos(a)+n*z*sin(a)
		var end: Vector2 = tip+fibre*r(8,16)+n*3.+lean
		var lift := tip+fibre*3.+n*4.
		var opacity := air*(1.-.27*sin(a))
		slash(tip,end,1.72*thickness,Color(silk,opacity*.42),.87)
		beam(lift,end,.92*thickness,Color(silk,opacity*.93))
		if j%4==1: slash(lift,end+lean,.53,Color("fffde8",opacity),.79)
