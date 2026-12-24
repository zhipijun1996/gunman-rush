extends "res://rooms/plains/p06/visual/paint.gd"
## The drive owns the phase, including any interruption. The canvas stretches
## between the mast bindings and a clew laced back to the inner ring.
const Loom = preload("res://rooms/plains/dawn/props/mill.png")
const Wind = preload("res://rooms/plains/p06/visual/wind.gd")
var drive: WorldOrbitDrive
var session: OrdinaryRoomSession
var shadows: Texture2D

func _draw() -> void:
	var c := drive.position
	var radius := drive.radius
	var zero := Vector2.ZERO
	var spin := (drive.carriers[0].position-c).angle()
	place(c.x,c.y,spin)
	for d in [radius-31,radius]:
		draw_arc(zero,d,0,TAU,160,Color("43405bdc"),5.4,true)
		draw_arc(zero,d,0,TAU,160,Color("815963d0"),3.6,true)
		draw_arc(zero,d-1.65,0,TAU,160,Color("dbad80ce"),1.2,true)
	for i in 32:
		var u := Vector2.from_angle(i*PI/16.)
		var flash := .5+.5*cos(spin+i*PI/16.+2.18)
		var foot := u*(radius-31)
		var cap := u*radius
		l(foot,cap,"674c55",3.2)
		l(foot,cap,mix("926963","f1bb7e",flash),1.35)
		dot(foot,3.4,"6b4751")
		dot(foot,1.75,mix("aa7162","ffdd94",flash))
		if i%4==0: continue
		dot(cap,3.7,"694653")
		dot(cap,1.78,mix("ac7063","ffd08c",flash))
		if flash>.79:
			var edge := u.orthogonal()
			slash(cap-2*u-edge*8,cap-2*u+edge*8,.82,fade("ffe097",flash),.26)
	reset()
	for i in drive.carriers.size():
		var pin := drive.carriers[i].position
		var angle := (pin-c).angle()
		place(c.x,c.y,angle,radius/216.)
		var end := Vector2(216,0)
		l(zero,end,"584456",7.2)
		var exposed := .5+.5*cos(angle+2.08)
		l(zero,end,mix("865668","c88c62",exposed),4.6)
		l(Vector2(0,-2),Vector2(216,-2),mix("a57362","ffcf8d",exposed),1.35)
		# A tapered socket joins both bolt rings to each long spoke.
		p([Vector2(29,-7),Vector2(49,-4),Vector2(49,4),Vector2(29,7)],"434052")
		l(Vector2(30,-6),Vector2(46,-3),"e49965",1.5)
		l(Vector2(30,6),Vector2(46,3),"a77561",1.4)
		dot(Vector2(41,0),2.1,"df9154")
		l(Vector2(179,0),Vector2(193,0),"614453",9)
		for x in [180,191]:
			l(Vector2(x,-4),Vector2(x,4),"d49661",1.32)
		if i%2==0:
			var gust := Wind.field(pin.x,pin.y,drive.motion_clock)
			_canvas(gust,clampf((630.-pin.y)/312.,0,1))
		else:
			for x in [49,172]:
				box(x,-4.5,7,9,"714750")
				box(x+1,-4,1.5,8,"ffd68b")
		reset()
	place(c.x,c.y,spin)
	dot(zero,36,"563f50")
	dot(zero,34,"a56952")
	ring(zero,32,"ffc97e",1.8)
	dot(zero,30,"36535a")
	for j in 8:
		var n := Vector2.from_angle(j*PI/4)
		var q := n*30
		dot(q,3.45,"543948")
		dot(q,2.1,"d28d56")
		dot(q+Vector2(-.58,-.85).rotated(-spin),.89,"ffdc9a")
	wheel(zero,25)
	reset()
	draw_arc(c,34,-2.72,-1.1,26,Color("ffe39d"),1.8,true)
	draw_arc(c,27,.47,2.46,22,Color("68aa926f"),2.2,true)
	draw_arc(c,21,-2.89,-1.81,14,Color("ffebac"),.98,true)
	glow(c-Vector2(13,21),39,"ffbc62",.42)
	for board in drive.carriers: _shade(board.position,board.platform_size)
	for board in drive.carriers: _deck(board.position,board.platform_size)
	var receipts: Dictionary = session.state.value.receipts
	if not receipts.has("wr_P16_primary"):
		var a := FixedWorldProvider.point(session.active_document.sites.wr_P16_primary.at)
		glow(a,66,"ffe78c",.66+.13*sin(drive.motion_clock*2.6))
	if not receipts.has("income:coin20_P16"):
		var q := FixedWorldProvider.point(session.active_document.entities.coin20_P16.properties.position)
		glow(q,90,"ffdc95",.56)

