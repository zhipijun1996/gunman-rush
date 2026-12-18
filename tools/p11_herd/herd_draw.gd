extends RefCounted

# The two fans hinge on the same pin as the breast strap. All joints below
# the pin can recoil independently of the load-bearing edge of the feathers.
const Flock = preload("res://flock.gd")
const Ink := Color("211e32")
const Soft := Color("353046")
const Blue := Color("27364f")
const Deep := Color("1f505f")
const Fur := Color("337279")
const Haze := Color("77adb0")
const Moss := Color("b0c59c")
const Sand := Color("e69c53")
const Brass := Color("a4563b")
const Umber := Color("61323a")
const Gold := Color("ffce68")
const Sun := Color("fff1af")
const Ivory := Color("fff5cf")
const Blush := Color("eab396")
const Surf := Color("85ffeb")


var _flock := Flock.new()
var _paths := {}
var _outlines := {}
var _canvas: Node2D
var _world: Transform2D
var _back: Transform2D
var _warmth: GradientTexture2D
var _fade := 1.0
var _time := 0.0


func draw(canvas):
	_canvas = canvas
	_time = canvas.t
	var pan: bool = canvas.w.args.get("pan","0") == "1"
	for b in canvas.herd:
		if b.state == "gone":
			continue
		var rel: Vector2 = b.p-canvas.w.camera
		if pan or (absf(rel.x)<655 and rel.y > -260 and rel.y < 412):
			_animal(b)
	_canvas.draw_set_transform(Vector2.ZERO)
	var actor: Vector2 = canvas.w.player.global_position
	for b in canvas.herd:
		if b.state in ["circle","gone","sink"]:
			continue
		var delta: Vector2 = actor-b.p
		var amount := (1.0-smoothstep(83,138,absf(delta.x)))*(1.0-smoothstep(30,65,absf(delta.y+38)))
		if amount > 0:
			if not _warmth:
				_warmth = GradientTexture2D.new()
				_warmth.gradient = Gradient.new()
				_warmth.gradient.offsets = PackedFloat32Array([0.,.44,.72,1.])
				_warmth.gradient.colors = PackedColorArray([Ivory,Color(Sun,.76),Color(Blush,.31),Color(Blush,0.)])
				_warmth.fill = GradientTexture2D.FILL_RADIAL
				_warmth.fill_from = Vector2(.5,.5)
				_warmth.fill_to = Vector2(1.,.5)
			_canvas.draw_texture_rect(_warmth,Rect2(actor-Vector2(26,30),Vector2(52,60)),false,Color(Color.WHITE,.66*amount))
	_flock.draw(canvas)
	_canvas = null


# Curved brush shapes, in joint space. A pair of numbers extends the line.
# Q and C take one and two control points respectively. Sample only once.
func _path(data: String) -> PackedVector2Array:
	if _paths.has(data):
		return _paths[data]
	var points := PackedVector2Array()
	var s := data.split(" ",false)
	var i := 0
	while i < s.size():
		var op := s[i]
		if op == "Q" or op == "C":
			var p := points[-1]
			var q := Vector2(float(s[i+1]),float(s[i+2]))
			var r := Vector2(float(s[i+3]),float(s[i+4]))
			i += 5
			var v := r
			if op == "C":
				v = Vector2(float(s[i]),float(s[i+1]))
				i += 2
			var n := clampi(2+int((p.distance_to(q)+q.distance_to(r)+r.distance_to(v))*.14),3,13)
			for j in range(1,n+1):
				var k := j/float(n)
				points.append(p.bezier_interpolate(q,r,v,k) if op == "C" else p.lerp(q,k).lerp(q.lerp(v,k),k))
		else:
			points.append(Vector2(float(s[i]),float(s[i+1])))
			i += 2
	_paths[data] = points
	return points


func _paint(c: Color) -> Color:
	return Color(c,c.a*_fade)


func _shape(c: Color, data: String, w := 0.0, edge := Ink):
	var p := _path(data)
	_canvas.draw_colored_polygon(p,_paint(c))
	if w > 0:
		if not _outlines.has(data):
			var outline := p.duplicate()
			outline.append(p[0])
			_outlines[data] = outline
		_canvas.draw_polyline(_outlines[data],_paint(edge),w,true)


