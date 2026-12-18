extends RefCounted

# Small cut-paper pieces, painted at room scale. Bake once per room and
# articulate at the nape, shoulder and rump in the beast's redraw.
const BREAST := Rect2(0,0,40,30)
const MASK := Rect2(40,0,44,30)
const WING := Rect2(84,0,44,30)
const FORK := Rect2(0,30,32,24)
const SISKIN := Rect2(32,30,36,24)
const PINION := Rect2(68,30,32,24)
const PLUME := Rect2(100,30,20,12)
const HUSK := Rect2(100,42,12,10)
const PAINT := """
<svg xmlns="http://www.w3.org/2000/svg" width="128" height="54">
<defs>
 <linearGradient id="ruby" x1="0%" y1="0%" x2="30%" y2="100%">
  <stop stop-color="#fff2b0"/><stop offset=".17" stop-color="#ffab59"/>
  <stop offset=".4" stop-color="#ff452d"/><stop offset=".72" stop-color="#ef2932"/>
  <stop offset="1" stop-color="#a61f38"/>
 </linearGradient>
 <linearGradient id="sun" x1="0%" y1="0%" x2="100%" y2="60%">
  <stop stop-color="#ffeac2"/><stop offset=".42" stop-color="#ff7047"/>
  <stop offset="1" stop-color="#df1d32"/>
 </linearGradient>
 <linearGradient id="dusk" x1="5%" y1="35%" x2="75%" y2="100%">
  <stop stop-color="#753753"/><stop offset=".5" stop-color="#482840"/>
  <stop offset="1" stop-color="#191b34"/>
 </linearGradient>
</defs>
<g transform="translate(20 15)">
 <path d="M-17 -2 Q-11 -12 1 -10 L14 -8 Q20 5 8 11 Q0 15 -10 8 L-15 8 L-13 5Z" fill="url(#ruby)" stroke="#341b33" stroke-width="2.2"/>
 <path d="M-13 2 Q-5 6 5 -1 L13 0 L10 6 L8 5 Q6 10 -1 10 L1 8 Q-7 10 -13 2" fill="#c22733"/>
 <path d="M1 3 Q9 2 13 -3 Q15 5 6 9 L8 6 L4 7 L6 5Z" fill="#ff7847"/>
 <path d="M8 4 Q11 3 14 -1 L12 4 L10 4 L8 6" fill="#ffcc75"/>
</g>
<g transform="translate(60 18)">
 <path d="M-10 2 L-14 -7 L-8 -6 Q-14 -10 -17 -15 Q-12 -12 -4 -12 Q7 -13 10 -4 L11 1 Q7 9 -3 9 L0 6 L-7 7 L-5 5Z" fill="url(#ruby)" stroke="#331930" stroke-width="2"/>
 <path d="M-15 -14 Q-12 -10 -4 -10 Q2 -11 6 -7 Q4 -11 -4 -12Z" fill="#ffedaa"/>
 <path d="M-11 -11 Q-5 -7 1 -8 L-7 -6 L-5 -7Z" fill="#e33240"/>
 <path d="M-10 -5 Q0 -9 9 -3 L10 1 Q5 8 -3 6 L1 4 Q-4 5 -7 2 L-3 2Z" fill="url(#dusk)"/>
 <path d="M-5 -5 Q1 -6 7 -2 Q5 3 1 2 Q-2 1 -2 -3Z" fill="#fff7ce"/>
 <circle cx="3.3" cy="-.8" r="2.3" fill="#19182b"/>
 <circle cx="2.6" cy="-1.9" r=".92" fill="#ffffff"/>
 <path d="M-6 -6 Q2 -7 8 -2 L3 -3Z" fill="#ff8b48"/>
 <path d="M8 -3 Q16 -3 20 2 L8 4 L6 0Z" fill="#f8953b" stroke="#39182b" stroke-width="1.7"/>
 <path d="M8 -2 Q13 -2 18 1 L7 0Z" fill="#fff2ac"/>
 <path d="M7 .5 L16 1.5 L8 2Z" fill="#912735"/>
 <path d="M3 5 L8 4 L5 7 L1 7Z" fill="#ffcc77"/>
</g>
<g transform="translate(120 15)">
 <path d="M2 3 Q3 -9 -11 -8 Q-26 -6 -34 -12 Q-32 -6 -25 -3 L-32 -4 Q-28 1 -21 2 L-26 4 Q-21 8 -14 7 L-16 9 Q-5 12 2 3Z" fill="url(#dusk)" stroke="#321930" stroke-width="2" stroke-linejoin="round"/>
 <path d="M-33 -11 Q-24 -7 -11 -8 L-15 -4 Q-28 -4 -33 -11 M-29 -3 L-14 -3 L-15 0 Q-24 0 -29 -3" fill="#c43e48"/>
 <path d="M-3 5 L-11 8 L-10 6 L-17 6 L-15 3 L-21 1 L-17 -1 L-24 -5 L-11 -7Z" fill="#ee6345"/>
 <path d="M-11 5 L-16 5 L-13 2 L-19 1 L-15 -2 L-21 -6 L-10 -7Z" fill="#ffe9a2"/>
 <path d="M2 3 Q4 -7 -9 -8 Q-18 -7 -25 -8 L-14 -3 L-19 -2 L-11 1 L-15 3 L-7 4 L-10 7 Q-3 8 2 3" fill="url(#ruby)"/>
 <path d="M-25 -8 Q-9 -9 -6 -7 L-16 -6Z M-14 -5 Q-6 -5 -4 -2 L-10 -3Z M-7 -6 Q-1 -6 0 -2Z" fill="#ffce77"/>
 <path d="M-2 2 Q-6 5 -11 2 L-8 1 L-14 -1 Q-6 0 -2 2" fill="#ff5135"/>
</g>
<g transform="translate(28 42)">
 <path d="M1 -4 L-24 -9 L-15 -1 L-24 9 Q-9 8 2 3Z" fill="url(#dusk)" stroke="#301930" stroke-width="1.7"/>
 <path d="M-1 -2 L-22 -8 L-13 -2 L-7 -1 L-18 5 L-6 4Z" fill="url(#sun)"/>
 <path d="M-21 7 L-13 2 L-15 5Z M-24 -8 L-17 -6 L-15 -4Z" fill="#ffe69a"/>
</g>
<g transform="translate(50 42)">
 <path d="M-16 2 L-12 -1 Q-10 -7 -4 -4 L5 0 L16 -4 L12 1 L15 4 L4 3 Q-5 7 -11 2Z" fill="#fff4cd" stroke="#784557" stroke-width="1.4"/>
 <path d="M-11 1 Q-5 4 6 1 L14 -3 L11 1 L14 3 L4 2 Q-7 7 -11 1" fill="#ba7861"/>
 <circle cx="-9.3" cy="-2" r="1.15" fill="#392137"/>
</g>
<g transform="translate(73 42)">
 <path d="M-2 1 Q1 -7 12 -5 L24 -8 L18 -2 L21 -2 L15 3 L16 4 Q5 8 -2 1" fill="#ffe7aa" stroke="#895461" stroke-width="1.5"/>
 <path d="M-2 0 Q3 -7 14 -5 L11 -2 L17 -3 L12 0 Q5 4 -2 0" fill="#ffffdf"/>
 <path d="M8 4 L16 1 L15 3 L19 -1 L17 -2 L22 -6 Q10 1 8 4" fill="#c78774"/>
</g>
<g transform="translate(110 36)">
 <path d="M-8 2 Q-5 -5 8 -3 L3 1 L1 0 L2 2 Q-2 4 -8 2" fill="url(#ruby)" stroke="#68243a"/>
 <path d="M-8 2 Q-4 -1 5 -2" stroke="#ffca87" fill="none"/>
</g>
<path d="M102 48 Q104 41 110 46 Q109 51 102 48" fill="#ffc95f" stroke="#a65934"/>
<path d="M103 47 L106 45 L109 46Z" fill="#fff8c2"/>
</svg>
"""

