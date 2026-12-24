extends "../dawn/vista.gd"

var item: Node2D
var chest: WorldCoinChest

func landscape() -> void:
	sky(Vector2(1204,253),Vector2(.24,.18),.52)
	mill(641,351,.202,.48,Vector2(.21,.23))
	mill(1717,380,.146,.47,Vector2(.21,.23))
	field(0,Vector2(-148,169),Vector2(.85,.55))
	_mist(55,620,Color("977ca01b"),Color("415389ab"))
	field(2,Vector2(-195,318),Vector2(.78,.62))
	_mist(302,713,Color("3c659130"),Color("2760879e"))
	field(4,Vector2(-420,449),Vector2(.84,.84),Color("dbe7fc"))
	_mist(396,720,Color("5c90af0d"),Color("377286ab"))
	for side in [-1,1]:
		var a := Vector2(0 if side<0 else 1925,-5)
		var b := a+Vector2(1195 if side<0 else -620,0)
		var d := Vector2(0,742)
		draw_polygon([a,b,b+d,a+d],[Color("133158e1"),Color("3e629200"),Color("41869600"),Color("29516db3")])
	rays(Vector2(475,-59),490,.067)
	glow(Vector2(475,82),268,"ffedaa",.62)
	_laundry(707,1080,42,6)
	_laundry(1328,1625,30,4)
	_shafts()
	# Cool out the dead ends beyond the caches, before adding the
	# warm reflection that departs with each prize.
	for sign_x in [-1,1]:
		var a := Vector2(1925 if sign_x==1 else 0,118)
		var near := Vector2(sign_x*-191,0)
		var d := Vector2(0,507)
		draw_polygon([a,a+near,a+near+d,a+d],[Color("1a2247c6"),Color("1c375500"),Color("1c375500"),Color("102042c4")])
	if item.visible:
		glow(item.position-Vector2(0,27),102,"ffa761",.79)
		glow(item.position-Vector2(0,27),59+sin(clock*2)*6,"fff3ae",.93)
	if not chest.opened():
		glow(chest.position,123,"ffab73",.8)
		glow(chest.position,67+cos(clock*2)*7,"ffe8a9",.86)

# Feather each layer across its old horizon. Keep the original gradient
# below that band and carry its last tint behind the solid floor.
func _mist(horizon: float,base: float,top: Color,foot: Color) -> void:
	var end := horizon+44.
	var join := top.lerp(foot,44./(base-horizon))
	wash(Rect2(-10,horizon-44,1950,88),Color(top,0),join)
	wash(Rect2(-10,end,1950,base-end),join,foot)
	wash(Rect2(-10,base,1950,740-base),foot,foot)

func _shafts() -> void:
	for i in 22:
		var f := i/21.
		var a := Vector2(1154+130*f,126)
		var b := Vector2(632+514*f+22*sin(clock*.41+i),762+54*cos(i))
		var d := Vector2(67+31*cos(i*.92),0)
		var c := Color(Color("fff5bc"),.044+.021*sin(clock*.62+i))
		var dim := Color(c,0)
		draw_polygon([a-d*.28,a,b,b-d],[dim,c,c,dim])
		draw_polygon([a,a+d*.28,b+d,b],[c,dim,dim,c])
	glow(Vector2(965,571),252,"ffda94",.38)

# Curved clotheslines lashed above the footway. Vary the size and tension
# of each hanging panel. Only the corners along the cord stay pinned.
func _laundry(x: float,end: float,sag: float,count: int) -> void:
	if not view.grow(60).intersects(Rect2(x,142,end-x,126)): return
	var rope := PackedVector2Array()
	for i in 43:
		var f := i/42.
		rope.append(Vector2(lerpf(x,end,f),144+4*sag*f*(1-f)))
	line(rope,"343146bf",2.6)
	line(rope,"d5ad81bd",.9)
	for i in range(1,count+1):
		var t := i/(count+1.)
		var a := Vector2(lerpf(x,end,t),144+4*sag*t*(1-t))
		var f := Wind.field(a.x,a.y,clock)
		var hue := (i+int(x))%4
		var length := 64. if hue in [0,3] else 41.
		var angle := atan2(4*sag*(1-2*t),end-x)
		place(a.x,a.y,angle)
		_panel(hue,17 if length>50 else 9,length,f,a.x)
		reset()

func _panel(hue: int,half: float,length: float,gust: float,phase: float) -> void:
	var base := Color(["b64954","d58a52","3a747b","c35857"][hue])
	var rim := Color(["ffac72","ffe09c","9bc7ab","ffd28f"][hue])
	var side := PackedVector2Array()
	var other := PackedVector2Array()
	var prev: Array[Vector2] = []
	var prev_color: Array[Color] = []
	# Level cross-sections never intersect as the free edge whips back.
	# Gather the cloth by shifting the pleats horizontally in each row.
	for j in 9:
		var f := j*.125
		var wave := sin(f*5.1-clock*3.7+phase)
		var belly := Vector2(-length*f*(.21+.58*gust)+wave*f*6,length*f*(1.-.39*gust))
		var reach := half*(1.-f*.26)
		var crease := .29+.12*wave
		var row: Array[Vector2] = []
		var tints: Array[Color] = []
		for u: float in [-1.,-.65,crease-.32,crease,.84,1.]:
			var q := belly+Vector2(u*reach,0)
			var shade := .25+.24*sin(7*u+f*2.4+phase)+f*.29
			var tint := base.lerp(rim,shade)
			if j in [1,7]: tint=tint.lerp(rim,.64)
			tint.a=.83
			if j and row.size():
				var k := row.size()
				draw_polygon([prev[k-1],prev[k],q,row[-1]],[prev_color[k-1],prev_color[k],tint,tints[-1]])
			row.append(q)
			tints.append(tint)
		prev=row
		prev_color=tints
		side.append(row[0])
		other.append(row[-1])
	line(side,"713b559f",1.17)
	line(other,"fff2abcc",1.27)
	line(prev,"ffe29e9f",.88)
	if half>12:
		slash(side[1],side[4].lerp(other[4],.31),1.75,"862e464f",-1.4)
		slash(other[1],other[5].lerp(side[5],.29),1.45,"fff1b676",1.27)
	for s in [-1,1]:
		var pin := Vector2(half*s*.85,-2)
		l(pin,pin+Vector2(-1,6),"673e4f",3.6)
		l(pin,pin+Vector2(-1,6),"f5b472",1.4)