func _pen(c: Color, data: String, w := 1.0):
	_canvas.draw_polyline(_path(data),_paint(c),w,true)


func _dot(c: Color, x: float, y: float, r: float):
	_canvas.draw_circle(Vector2(x,y),r,_paint(c),true,-1,true)


func _pose(frame: Transform2D, x := 0., y := 0., turn := 0., sx := 1., sy := 1.) -> Transform2D:
	var joint := frame*Transform2D(turn,Vector2(sx,sy),0.,Vector2(x,y))
	_canvas.draw_set_transform_matrix(joint)
	return joint


func _animal(b):
	var age: float = b.age
	var idle := sin(_time*3.4+b.i*1.8)
	var stride: float = b.stride
	var circle: bool = b.state == "circle"
	var brake: bool = b.state == "brake"
	var rush: bool = b.state == "charge"
	var sink: bool = b.state == "sink"
	var fly: bool = b.state == "glide"
	var dir: float = -b.d if circle else b.d
	var vanish := smoothstep(0.,.54,age) if sink else 0.0
	var air := 1.0 if sink else (smoothstep(0.,.28,age) if fly else 0.0)
	var step := 0.
	if b.state in ["deliver","charge","circle"]:
		step = smoothstep(0.,.09,age)
	elif brake or b.state=="dock":
		step = 1.-smoothstep(0.,.13,age)
	var scuff := 0.
	var brace := 0.
	if b.state == "paw":
		scuff = age/.43
		brace = .53*smoothstep(0.,.4,age)
	elif b.state == "ready":
		scuff = minf(age/.25,1.)
		brace = .53+.47*smoothstep(0.,.23,age)
	elif rush:
		brace = 1.-smoothstep(0.,.12,age)
	elif b.state=="deliver":
		brace = .65*(1.-smoothstep(0.,.13,age))
	var lift := sin(PI*scuff)
	var landing := sin(b.land*PI/.28)
	var press := sin(PI*smoothstep(0.,.27,age)) if brake or b.state=="dock" else 0.
	var jolt := sin(PI*clampf(b.ring/.17,0.,1.))
	var open: float = b.open
	var bob := idle*1.5 + step*4.4*cos(stride+.8) - step*2.5
	bob += brace*4.3 - lift*3.8 + press*6. + landing*7. - jolt*2.7
	bob += air*(sin(_time*4.1)*3.-2.)
	var lean := brace*.051 + step*.045*sin(stride+.3) - air*.026
	var thrust := -brace*6.+lift*3.+press*5.-landing*1.5
	var origin: Vector2 = b.p + Vector2(-78,60)*vanish
	_fade = (1.-vanish)*b.returning
	_world = Transform2D(0.,Vector2(dir,1),0.,origin)
	_back = _world*Transform2D(lean,Vector2(thrust,bob))
	_pose(_world)
	if not sink and not fly:
		_shadow(b,dir)
	_tail(b,step,air,brace)
	_leg(false,false,stride+.98,step,air,0.,press)
	_leg(true,false,stride+3.8,step,air,0.,press)
	_pose(_back)
	_body()
	_leg(false,true,stride,step,air,0.,press)
	_leg(true,true,stride+2.82,step,air,scuff,press)
	_mantle()
	_head(b,brace,rush,step,open,air,idle)
	_fan(b,open,air,landing)
	_bell(b,step,air,idle)
	_canvas.draw_set_transform(Vector2.ZERO)
	if b.hay:
		preload("res://light_bale.gd").draw(_canvas,origin+Vector2(-72,-116),0.,_fade)
	_fade = 1.


func _shadow(b,dir: float):
	var x: float = b.p.x
	for s in _canvas.w.level.FLOORS:
		if s.z != b.p.y or x<s.x or x>s.y:
			continue
		var left := maxf(s.x,x-101.)
		var right := minf(s.y,x+128.)
		_pose(_world,((left+right)*.5-x)*dir,.8,0.,(right-left)/228.)
		_shape(Color("29183463"),"-114 0 Q -6 -8 114 0 Q 90 7 -76 4")
		_shape(Color("1915289c"),"-82 0 Q -20 -4 74 0 Q 46 4 -74 2")
		break