var atlas: Texture2D
var a: Node2D
var view: Rect2


func draw(canvas):
	if not atlas:
		var paint := Image.new()
		paint.load_svg_from_string(PAINT,4.0)
		paint.resize(256,108,Image.INTERPOLATE_LANCZOS)
		paint.fix_alpha_edges()
		atlas = ImageTexture.create_from_image(paint)
	a = canvas
	view = Rect2(0,0,3400,1175) if canvas.w.args.get("pan","0") == "1" else Rect2(canvas.w.camera-Vector2(400,225),Vector2(800,450))
	for f in canvas.fx:
		if f.kind != "feather":
			_effect(f)
	for r in canvas.birds:
		if r.state != "gone" and view.grow(70).has_point(r.p):
			_bird(r,canvas.herd[r.i],canvas.t)
	# Keep the accepted hit visible for the first frames of escape.
	for f in canvas.fx:
		if f.kind == "feather":
			_effect(f)
	a.draw_set_transform_matrix(Transform2D.IDENTITY)
	a = null


func _piece(where: Transform2D, cut: Rect2, pivot: Vector2, tint := Color.WHITE):
	a.draw_set_transform_matrix(where)
	a.draw_texture_rect_region(atlas,Rect2(-pivot,cut.size),Rect2(cut.position*2,cut.size*2),tint)


