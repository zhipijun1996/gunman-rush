extends "res://rooms/plains/p06/visual/paint.gd"
## Gold grass grows between the shoulder plates. The light mesh turns on
## its real spindle and the trailing growth follows the ambient wind field.
enum Layer { REAR, ROTOR, FACE }
const INK := Color("171936")
const LEAF := Color("194957")
const COPPER := Color("b96844")
const SUN := Color("ffc46e")
const MILK := Color("fff4bf")
const WAVE := Color("77ead2")
const CORAL := Color("ff836c")
var layer: Layer
var pose: Dictionary
var age: float
var wind: float
var force: float
var rest: float
var wake: float
var player: Vector2
var recovery: float
var unfurl: float
var storm: float
var deck := Rect2()

func _draw() -> void:
	if pose.is_empty(): return
	match layer:
		Layer.REAR:
			_feet()
			_sheaf()
			if pose.phase >= 2 and unfurl > .34:
				var hub := PlainsBossViewPose.windmill_origin(pose)
				var pin := PlainsBossViewPose.windmill_support(pose)*Vector2(0,-64)
				var end := pin.lerp(hub,smoothstep(.34,.46,unfurl))
				l(pin,end,INK,6.)
				l(pin,end,COPPER,3.8)
				l(pin+Vector2.LEFT,end+Vector2.LEFT,MILK,1.)
				dot(end,5.,INK)
				dot(end,3.,SUN)
		Layer.ROTOR: _wheel()
		Layer.FACE:
			_mask()
			_chime()

func _feet() -> void:
	for foot: Vector2 in pose.feet:
		var clearance := deck.position.y-foot.y
		if clearance < -2 or clearance > 68: continue
		var w := minf(20.,minf(foot.x-deck.position.x,deck.end.x-foot.x))
		if w < 1: continue
		oval(Vector2(foot.x,deck.position.y),w,2,Color(INK,.75*(1.-clearance/70.)))

func _sheaf() -> void:
	var yaw := float(pose.turn_yaw)
	var body: Transform2D = pose.body_transform
	var side := -float(pose.direction)*yaw
	var top := body*Vector2(-36.*absf(yaw),-38)
	var bow := force*32.+storm*9.
	for i in 4:
		var start := top+Vector2(side*(7*i-10),i*2)
		var sway := sin(age*3.2-.61*i)*3.-wind*9.
		var tip := start+Vector2((32.+16.*i+bow)*side+sway,-61.+9.*i+sway*.62+27.*rest)
		var neck := start.lerp(tip,.56)+Vector2(-9.*side,-10.-5.*wind)
		var b := neck.lerp(tip,.59)+Vector2(0,-8)
		var stem := PackedVector2Array()
		for k in 9: stem.append(start.bezier_interpolate(neck,b,tip,k/8.))
		line(stem,LEAF,2.)
		line(stem,SUN,.83)
		# Only the light awns move at the end of each shaft.
		var last := stem[4]
		for k in range(4,8):
			var n := -1. if k%2 else 1.
			var a := stem[k]
			var axis := a.direction_to(stem[k+1])
			var end := a + axis*12. + axis.orthogonal()*n*(6.-(k-4)*.58)
			slash(last,end,4.,Color("9c534e"),n)
			slash(last,end-Vector2(0,1),3.1,CORAL.lerp(SUN,(k-4)*.225),n)
			l(a,end+axis*5.,MILK,.89)
			last = a
		beam(last,tip+last.direction_to(tip)*11,2.2,MILK)
	# A long split pennant. Its two ends trail the heavy mantle by different
	# amounts. It carries the colours of the oat field rather than attack red.
	for i in 2:
		var fly := top+Vector2(side*(134.+bow+i*12.)-wind*23.,-10.+i*27.+sin(age*3.-i)*11.+rest*34.)
		var a := top+Vector2(side*50.,-43.+i*9.)
		var b := fly+Vector2(-side*37.,-41.+wind*27.)
		var across := smoothstep(.02,.42,absf(side))
		if across < .02: continue
		var root := top
		var old := Vector2.ZERO
		var shade := LEAF if i else Color("a04548")
		var light := WAVE if i else CORAL
		var ink := Color(shade,across)
		for j in 14:
			var t := (j+1.)/14.
			var at := top.bezier_interpolate(a,b,fly,t)
			at.y += t*sin(age*5.-t*9.+i*.8)*10.
			var axis := root.direction_to(at)
			var radius := sin(PI*t)*4.+sin(PI*t*2.)*1.8
			var u := axis.orthogonal()*maxf(.18,radius)
			var lit := Color(shade.lerp(light,.44+.36*sin(t*8.-age*3.)),across)
			var dark := Color(shade.lerp(lit,.66),across)
			draw_polygon([root+old,at+u,at-u],[ink,lit,dark])
			if j>0:
				draw_polygon([root+old,at-u,root-old],[ink,dark,Color(shade.lerp(ink,.66),across)])
			l(root+old,at+u,Color(SUN,across),.88)
			ink = lit
			root = at
			old = u

func _eye(at: Vector2, angle: float, size: float, gaze: Vector2) -> void:
	var blink := pow(maxf(0.,cos(age*1.93+1.05)),124.) if not wake else 0.
	var wide := (1.-blink)*(1.-rest)
	var hue := Color("ff8930").lerp(CORAL,storm).lerp(WAVE,recovery)
	var axis := Vector2.from_angle(angle)
	var n := axis.orthogonal()
	var a := at-axis*12.*size
	var b := at+axis*11.*size
	slash(a,b,5.6*size,INK,1.)
	l(a+n*1.2,b+n*1.2,Color(INK,.64),1.6)
	if wide < .07: return
	var iris := at+gaze*1.55
	glow(iris,16.,hue,wide*(.29+.32*wake))
	slash(a+axis*2,b-axis*2,3.3*wide*size,hue,.5)
	dot(iris,2.6*wide*size,SUN)
	l(iris-n*1.9*wide,iris+n*2.4*wide,Color("451728"),2.2*size)
	dot(iris+n,1.*size,MILK)