func _tail(b,step: float,air: float,brace: float):
	var beat := sin(_time*5.7+b.i*3.6)
	var sweep := .21+.21*beat+brace*.37+step*.14+air*.22
	sweep = lerpf(sweep,-.40+.10*beat-.10*air,b.open)
	var tail := _pose(_back,-71,-48,sweep)
	_shape(Deep,"0 -5 C -20 -16 -18 -42 -48 -35 Q -31 -33 -27 -15 Q -18 5 0 5",2.)
	_pen(Moss,"-2 -4 C -18 -12 -20 -34 -39 -34",1.6)
	_pose(tail,-29,-30,.23*sin(_time*6.-.8+b.i*3.6)-step*.26)
	_shape(Fur,"2 2 Q -6 -11 -23 -8 Q -39 -6 -48 -14 Q -46 -5 -34 1 -41 1 Q -29 15 -8 6 Q -2 4 2 2",2.)
	_shape(Blue,"-33 2 Q -21 7 -5 2 Q -25 13 -33 2")
	_shape(Haze,"-44 -10 Q -32 -3 -18 -6 Q -9 -7 -4 -1 Q -32 3 -44 -10")
	_pen(Sun,"-44 -11 Q -34 -5 -20 -8",1.35)
	_pen(Moss,"-27 -6 Q -14 -8 -8 -4",1.3)
	_pen(Sand,"-8 -7 Q -12 -3 -8 6",3.3)
	_pen(Gold,"-8 -7 -10 -3",1.6)


# One stride corresponds to 44 PI pixels of real travel. Keep each foot at
# constant world X through the stance, then recover with the pastern curled.
func _leg(front: bool,near: bool,phase: float,step: float,air: float,scrape: float,press: float):
	var pivot := Vector2(42 if front else -58,-46 if front else -41)
	pivot.x += -5. if near else 5.
	var hip := _world.affine_inverse()*(_back*pivot)
	var x := pivot.x + (4. if front else -5.) + (-8. if near else 7.)
	var u := fposmod(phase,TAU)
	var recovery := maxf(0.,(u-2.08)/(TAU-2.08))
	var forward := lerpf(-26.,30.,smoothstep(.22,.94,recovery))
	var height := sin(PI*recovery)*19.
	if u<2.08:
		forward = 23.-22.*u
	x += step*forward + press*(17. if front else -12.)
	var paw := sin(scrape*PI)
	x += paw*(9.+17.*cos(scrape*PI))
	height = height*step + paw*(19.+6.*cos(scrape*PI))
	x -= air*(17. if front else 31.)
	height += air*(16.+(5. if near else -2.)+sin(_time*4.+phase*.12)*2.)
	var hock := Vector2(x,-height-6.)
	var knee := hip.lerp(hock,.62) + Vector2((-1. if front else 1.)*(7.+height*.25),-1.)
	var joint := (knee-hip).angle()-PI*.5
	var dark := Blue if near else Ink
	_pose(_world,hip.x,hip.y,joint,1. if front else -1.,knee.distance_to(hip)/25.)
	_shape(dark,"-11 -10 Q -24 0 -6 29 Q -4 32 7 29 C 6 19 20 7 13 -7 Q 6 -17 -11 -10",2.)
	if near:
		_shape(Deep,"-15 -3 Q -18 4 -10 15 Q -12 10 -4 11 Q 12 14 14 -3 Q -7 -15 -15 -3")
		_shape(Fur,"-16 1 Q -16 -12 -3 -12 Q 9 -12 14 -4 Q 3 -8 -9 3 Q -16 7 -10 13 Q -15 9 -16 1")
		_pen(Haze,"-15 4 Q -15 -8 -6 -10")
	_pose(_world,knee.x,knee.y,(hock-knee).angle()-PI*.5,1.,knee.distance_to(hock)/13.)
	_shape(dark,"-7 -1 Q -8 1 -5 9 -6 14 6 14 Q 5 6 8 -1",1.5)
	if near:
		_shape(Color("b49985"),"-6 0 Q 1 4 6 -1 5 7 Q 2 11 -5 8")
		_pen(Ivory,"-6 0 -5 6 -4 8",1.25)
	_pose(_world,x,-height-4.,.55*air+step*sin(recovery*PI*2.)*.6+paw*.4)
	_shape(Ink,"-6 -4 Q -1 -1 5 -5 Q 10 -2 10 3 Q 4 5 -8 4",1.5)
	if near:
		_shape(Color("514051"),"-6 -2 Q 1 0 5 -3 8 1 -6 2")
		_pen(Sand,"4 -2 6 1")
		_pen(Blue,"-6 1 1 1",1.4)