func _pose(p: Vector2, angle: float, w := 1.0, h := 1.0) -> Transform2D:
	return Transform2D(angle,Vector2(w,h),0,p)


func _bird(r,b,t: float):
	var age: float = r.age
	var perch: bool = r.state == "perch"
	var idle := sin(t*4.0 + r.i)
	var motion: float = 21.0*t+r.i
	var beat := sin(motion+.22*sin(motion))
	var stroke := .28+.74*beat
	var lift := 1.0
	var pitch := -.08+.05*idle
	var nod := .15+.12*sin(t*2.7)
	var alpha := 1.0
	var tense := 0.0
	var flash := 0.0
	var tail := -.21+.11*cos(motion-.4)
	var turn: float = r.d
	match r.state:
		"perch":
			var settle := 0.0
			match b.state:
				"paw":
					tense = smoothstep(0,.38,b.age)*.52
				"ready":
					tense = .52+.48*smoothstep(0,.24,b.age)
					flash = sin(PI*tense)
				"charge":
					tense = 1.0
					settle = smoothstep(0,.09,b.age)
				"brake":
					tense = 1.0-smoothstep(.1,.5,b.age)
					settle = 1.0-smoothstep(0,.24,b.age)
				"circle":
					alpha = .36
					turn = -b.d
			alpha *= b.returning
			var scan := smoothstep(.75,.98,sin(3.2*t+r.i))
			nod = lerpf(.11+scan*.32,.08,tense)
			pitch = lerpf(-.14+.04*idle,.16,tense)
			lift = .15+.85*tense
			stroke = lerpf(.04+.045*idle,1.03+.07*beat,tense)-settle*(.49+.27*beat)
			tail = lerpf(.10*idle,.35,tense)
		"watch":
			tense = smoothstep(.22,.57,age)
			pitch = -.24+.75*smoothstep(.08,.60,age)
			nod = .32-.16*tense
			stroke = lerpf(stroke,.58,tense)
			tail = .26*tense
			flash = sin(PI*tense)
		"dive":
			var u := age/.26
			pitch = .51+.36*sin(PI*u)-.44*smoothstep(.62,1.0,u)
			stroke = .58-.62*smoothstep(0,.32,u)+.62*smoothstep(.74,1,u)
			nod = .16*(1.0-u)
			tail = .2
		"peck":
			var jab: float = pow(maxf(0,sin(22*age-.4)),2)
			pitch = .09+.32*jab
			nod = .12+.58*jab
			stroke = .63+.32*sin(22*age-.8)
			tail = .22
		"flee":
			alpha = 1.0-smoothstep(.26,.76,age)
			pitch = -.72+.13*beat
			nod = .21
			tail = -.26
	if alpha <= 0:
		return

	var tint := Color(Color.WHITE,alpha)
	if r.state == "flee":
		tint = Color(.82,.74,.92,alpha)
	var root := _pose(r.p,pitch*turn,turn)
	if perch:
		a.draw_set_transform_matrix(_pose(r.p,0,turn))
		for foot in [-5,4]:
			a.draw_line(Vector2(foot,7),Vector2(foot-2,14),Color("402337",alpha),2.6,true)
			a.draw_line(Vector2(foot-2,13),Vector2(foot+3,14),Color("ffaf55",alpha),1.6,true)
	# The far wrist breaks the silhouette first. The return stroke
	# foreshortens so the white bar swings back under the red coverts.
	var spread := smoothstep(.02,.74,stroke)
	var size := .65+.23*lift
	var far := root*_pose(Vector2(0,-2),stroke+.95*spread,size*.89,.76)
	_piece(far,WING,Vector2(36,15),tint*Color("b56691"))
	_piece(root*_pose(Vector2(-10,0),tail,.85,.70+.20*lift),FORK,Vector2(28,12),tint)
	_piece(root,BREAST,Vector2(20,15),tint)
	var face := root*_pose(Vector2(8+tense,-3.4+.6*idle),nod)
	_piece(face,MASK,Vector2(20,18),tint)
	if tense == 0 and (perch or r.state == "hover") and sin(2.8*t+r.i) > .992:
		a.draw_line(Vector2(-2,-1),Vector2(6,0),Color("401a31",alpha),4,true)
		a.draw_line(Vector2(-2,-2),Vector2(5,0),Color("ffc785",alpha),1,true)
	if flash > .01:
		_glint(Vector2(16,-1),flash,Color("fffaac"))
	var fold := maxf(0,cos(motion))*lift*(1.0-tense)
	var near := root*_pose(Vector2(-2,-1),stroke,size-.13*fold,.86+.14*lift-.35*fold)
	_piece(near,WING,Vector2(36,15),tint)


