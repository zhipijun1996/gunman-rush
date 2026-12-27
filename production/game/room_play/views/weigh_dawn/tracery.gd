extends "res://rooms/plains/p06/visual/paint.gd"
## Reflected light from the valley and the changing image of the sail
## on the veil of chaff. These washes remain behind the stone and actors.
var view: Rect2
var clock := 0.
var angle := 0.
var sun := Vector2.ZERO
var axle := Vector2.ZERO
var shadow: Texture2D
var edges: Array[Rect2]

func _draw() -> void:
	if view.position.y<1365:
		_crown()
	if view.end.y>1060 and view.position.y<2320:
		_dust()
	if view.end.y>2170:
		_sill()
	# The contacts are tight at the grass and soften into each casting.
	for lip in edges:
		if not view.grow(227).intersects(lip): continue
		var mid := lip.get_center()
		var dx := clampf((mid.x-sun.x)*.0015,-.75,.74) if mid.y<1600 else -.33
		var d := Vector2(dx,1.)*(100. if lip.size.y>1 else 214.)
		var a := lip.position-Vector2(3,-2)
		var b := a+Vector2(lip.size.x+6,0)
		draw_polygon([a,b,b+d,a+d],[Color("23203f32")],
			[Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN],shadow)
		var size := Vector2(lip.size.x*.73,19)
		draw_texture_rect(halo,Rect2(mid-size+Vector2(0,9),size*2),false,Color("141b3943"))

func _crown() -> void:
	var opening := Vector2(555,-73)
	var phase := .5+.5*cos((Vector2.UP.angle()-angle-.14)*5.)
	var shine := 1.-.62*phase
	glow(sun,352,"ffd881",.28*shine)
	glow(sun,142,"fff8c0",.34*shine)
	glow(opening,377,"fff4bd",.75)
	for j in 5:
		var heading := Vector2.from_angle(angle+j*TAU/5.)
		var root := axle+heading*53
		var corner := root+heading*325
		var wide := -heading.orthogonal()
		var skew := Vector2(-68,216)
		# The projection reaches into the throat when a blade crosses it.
		var s := corner+skew
		var mag := .16*smoothstep(-.45,.5,heading.y)
		if mag<.0001: continue
		var shade := Color(Color("2e3758"),mag)
		var pale := Color(shade,0)
		draw_polygon([root+skew*.25,s,s+wide*157,root+skew*.25+wide*53],[pale,shade,pale,pale])
		if absf(wide.cross(skew))<.15: continue
		draw_polygon([s,s+wide*157,s+wide*139+skew,s+skew],[shade,pale,pale,pale])
	for j in 14:
		var slope := -.39+.057*j+.029*sin(j+clock*.36)
		var v := Vector2(slope,1)
		var foot := opening+v*(1135.+245.*cos(9*j))
		var tint := Color(Color("ffebaa"),(.068+.037*cos(clock*.56+3*j))*shine)
		var dim := Color(tint,0)
		var w := Vector2(47.+26.*cos(52*j),0)
		draw_polygon([opening-w*.3,opening+w*.3,foot+w*1.5,foot-w*.6],[dim,tint,dim,dim])

func _dust() -> void:
	var mid := Vector2(658,1580)
	glow(mid,522,"f9d594",.29)
	glow(Vector2(1267,1833),483,"ffae73",.47)
	glow(Vector2(375,2008),576,"ffd695",.21)
	for i in 15:
		var u := sin(clock*.52+4*i)
		var origin := Vector2(1184+i*10.,1473+i*24.+17*u)
		var end := origin+Vector2(-1191,751+80.*cos(i))
		var size := Vector2(12,18)*(1.5+cos(i*1.75+.13*clock))
		var peak := origin.lerp(end,.49)
		var c := Color(Color("ffe8af"),.078+.041*u)
		var fog := Color(c,0)
		draw_polygon([origin-size*.42,origin+size*.42,peak+size,peak-size],[fog,fog,c,fog])
		draw_polygon([peak-size,peak+size,end+size*1.7,end-size*1.7],[fog,c,fog,fog])
		if i%4: continue
		var glint := peak-size*.03
		beam(glint,origin.lerp(peak,.16),1.6,Color(c,.08))
		beam(glint,peak.lerp(end,.67),1.6,Color(c,.1))

func _sill() -> void:
	var mouth := Vector2(842,3076)
	glow(mouth,530,"ffedb0",.55)
	glow(Vector2(926,2486),398,"fff5c0",.31)
	for i in 12:
		var sway := sin(i*1.81+clock*.41)
		var d := Vector2((i-6)*.097+sway*.028,-1.)
		var tip := mouth+d*(561+102*cos(i))
		var a := mouth+d*95
		var w := Vector2(14+sway*6,0)
		var lit := Color(Color("fff3b5"),.096+.04*sway)
		var fog := Color(lit,0)
		draw_polygon([a-w,a+w,tip+w*3,tip-w],[fog,lit,fog,fog])