func _body():
	_shape(Deep,"-84 -31 C -93 -55 -75 -72 -48 -74 C -16 -76 -6 -84 26 -80 Q 64 -80 79 -46 C 76 -18 42 -11 30 -14 Q 9 -9 -34 -19 Q -74 -17 -84 -31",2.8)
	_shape(Blue,"-74 -43 Q -55 -28 -30 -33 Q 15 -37 26 -57 63 -31 Q 51 -9 30 -16 Q 0 -11 -29 -20 Q -58 -25 -74 -43")
	_shape(Color("465773"),"-34 -28 Q -18 -25 8 -29 Q -10 -23 12 -20 Q -20 -21 -34 -28")
	_shape(Fur,"-85 -44 C -86 -65 -56 -79 -29 -72 Q -34 -47 -63 -42 Q -78 -44 -82 -32")
	_pen(Haze,"-85 -42 Q -85 -62 -62 -69",2.5)
	_shape(Color("af9990"),"-35 -21 Q -24 -22 3 -18 0 -16 14 -15 Q -8 -11 -35 -21")
	_pen(Color("e0b8a0"),"-24 -20 -10 -17")
	# Two straps sink into the wool at different angles.
	_pen(Ink,"-22 -66 Q -21 -32 -8 -15",9.)
	_pen(Brass,"-22 -66 Q -21 -32 -8 -15",5.8)
	_pen(Sand,"-20 -49 Q -18 -28 -10 -20",1.2)
	_pen(Gold,"-15 -25 -9 -28",1.9)
	_pen(Umber,"13 -61 Q 26 -38 20 -14",8.)


func _mantle():
	_pose(_back)
	_shape(Blue,"13 -63 Q 32 -86 59 -67 Q 85 -64 84 -36 Q 85 -16 67 -14 71 -19 Q 58 -10 42 -13 49 -17 Q 32 -18 25 -22 29 -23 Q 19 -26 14 -38 18 -37 Q 6 -51 13 -63",1.8)
	_shape(Fur,"13 -62 Q 31 -85 63 -64 Q 51 -41 32 -38 35 -41 Q 17 -42 13 -62")
	_shape(Color("578385"),"16 -57 Q 26 -49 43 -57 Q 34 -39 20 -44 24 -45 Q 18 -49 16 -57")
	_shape(Color("9a7370"),"65 -46 Q 71 -38 79 -34 Q 80 -20 68 -17 72 -21 Q 60 -15 54 -15 Q 63 -20 65 -46")
	_pen(Sand,"71 -25 Q 68 -19 62 -18",1.4)
	_pen(Haze,"17 -46 Q 23 -36 34 -36",1.3)
	_pen(Haze,"23 -36 29 -33")
	_pen(Haze,"33 -32 36 -32")