func _canvas(gust: float,lit: float) -> void:
	# Recut the P06 sail into wider gores. Fixed corners constrain the
	# curved free edge as it bends under a passing gust.
	var a: Vector2
	var b: Vector2
	var left: Vector2
	var right: Vector2
	var hem := PackedVector2Array()
	var belly := PackedVector2Array()
	var tint := Color("b493add7").lerp(Color("fff6d1ea"),lit)
	for j in 13:
		var u := j/12.
		var foot := Vector2(41.+141*u,5)
		var peak := foot+Vector2(-4.-21*u,12+78*u+(12*gust+7)*sin(PI*u))
		var top := Vector2(994.-52*u,355.-313*u)/Loom.get_size()
		var bottom := Vector2(1003.+73*u,355.-313*u)/Loom.get_size()
		if j:
			var edge := tint*Color("d5adbcff")
			draw_polygon([a,foot,peak,b],[edge,edge,tint,tint],[left,top,bottom,right],Loom)
		hem.append(peak)
		belly.append(foot.lerp(peak,.29))
		if j%3==0:
			box(foot.x-3,-5,6,13,"8d5144")
			box(foot.x-2,-4.6,1.4,12,"ffd686")
			box(foot.x+.6,-4.6,1,12,"e9a760")
			slash(foot,foot.lerp(peak,.56)+Vector2(-10,0),2.7,"913f4742",-1.7)
			slash(foot+Vector2(1,0),foot.lerp(peak,.56)+Vector2(-8,0),1.6,"ffefad7a",-1.6)
		a = foot
		b = peak
		left = top
		right = bottom
	var tack := hem[0]
	line([Vector2(31,11),tack,Vector2(48,4)],"764056",3.)
	l(Vector2(31,11),tack,"e9a261",1.3)
	dot(tack,2.55,"a75b47")
	dot(tack,1.26,"ffdd93")
	line(hem,"a56358",1.7)
	line(hem,"ffe1a2",.82)
	line(belly,"ffefb049",1.2)
	line([a,a+Vector2(-7,47),b],"b07559",2)
	for point in [Vector2(136,125), Vector2(130,130)]:
		l(b,point,"693e50",1.95)
		l(b,point,"fcc381",.7)
	slash(b,b-Vector2(18,29),2.8,"843c4c65",2.1)
	slash(b,b-Vector2(36,33),1.26,"ffe7a1bc",1.2)
	dot(b,3.1,"945447")
	dot(b,1.45,"ffd185")

func _shade(pin: Vector2,size: Vector2) -> void:
	var w := Vector2(size.x*.5+3,0)
	var d := Vector2((pin.x-825)*.071,64)
	draw_polygon([pin-w,pin+w,pin+w+d,pin-w+d],[Color("24183874")],
			[Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN],shadows)

func _deck(pin: Vector2,size: Vector2) -> void:
	var a := pin-size*.5
	var w := size.x
	var h := size.y
	box(a.x,a.y,w,h,DEEP)
	box(a.x+2,a.y+2,w-4,h-4,"23515f")
	sprite("crest",Rect2(39,880,1458,58),Rect2(a,Vector2(w,h*.69)))
	l(a+Vector2(2,1),a+Vector2(w-2,1),LIGHT,1.65)
	for side in [-1,1]:
		var q := pin+Vector2(side*(w*.5-5),0)
		dot(q,4.5,DEEP)
		dot(q,3,GOLD)
		dot(q-Vector2(0,1),1.54,LIGHT)
		p([q,pin+Vector2(25*side,10),pin+Vector2(0,12),pin+Vector2(0,3)],"183947")
		line([q,pin+Vector2(25*side,10),pin+Vector2(0,12)],DEEP,3.5)
		for i in [10,16,22]:
			l(pin+Vector2(i*side,6),pin+Vector2((i+3)*side,9),"739477",1.2)
		l(q,pin+Vector2(25*side,10),"da8648",1.15)
	var axle := pin+Vector2(0,4)
	dot(axle,8.4,DEEP)
	wheel(axle,7.9)
	draw_texture_rect(halo,Rect2(pin-Vector2(59,13),Vector2(118,16)),false,Color("fff39468"))