func _mask() -> void:
	var head: Transform2D = pose.head_transform
	var front := float(pose.get("view_front_head",0.))>.5
	if front:
		head.x = head.x.normalized()
	var gaze := (head.affine_inverse()*player).normalized()
	draw_set_transform_matrix(head)
	if front:
		for side in [-1.,1.]:
			_eye(Vector2(side*10,-10),-.54*side,.65,gaze)
	else:
		_eye(Vector2(44,-6),.19,1.,gaze)
		# A stamped reed travels with the hard cheek plate, under the sightline.
		var a := Vector2(23,-1)
		for i in 3:
			var tip := a+Vector2(-8,6)
			beam(a,tip,1.65,COPPER)
			l(a,tip,MILK,.8)
			a += Vector2(4,2)
	reset()

func _chime() -> void:
	var core: Vector2 = pose.core_transform.origin
	var frost := MILK.lerp(WAVE,recovery)
	var alive := 1.-rest
	glow(core,31,frost,(.15+.21*wake)*alive)
	if alive <= .05: return
	var active := sin(age*2.3)*.11
	dot(core,6.1*alive,Color("df7238").lerp(WAVE,recovery))
	dot(core,4.5*alive,SUN.lerp(WAVE,recovery))
	dot(core-Vector2(1,1),2.8*alive,MILK)
	var delta := float(pose.bell_swing)+active
	for i in 5:
		var axis := Vector2.from_angle(TAU*i/5.+delta)
		var n := axis.orthogonal()
		p([core+axis*5.,core+axis*8.+n*1.7,core+axis*13.,core+axis*8.-n*1.7],Color(frost,alive*.93))
	if wake > 0. and wake < 1.:
		for i in 2:
			var beat := fposmod(wake*2.+i*.5,1.)
			ring(core,12.+beat*25.,Color(SUN,(1.-beat)*.84),2.)
	if recovery > 0.:
		for i in 5:
			var a := TAU*i/5.+delta
			draw_arc(core,17.+recovery*4.,a,a+.62,7,Color(WAVE,recovery),1.6,true)

# A miniature five-leaf version of the linen mill outside. Each brass batten
# extends first, then the sail tensions against it from the inner corner.
func _wheel() -> void:
	if unfurl < .46: return
	var hub := Vector2.ZERO
	var sun := SUN.lerp(CORAL,storm)
	var rim := LEAF.lerp(Color("664157"),storm)
	var silk := Color("ffeeb7").lerp(Color("ffcc89"),storm)
	for i in 5:
		var t := smoothstep(.46+i*.044,.66+i*.044,unfurl)*(1.-rest)
		if t < .01: continue
		draw_set_transform(hub,i*TAU/5.)
		var inner := Vector2(8,0)
		var tip := inner.lerp(Vector2(62,-5),t)
		l(inner,tip,INK,4.2)
		l(inner,tip,sun,2.1)
		dot(tip,2.4,INK)
		dot(tip,1.4,MILK)
		if t <= .18: continue
		var spread := smoothstep(.18,1.,t)
		if spread < .035: continue
		var base := inner.lerp(tip,.19)
		var tail := tip+Vector2(-9,27)*spread
		var corner := base+Vector2(1,5)*spread
		var bulge := Vector2(3.,4.)*spread
		l(inner,tail,INK,2.9)
		l(inner,tail,SUN,1.25)
		var top := base
		var hem := corner
		var tone := COPPER
		for j in 6:
			var q := (j+1.)/6.
			var bend := sin(PI*q)
			var head := base.lerp(tip,q)
			var foot := corner.lerp(tail,q)+bulge*bend
			var glint := silk.lerp(MILK,bend).lerp(sun,absf(q-.67)*.72)
			var low := rim if j==5 else tone.lerp(COPPER,.59)
			var tint := rim if j==5 else glint
			draw_polygon([top,head,foot,hem],[tone,tint,low,tone.lerp(COPPER,.45)])
			l(hem,foot,INK,1.7)
			l(hem+Vector2.UP,foot+Vector2.UP,sun,.91)
			if j==1 or j==4:
				l(head,foot,COPPER,1.)
				l(head-Vector2.RIGHT,foot-Vector2.RIGHT,MILK,.8)
			hem = foot
			top = head
			tone = tint
		l(tip,tail,INK,3.2)
		l(tip,tail,WAVE.lerp(sun,storm),1.5)
		dot(tail,1.9,COPPER)
		if spread>.5:
			var crest := base.lerp(tip,.72)+Vector2(-1,8)*spread
			slash(crest-Vector2(10,2),crest+Vector2(6,1),2.4*spread,COPPER,-1.)
			l(crest-Vector2(10,2),crest+Vector2(6,1),MILK,.8)
	reset()
	dot(hub,13,INK)
	ring(hub,11.2,sun,2.)
	for i in 5: dot(Vector2.from_angle(i*TAU/5.)*9.,1.3,MILK)
	dot(hub,7,COPPER)
	dot(hub,5,sun.lerp(WAVE,force))
	dot(hub-Vector2(1,1),3,MILK)
	if force>0.: glow(hub,26,WAVE,force*.57)
	if rest>0.: dot(hub,13,Color(LEAF,rest*.83))