func _head(b,brace: float,rush: bool,step: float,open: float,air: float,idle: float):
	var age: float = b.age
	var graze := 0.
	if b.state == "graze":
		graze = smoothstep(.18,.74,cos(_time*2.1+b.i*2.2))
	var hot := 1. if rush else brace
	if b.state == "brake":
		hot = 1.-smoothstep(0.,.26,age)
	var kick := sin(PI*clampf(b.ring/.2,0.,1.))
	var turn := .02 + graze*.27 - open*.34 - kick*.14 - air*.11 + hot*.09 + idle*.045
	var head := _pose(_back,82.+hot*2.-kick*3.,-47.+graze*7.-open*5.+step*2.*sin(b.stride-.3),turn)
	# Fleecy mane, plume and the shadow thrown by the far ear.
	_shape(Blue,"-5 -21 Q -2 -32 -13 -40 Q 5 -40 6 -26",1.8)
	_shape(Color("b8847c"),"-27 -16 Q -11 -38 10 -22 Q 19 -16 18 -1 Q 10 28 -29 22 -24 18 Q -37 18 -43 8 -37 8 Q -50 4 -49 -7 -42 -5 Q -48 -9 -47 -15 -31 -12",2.)
	_shape(Blush,"-41 -15 Q -19 -31 -1 -24 Q 15 -19 15 -6 Q 1 16 -32 15 -25 12 Q -38 12 -43 5 -36 5 Q -46 0 -47 -5 -36 -3")
	_shape(Ivory,"-36 -14 Q -10 -33 6 -23 Q 17 -11 8 -3 Q -15 -6 -31 4 -27 0 Q -37 1 -44 -5 -31 -5")
	_pen(Gold,"-42 -11 Q -29 -18 -22 -17",1.7)
	_pen(Sun,"-35 9 -25 10")
	_pen(Sun,"-26 12 -21 12")
	_shape(Deep,"-17 -11 Q 2 -39 21 -12 C 25 0 33 -1 33 10 Q 28 29 4 26 Q -22 25 -25 9 -20 11 Q -23 4 -22 -3",2.3)
	_shape(Blue,"-18 1 Q -2 12 12 2 Q 22 16 11 23 Q -7 29 -21 11 -14 14")
	_shape(Fur,"-18 -9 Q -6 -25 11 -19 Q 21 -16 19 -3 Q 7 -8 3 4 Q -14 6 -18 -9")
	_shape(Haze,"6 -18 Q 15 -18 21 -8 18 0 Q 15 -10 6 -18")
	_ear(b,head,hot,open)
	_pose(head)
	# Band of pale wheat sweeping above the eye.
	_shape(Color("bc7864"),"15 -15 Q 10 -27 -3 -26 Q -11 -27 -18 -31 -15 -27 Q -21 -29 -27 -34 Q -26 -24 -14 -20 Q -1 -17 3 -9 Q 6 -18 15 -15",1.75)
	_shape(Color("ffca86"),"12 -18 Q 7 -25 -3 -24 Q -12 -26 -16 -29 -13 -24 -23 -29 Q -17 -22 -3 -21 Q 1 -20 5 -14 Q 6 -18 12 -18")
	_pen(Ivory,"10 -21 Q 5 -24 -3 -25",1.8)
	_pen(Sun,"-6 -23 -14 -25")
	_shape(Ivory,"-8 -3 Q -11 8 -18 7 Q -12 13 -7 10 -12 13 Q 1 18 11 5 7 -2")
	_shape(Blush,"-13 9 Q -4 11 -1 7 4 9 Q -1 14 -8 13 -5 10")
	_pen(Sand,"-13 5 -10 3",1.7)
	_pen(Sand,"-17 3 -14 2")
	# Rosy lower lip, pale blaze over a broad wet muzzle.
	_shape(Umber,"5 12 Q 18 7 31 13 Q 30 26 14 25 Q 7 24 5 12",1.5)
	_pen(Blush,"24 21 Q 19 24 15 22",1.5)
	_shape(Blush,"8 1 Q 17 -4 27 0 Q 35 1 35 12 Q 32 21 18 21 Q 5 21 5 14 Q 2 8 8 1",1.8)
	_shape(Ivory,"7 4 Q 15 -6 28 1 22 11 Q 16 17 8 14 Q 3 12 7 4")
	_shape(Soft,"21 2 Q 35 -4 37 7 Q 36 16 27 17 Q 15 16 17 8",1.5)
	_shape(Ink,"22 7 Q 32 5 29 10 Q 23 15 22 7")
	_pen(Haze,"20 7 Q 24 1 30 3",1.65)
	_dot(Ivory,22,5,1.)
	_pen(Blush,"32 14 29 15")
	_dot(Umber,11,11,.82)
	_dot(Umber,14,8,.72)
	_dot(Umber,15,13,.85)
	_horn(head,hot,open,b)
	# The eye stays on the rider as the horn rotates away.
	var blink := smoothstep(.026,.11,absf(fposmod(_time+b.i*.78,2.35)-1.65))
	if b.state == "deliver":
		blink = 1.-sin(PI*smoothstep(0.,.14,age))
	_pose(head,1.,-2.,hot*.38-.12*open,1.,(.12+.88*blink)*(1.-.27*hot))
	_shape(Ivory,"-7 0 C -7 -8 6 -9 7 -2 Q 9 6 1 7 Q -6 7 -7 0",1.9)
	var gaze := 2.5-hot-open*3.
	_dot(Color("ca7735"),gaze,-open,5.)
	_dot(Ink,gaze+.2,-.6-open,4.1)
	_dot(Ivory,gaze-1.8,-2.6-open,1.62)
	_dot(Sun,gaze+1.,1.-open,.77)
	_pen(Ink,"-10 -5 Q 2 -10 9 -4",2.45)


