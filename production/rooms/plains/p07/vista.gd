extends Node2D
## Wind through the relay. The plains, air and clock share the session timeline.
const REFERENCE := Vector2(1150,515)
const SUN := Vector2(1034,346)
const DRIFT := [Vector2(.45,.46), Vector2(.28,.34), Vector2(.12,.21)]
const TOP := [327,324,300]
# Bank, x, grass line, scale, opacity, phase.
const MILLS := [
	[0,920,481,.087,.43,.08], [0,1197,484,.064,.36,.39],
	[0,1790,478,.113,.42,.68], [0,1878,514,.074,.40,.41],
	[1,447,436,.225,.76,.41], [1,1398,434,.109,.56,.34],
	[2,149,559,.215,.59,.55],
]
var session: OrdinaryRoomSession
const SKY := preload("res://rooms/plains/dawn/meadows.png")
const MILL := preload("res://rooms/plains/dawn/props/mill.png")
const FIELDS := [preload("vista/east0.png"), preload("vista/east1.png"), preload("vista/east2.png")]
var time := 0.
var travel := Vector2.ZERO

func attach(s: OrdinaryRoomSession) -> void:
	session = s
	z_index = -20
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	present(0.)

func present(t: float) -> void:
	set_center(t, session.camera.base_center)

func set_center(t: float, center: Vector2) -> void:
	var offset := center - REFERENCE
	if t == time and offset == travel: return
	travel = offset
	time = t
	queue_redraw()

func _draw() -> void:
	var sun := SUN + travel*Vector2(.73,.59)
	draw_set_transform(sun)
	# A 52-unit sun. Keep clouds and the distant painted ridge continuous.
	# Mirror the last cloud bank beyond the east edge. Carry the upper
	# clouds into the overscan before blending to high sky.
	for strip in [[-1660,1254,0,688], [-406,682,688,632], [276,482,1320,336], [758,952,1656,-480]]:
		var x: float = strip[0]
		var w: float = strip[1]
		var src: float = strip[2]
		var span: float = strip[3]
		var facing := signf(span)
		var start := minf(src,src+span)
		var origin := sun + Vector2(x if facing > 0 else x+w, -280.8)
		draw_set_transform(origin,0,Vector2(facing,1))
		draw_texture_rect_region(SKY,Rect2(0,0,w,449.28),Rect2(start,0,absf(span),416))
		draw_set_transform(origin,0,Vector2(facing,-1))
		draw_texture_rect_region(SKY,Rect2(0,0,w,160),Rect2(start,0,absf(span),84))
	draw_set_transform(sun)
	var high := Color("056681")
	draw_polygon([Vector2(-1660,-440),Vector2(1710,-440),Vector2(1710,-281),Vector2(-1660,-281)],
		[high,high,Color(high,0),Color(high,0)])
	var warm := Color("ffcfb0")
	var clear := Color(warm,0)
	draw_polygon([Vector2(-1660,133),Vector2(1710,133),Vector2(1710,168),Vector2(-1660,168)],[clear,clear,warm,warm])
	draw_rect(Rect2(-1660,168,3370,850),warm)
	draw_rect(Rect2(-1660,-800,3370,360),high)
	draw_arc(Vector2.ZERO,58.9,0,TAU,96,Color("fff2ba52"),.65,true)
	draw_set_transform(Vector2.ZERO)
	for j in 3:
		var offset: Vector2 = travel*DRIFT[j]
		for m in MILLS:
			if m[0] == j: _mill(m,offset)
		_bank(j,offset)
	_light(sun)

func _mill(m: Array, offset: Vector2) -> void:
	var k: float = m[3]
	var anchor := offset+Vector2(m[1],m[2]-668*k)
	var tint := Color(1,.99,.97,m[4])
	# Reverse tower and sails together. The pennant now blows east.
	draw_set_transform(anchor,0,Vector2(-k,k))
	draw_texture_rect_region(MILL,Rect2(-207,-250,352,750),Rect2(96,26,352,750),tint)
	var uv := PackedVector2Array([Vector2(96,776),Vector2(448,776),Vector2(448,1006),Vector2(96,1006)])
	for j in 4: uv[j] /= MILL.get_size()
	var fog := Color(tint,.12)
	draw_polygon([Vector2(-207,500), Vector2(145,500), Vector2(145,730), Vector2(-207,730)],
			[tint,tint,fog,fog],uv,MILL)
	var angle: float = m[5]+time*(.14+.017/k)+.046*sin(1.14*time+m[1])
	draw_set_transform(anchor,angle,Vector2(-k,k)*.869)
	draw_texture_rect_region(MILL,Rect2(-488,-488,976,976),Rect2(504,10,976,976),tint)
	draw_set_transform(Vector2.ZERO)

func _bank(j: int, offset: Vector2) -> void:
	var base := offset+Vector2(-50,TOP[j])
	var h: int = FIELDS[j].get_height()
	var bottom := Vector2(0,h)
	if j==2: draw_rect(Rect2(base+bottom-Vector2(0,1),Vector2(2400,430)),Color("8eb5b1"))
	var prev: Vector2
	var old: Color
	for n in 101:
		var p := base+Vector2(24*n,0)
		var phase := (time+1.7-.19*j-p.x/200.)*TAU/5.5
		var gust := pow(.5+.5*cos(phase),3.)*(.84+.16*sin(phase*4.+p.x*.018))
		var w := gust+.051*sin(phase*4.+p.x*.04)-.31
		var tip := p+Vector2(18,10)*w*(.58+.24*j)
		var c := Color(.927,.95,.99).lerp(Color(1.12,1.065,.995),gust)
		if n:
			var u := n*.01
			draw_polygon([prev,tip,p+bottom,p+bottom-Vector2(24,0)],[old,c,Color.WHITE,Color.WHITE],
				[Vector2(u-.01,0),Vector2(u,0),Vector2(u,1),Vector2(u-.01,1)],FIELDS[j])
		prev = tip
		old = c

func _light(sun: Vector2) -> void:
	var clear := Color("fff4bb00")
	for i in range(-9,19):
		var d := i*.125+.03*cos(time*.42+i)
		var a := sun+Vector2(d,1)*32.
		var b := sun+Vector2(d,1)*390.
		var w := Vector2(48.+24.*sin(i*17.),0)
		var lit := Color(Color("fff4bb"),.086+.046*cos(time*.67+i*7.))
		draw_polygon([a,a+w*.15,b+w,b],[clear,lit,clear,clear])
	var blue := Color("6998aa")
	draw_polygon([Vector2(-90,410),Vector2(2390,410),Vector2(2390,725),Vector2(-90,725)],
		[Color(blue,0),Color(blue,0),Color(blue,.22),Color(blue,.22)])
	draw_rect(Rect2(-90,725,2480,500),Color(blue,.22))