func _glint(p: Vector2, energy: float, color: Color):
	var x := Vector2(12,-3)*energy
	var y := Vector2(3,15)*energy
	a.draw_colored_polygon(PackedVector2Array([p-x,p-.13*(x+y),p-y,p+.13*(x-y),
		p+x,p+.13*(x+y),p+y,p+.13*(y-x)]),Color(color,minf(1,energy)))


func _effect(f):
	var u: float = f.age/f.life
	var p: Vector2 = f.p
	var v: Vector2 = f.v
	match f.kind:
		"flock":
			var phase := v.x*.164
			p += v*f.age - Vector2(0,(62+21*cos(phase))*sin(PI*u))
			if view.grow(45).has_point(p):
				_startled(p,phase,u)
		"grain":
			if view.grow(90).intersects(Rect2(p,v).abs()):
				_grain(p,v,u)
		"dust":
			if view.grow(90).has_point(p):
				_dust(p,v,u)
		"feather","flash":
			if view.grow(90).has_point(p):
				_hit(p,u,f.kind == "feather")


func _startled(p: Vector2, phase: float, u: float):
	# The little straw birds scatter left, lose speed vertically, then glide.
	var beat := sin(32*u+phase)*(.94-.52*smoothstep(.42,.7,u))
	var size := .79+.16*cos(phase)
	var root := _pose(p,.18+.29*cos(PI*u),size,size)
	# Stay behind the face until clear of the horns.
	var visibility := smoothstep(0,.13,u)*(1.0-smoothstep(.51,.99,u))
	var tint := Color(Color.WHITE,visibility*.9)
	_piece(root*_pose(Vector2(-2,-2),-1.24+beat*.66,.8,.8),PINION,Vector2(5,12),tint*Color("d69893"))
	_piece(root,SISKIN,Vector2(18,12),tint)
	_piece(root*_pose(Vector2(-3,0),-.36+beat,.95,.8),PINION,Vector2(5,12),tint)


func _dust(p: Vector2, v: Vector2, u: float):
	var fade := (1.0-u)*(1.0-u)
	for i in range(4):
		var k := sin(i*5.3+p.x)
		var drift := p+v*(u*.44)+Vector2(k*12-16*u,-(7+11*k)*u)
		a.draw_set_transform(drift,-.18*signf(v.x),Vector2(1.8,.65))
		a.draw_circle(Vector2.ZERO,3+11*u,Color("ffcc84",.32*fade),true,-1,true)
		var fleck := p+v*(u*.69)+Vector2(7*k-14*u,2-(22+11*k)*sin(PI*u))
		_piece(_pose(fleck,k+4*u,.66,.59),HUSK,Vector2(6,5),Color("ffbb83",1.0-u))


func _grain(p: Vector2, v: Vector2, u: float):
	# Follow the fixed seed trail even after the player crosses the bird.
	for i in range(10):
		var k := sin(i*4.36)
		var flight := u/(.39+.09*k)
		var pos := p+Vector2(v.x*(.2+.09*i),v.y-3)*minf(1,flight)
		pos.y -= (41+11*k)*sin(PI*minf(1,flight))
		var bounce := clampf((flight-1)*2.8,0,1)
		pos += Vector2(4*signf(v.x),0)*bounce-Vector2(0,7*sin(PI*bounce))
		var alpha := 1.0-smoothstep(.7+.08*k,1,u)
		_piece(_pose(pos,k+6*minf(flight,1.28),.93,.93),HUSK,Vector2(6,5),Color(Color.WHITE,alpha))


func _hit(p: Vector2, u: float, feathers: bool):
	var fade := 1.0-smoothstep(.02,.57,u)
	if fade > .01:
		a.draw_set_transform(p)
		var radius := 6+54*(1-fade)
		for start in [-1.16,1.83]:
			a.draw_arc(Vector2.ZERO,radius,start+u,start+2.2+u,22,Color("ffd87c",fade),2.8*fade,true)
		_glint(Vector2.ZERO,fade*1.53,Color("fffdd6"))
	for i in range(6):
		var side := Vector2.from_angle(2.4*i+.67)
		var push: float = (1-pow(1-u,4))*(38+16*sin(i*3.84))
		var pos := p+side*push
		if feathers:
			pos += Vector2(-25*u,-32*u+47*u*u)
			var pivot := side.angle()+sin(i+u*7)*1.32
			_piece(_pose(pos,pivot,1,.8),PLUME,Vector2(10,6),Color(Color.WHITE,1-smoothstep(.44,1,u)))
		elif fade > .01:
			a.draw_line(pos,pos+side*14*fade,Color("fff9a5",fade),2.1,true)