func _ear(b,head: Transform2D,hot: float,open: float):
	var twitch := pow(maxf(0.,cos(_time*4.+b.i)),15.)
	_pose(head,-12,-11,.24-.57*hot-.22*open+.23*twitch+.06*sin(_time*6.))
	_shape(Deep,"1 4 Q -19 11 -29 -11 Q -18 -7 -10 -8 Q -1 -7 1 4",2.)
	_shape(Blush,"-3 2 Q -16 6 -25 -8 Q -21 -5 -13 -4 Q -8 -4 -3 2")
	_shape(Umber,"-4 2 Q -11 3 -18 -3 Q -9 -1 -4 2")
	_pen(Moss,"-23 -8 Q -17 -7 -13 -8",1.4)
	if b.i % 2:
		_dot(Brass,-15,4,2.6)
		_dot(Sun,-15.5,3.5,1.25)


func _horn(head: Transform2D,hot: float,open: float,b):
	# Rolls backward around the brow. The ochre root remains visible.
	var fold := smoothstep(0.,.95,open)
	var fire := hot*(.75+.25*sin(_time*37.))
	var red := Color("ce3b39").lerp(Color("ff4532"),fire).lerp(Deep,fold)
	var light := Color("ff7c50").lerp(Color("ffc457"),fire).lerp(Haze,fold)
	var line := Color("552038").lerp(Ink,fold)
	var slip := 1.-.62*fold-.20*hot
	_pose(head,17,-11,-.24+.66*hot-1.88*fold,slip,1.-.33*fold)
	_shape(red,"0 -9 Q 11 -8 21 -21 Q 17 -10 14 -8 Q 28 -7 41 -19 Q 34 -1 19 5 Q 21 8 26 9 Q 16 15 1 10 Q -6 2 0 -9",2.5,line)
	_shape(line,"1 7 Q 27 0 35 -10 Q 31 -1 17 4 22 9 Q 13 12 1 9")
	_shape(light,"2 -8 Q 10 -7 18 -17 Q 12 -8 11 -5 Q 26 -4 38 -16 Q 25 1 2 0")
	_pen(Sun,"9 -5 Q 24 -3 37 -15",1.55)
	_pen(Ivory,"25 -7 31 -10",1.9)
	_pen(Umber,"9 -9 Q 5 -3 12 6",1.65)
	_pen(Gold,"11 -10 Q 8 -5 11 -1")
	_shape(Brass,"-1 -11 5 -10 Q 2 1 8 10 2 13 Q -7 2 -1 -11",1.6)
	_pen(Sun,"0 -9 Q -2 -6 0 0",1.6)
	_pen(Sand,"2 5 5 9",1.8)
	if hot > .42:
		var flare := fire*smoothstep(.42,.86,hot)
		_pen(Color(Ivory,flare),"15 -6 Q 31 -8 41 -19",3.)
		_pen(Color("ff7541",.32*flare),"10 -6 Q 29 -5 41 -19",7.)


