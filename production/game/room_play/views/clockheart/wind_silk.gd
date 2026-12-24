extends RefCounted
## Two halves of one ribbon share the centre seam until its cut end.
## A fixed strip mesh lets the cloth turn edge on without retriangulating.
const Wind = preload("res://rooms/plains/p06/visual/wind.gd")
const ROWS := 10
const FLAME := Color("ff8552")
const SILK := Color("e3533b")
const WINE := Color("88283c")
const HEM := Color("ffbd65")
const LIGHT := Color("fff1ac")
var pin: Vector2
var span: float
var height: float
var phase: float
var bounds: Rect2
var count: int
var index := PackedInt32Array()
var points := PackedVector2Array()
var colors := PackedColorArray()

func _init(p: Vector2, length: float, width: float, offset: float) -> void:
	pin = p
	span = length
	height = width
	phase = offset
	bounds = Rect2(p-Vector2(length+3,width*2),Vector2(length+6,width*4))
	count = ceili(span/8.)
	points.resize((count+1)*ROWS)
	colors.resize(points.size())
	for i in count:
		for row in ROWS-1:
			if row == 4: continue
			var a := i*ROWS+row
			var b := a+ROWS
			index.append_array([a,b,b+1,a,b+1,a+1])

func paint(canvas: Node2D, t: float) -> void:
	var gust := Wind.field(pin.x,pin.y,t)
	var pull := 0.934+.064*gust
	var ripple := t*3.16+phase+.51*gust
	var edge := PackedVector2Array()
	for i in count+1:
		var u := float(i)/count
		# The bights travel left. Slack loads the belly first, fine wrinkles
		# travel faster than the long swell, and the eyelet stays pinned.
		var a := 9.6*u-ripple
		var b := 16.*u-4.9*t-phase*1.6
		var wave := .47*sin(a)+.16*sin(b)+.07*sin(1.65*b+a*.4)
		var sag := (.53-.63*gust)*sin(PI*u)
		var centre := pin+Vector2(-span*u*pull,height*(.27+sag+wave*sqrt(u)))
		var turn := sin(a-.84)+.28*cos(b)
		var roll := .5+.5*sin(a*.82+b*.27+.72)
		var w := height*(.25+.19*turn+.11*roll)
		w = lerpf(height*.175,w,smoothstep(0,.21,u))
		var fork := maxf(0,(u-.883)/.117)
		w += fork*height*.15
		var crown := centre-Vector2(0,w)
		var h := Vector2(0,w*2)
		var ridge := .17+.18*roll
		var crease := .49+.1*sin(b*.75)
		var shade := .85-.13*roll
		var j := i*ROWS
		points[j] = crown
		points[j+1] = crown+h*.065
		points[j+2] = crown+h*ridge
		points[j+3] = crown+h*(ridge+.042)
		points[j+4] = crown+h*lerpf(crease,.01,fork)
		points[j+5] = crown+h*lerpf(crease,1.,fork)
		points[j+6] = crown+h*shade
		points[j+7] = crown+h*(shade+.05)
		points[j+8] = crown+h*.94
		points[j+9] = crown+h
		# Draw both tapered pennants into the slit.
		if fork>0:
			points[j+1] = crown.lerp(points[j+1],1.-fork)
			points[j+2] = crown.lerp(points[j+2],1.-fork)
			points[j+3] = crown.lerp(points[j+3],1.-fork)
			for k in range(6,9):
				points[j+k] = points[j+9].lerp(points[j+k],1.-fork)
		var shine := clampf(.35+.44*turn+.17*roll+.06*sin(i*4.1),0,1)
		var face := WINE.lerp(SILK,.23+.76*shine)
		var silk := SILK.lerp(FLAME,shine)
		colors[j] = HEM.lerp(LIGHT,shine)
		colors[j+1] = silk
		colors[j+2] = face.lerp(HEM,.25*roll)
		colors[j+3] = silk.lerp(HEM,.46*roll*shine)
		colors[j+4] = face
		colors[j+5] = face
		colors[j+6] = WINE.lerp(face,.48)
		colors[j+7] = face
		colors[j+8] = WINE.lerp(SILK,.33+.44*roll)
		colors[j+9] = Color("752332")
		edge.append(crown)
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),index,points,colors)
	canvas.draw_polyline(edge,Color("ffda848e"),1.1,true)
	# Small gold lozenges woven into the loaded end, deformed with the seam.
	for n in [3,8]:
		var j: int = n*ROWS
		var left := points[j+2*ROWS+4]
		var right := points[j-2*ROWS+4]
		var high := points[j+2]
		var low := points[j+6]
		canvas.draw_polyline([left,high,right,low,left],Color("ffce78b0"),1.3,true)
		canvas.draw_line(high.lerp(low,.35),high.lerp(low,.65),Color("ffdd8bc8"),2,true)