func _fan(b,open: float,air: float,landing: float):
	var held: bool = not b.deck.disabled
	# Half-open feathers still arch over the shoulder. The instant the back
	# can support weight both tips are fully extended, including the leading one.
	var fan := 1. if held else smoothstep(0.,.65,open)
	var breakaway := 0.
	if b.state=="sink":
		breakaway = 1.-smoothstep(0.,.38,b.age)
		fan = breakaway*.9
	var pin := _world.affine_inverse()*(_back*Vector2(-3,-57))
	var breath := sin(_time*5.)
	var depth := 1.7*breath + air*(4.*sin(_time*6.))
	var tide := smoothstep(.125,.54,b.ring) if held else 0.
	var flare := sin(PI*tide)
	var lag := (1.-smoothstep(.13,.37,b.ring))*fan
	var lift := lerpf(-80.+pin.y+57.,-100.,fan)
	var back := Color("18515c").lerp(Color("188c88"),fan)
	var mid := Color("3f8383").lerp(Color("4dcbad"),fan)
	var light := Haze.lerp(Color("9eebc1"),fan)
	var edge := Gold if held else Color("537880")
	var width := pin.y-lift
	for side in [1,-1]:
		var reach := lerpf(38. if side==1 else 86.,126.-pin.x*side,fan)
		var sag: float = (1.-fan)*(14. if side==1 else 30.+depth)
		var shear := Vector2(reach/122.*side,sag/122.)
		# The leading primaries arch over the brow. Only their free ends
		# are shortened, always below the contact line.
		var span := Transform2D(shear,Vector2(0,width/40.),pin)
		if side==1:
			var arch := 10.*fan
			span.y.y -= arch/40.
			span.origin.y -= arch
		_pose(_world*span)
		_shape(Blue,"0 -40 122 -40 Q 116 -25 99 -22 104 -21 Q 92 -10 74 -10 79 -8 Q 55 6 29 4 30 6 Q 10 5 -1 -1",2.4)
		_shape(back,"-2 -38 117 -38 Q 97 -20 85 -19 95 -20 Q 76 -10 55 -10 62 -8 Q 39 -1 15 -3 18 0 Q 7 0 0 -2")
		_shape(mid,"-1 -39 111 -38 C 78 -32 51 -11 15 -9 19 -6 Q 10 -6 0 -11")
		_shape(light,"0 -38 103 -38 Q 62 -33 25 -21 34 -27 Q 21 -21 0 -21")
		# The underwing opens last and fans down on the updraft.
		_pose(_world*span,13.,-17.,(depth*air+landing*3.)*.011-.10*lag,1.-lag*.43,1.-lag*.3)
		_shape(Blue,"0 -8 Q 40 -11 77 -5 Q 68 1 43 0 57 3 Q 40 9 23 7 30 10 Q 9 15 0 10",1.5)
		_shape(mid,"16 -6 Q 51 -6 71 -5 Q 49 -1 16 -6")
		_shape(back,"3 -4 Q 23 1 48 4 Q 20 9 3 -4")
		_pen(light,"34 -4 63 -4",1.3)
		_pen(mid,"23 3 39 4",1.3)
		_pose(_world*span)
		_shape(back,"2 -15 Q 22 -20 42 -26 Q 29 -14 9 -11")
		_shape(Deep,"3 -19 Q 26 -31 62 -30 Q 29 -25 5 -13")
		_pen(light,"17 -17 Q 32 -22 41 -25",1.6)
		_pen(light,"37 -22 Q 62 -32 87 -34")
		_pen(mid,"81 -17 Q 99 -19 107 -28",1.6)
		_pen(light,"99 -25 106 -29",1.4)
		_shape(Haze,"4 -35 Q 13 -36 34 -33 Q 20 -30 5 -21")
		_shape(Blue,"-2 -38 120 -39 Q 111 -34 79 -32 Q 42 -28 0 -30")
		_shape(edge,"-2 -40 122 -40 C 121 -32 93 -39 74 -34 Q 51 -31 0 -35")
		_pen(Sun if held else Haze,"0 -40 122 -40",1.9)
		_pen(Brass,"90 -39 88 -35",1.6)
		_pen(Sun,"90 -39 89 -36")
		_pen(Umber,"110 -39 Q 111 -35 106 -32",2.)
		_pen(Gold,"112 -39 Q 113 -35 108 -32",1.8)
		_pen(Sun,"117 -39 115 -37",2.5)
		if held:
			_pen(Color(Surf,.53+flare*.47),"11 -31 Q 51 -30 99 -34",1.8)
			if flare>.001:
				var x := 12.+99.*tide
				var y := -20.-16.*tide
				_pose(_world*span,x,y,-.24,flare,1.)
				_shape(Color(Surf,flare*.42),"-36 0 Q -2 -11 13 0 Q 1 7 -36 0")
				_shape(Color(Surf,flare),"-38 0 Q -11 -5 12 0 Q -1 3 -38 0")
				_pen(Color(Ivory,flare),"-7 -1 8 0",1.8)
				_pose(_world*span)
			_pen(Color(Ivory,landing*.7),"0 -39 122 -39",4.)
	# Root of the primary feathers, covering the split and harness.
	_pose(_world,pin.x,pin.y-1.,0.,1.,(width-1.)/40.)
	_shape(Deep,"-25 -39 28 -39 Q 18 -33 17 -24 Q 9 -6 0 1 Q -20 -10 -25 -39",1.8)
	_shape(mid,"-21 -38 24 -38 Q 7 -30 0 -8 Q -14 -19 -21 -38")
	_shape(Blue,"-12 -37 13 -37 0 -11")
	_pen(edge,"-24 -37 27 -37",4.)
	_pen(Sun if held else Haze,"-26 -39 28 -39",2.)
	_pen(Brass,"-13 -38 Q -12 -27 -6 -20",2.)
	_pen(Gold,"-15 -38 Q -14 -27 -8 -20",1.4)
	_pose(_world,pin.x,pin.y-4.)
	_dot(Umber,0.,0.,12.)
	_dot(Color("c88653"),0.,-1.,10.)
	_dot(Blue,0.,0.,8.)
	_dot(Fur,0.,0.,6.)
	_dot(Haze.lerp(Surf,flare) if held else Umber,0.,0.,3.9)
	_dot(Sun,-1.2,-1.6,1.2)
	_pen(Sand,"-9 -4 Q -6 -12 2 -10",1.5)


func _bell(b,step: float,air: float,idle: float):
	_pose(_back)
	_pen(Ink,"18 -69 Q 40 -64 44 -33",12.)
	_pen(Brass,"18 -69 Q 40 -64 44 -33",8.)
	_pen(Sand,"16 -70 Q 33 -66 38 -51",1.72)
	_pen(Gold,"30 -53 40 -58",3.2)
	_pen(Umber,"31 -52 41 -57",1.4)
	_pen(Gold,"34 -46 43 -50",1.8)
	_dot(Ink,42,-43,7.3)
	_dot(Gold,42,-43,5.5)
	_dot(Blue,42,-43,3.3)
	var tone := exp(-b.ring*5.)
	var swing := .067*idle+.10+sin(b.ring*31.)*tone*.65+step*sin(b.stride-.83)*.3+air*.29
	var bell := _pose(_back,42,-43,swing)
	var pulse := tone if b.state=="deliver" else tone*.4
	_dot(Color(Gold,.08*pulse),0,11,26)
	_dot(Color(Sun,.17*pulse),0,11,19)
	_pose(bell,0.,19.,-.7*swing+.22*idle)
	_pen(Umber,"0 0 0 8",3.)
	_shape(Gold,"0 2 5 7 0 13 -5 7",1.6)
	_pen(Ivory,"-3 7 0 4",1.6)
	_pose(bell)
	_shape(Brass,"-15 21 Q -11 16 -10 9 Q -9 2 0 2 Q 9 2 10 9 Q 11 16 15 21 Q 9 26 -15 21",2.4)
	_shape(Gold,"-14 20 Q -10 16 -9 9 Q -8 2 -1 3 Q 4 3 4 10 Q 4 17 9 20")
	_shape(Deep,"-11 10 Q 0 7 10 10 12 16 Q 3 14 -12 16")
	_pen(Ivory,"-12 16 Q -4 14 10 15",1.3)
	_pen(Sun,"-10 10 Q -4 8 9 9")
	_pen(Sun,"-14 20 Q -4 17 13 20",1.65)
	_pen(Ivory,"-8 8 Q -7 4 -1 4",2.)
	_pen(Ivory,"-8 17 -9 19",2.)
	_pen(Umber,"-13 21 Q 0 19 14 21")
	_dot(Gold,-7,13,1.5)
	_dot(Gold,6,12,1.5)
	_shape(Sun,"0 9 3 12 0 15 -3 12")
	if pulse > .04:
		_pen(Color(Ivory,pulse),"-13 19 Q -5 16 12 19",3.)
		_dot(Color(Ivory,pulse),0,12,3.)
		for i in range(2):
			var ray: float = 17.+b.ring*50.+7.*i
			_canvas.draw_arc(Vector2(0,10),ray,-.72,.74,9,_paint(Color(Sun,pulse*.75)),2.1,true)
			_canvas.draw_arc(Vector2(0,10),ray,PI-.72,PI+.74,9,_paint(Color(Sun,pulse*.75)),2.1,true)
