extends RefCounted

const SCENE = preload("res://scene.gd")
# The line across the wings stays locked to the collision surface.
# Legs, neck and shoulder straps absorb the impact underneath it.
const INK := Color("172a3e")
const BODY := Color("305266")
const LIGHT := Color("51838a")
const GLOW := Color("46eec2")
const FEATHER := Color("0a967e")
const CREAM := Color("fff6cf")
const SEED := Color("f6bd55")
const GO := Color("fff795")
const BRONZE := Color("be7534")
const RED := Color("fa4836")
const DARK := Color("782b2b")
var a: Node2D
var t := 0.0
var alpha := 1.0


func draw(canvas):
	a = canvas
	t = canvas.t
	for b in canvas.herd:
		if b.state != "gone":
			_beast(b)
	# Light between crossing silhouettes, behind the player's sprite.
	_at(Vector2.ZERO)
	var actor: Vector2 = canvas.w.player.global_position
	for b in canvas.herd:
		if b.state in ["circle","gone","sink"]:
			continue
		var offset: Vector2 = actor-b.p
		var amount := (1.0-smoothstep(85,132,absf(offset.x)))*(1.0-smoothstep(30,65,absf(offset.y+38)))
		if amount > 0:
			for i in range(5):
				_dot(actor.x,actor.y,32-3*i,Color(CREAM,0.14*amount))
	for r in canvas.birds:
		if r.state != "gone":
			_bird(r,canvas.herd[r.i])
	for spark in canvas.fx:
		_effect(spark)
	_at(Vector2.ZERO)
	a = null


func _at(p: Vector2, d := 1.0, tall := 1.0, angle := 0.0):
	a.draw_set_transform(p,angle,Vector2(d,tall))


func _col(c: Color) -> Color:
	return Color(c,c.a*alpha)


func _line(x,y,u,v,c,width := 3.0):
	a.draw_line(Vector2(x,y),Vector2(u,v),_col(c),width,true)


func _poly(c: Color, xy: Array, edge := 0.0, outline := INK):
	var p := PackedVector2Array()
	for i in range(0,xy.size(),2):
		p.append(Vector2(xy[i],xy[i+1]))
	a.draw_colored_polygon(p,_col(c))
	if edge:
		p.append(p[0])
		a.draw_polyline(p,_col(outline),edge,true)


func _dot(x,y,r,c):
	a.draw_circle(Vector2(x,y),r,_col(c),true,-1,true)


func _leg(x,phase,running,lift,air,near):
	var toe: float = x-6 + sin(phase)*running*22 - air*11
	var h: float = -lift - maxf(0.0,cos(phase))*running*13 - air*10
	var knee: float = lerpf(x,toe,.6)-7
	_poly(INK,[x-12,-42,x+13,-40,knee+6,h-13,toe+8,h,toe-8,h,toe-8,h-8,knee-8,h-15])
	if near:
		_line(knee-4,h-15,toe-6,h-7,LIGHT,4)


func _beast(b):
	var move: bool = b.state in ["deliver","circle","charge"]
	var flight: bool = b.state in ["glide","sink"]
	var alert: bool = b.state in ["ready","paw"]
	var rush: bool = b.state == "charge"
	var loop: bool = b.state == "circle"
	var vanish := smoothstep(0.0,0.54,b.age) if b.state=="sink" else 0.0
	var dir: float = -b.d if loop else b.d
	var p: Vector2 = b.p + Vector2(-78,60)*vanish
	var phase: float = b.stride if move else b.i+sin(t*3.0)
	var step := 1.0 if move else 0.0
	var lift := sin(clampf(b.age*3.9,0.0,1.0)*PI)*18 if alert else 0.0
	var air := 1.0 if flight else 0.0
	var idle := sin(t*3+b.i*2)
	var squash := sin(b.land/.28*PI)*5
	var tension := smoothstep(0,.27,b.age) if b.state=="ready" else 0.0
	var bob: float = idle*2 + step*sin(phase*2.0)*3 + squash + tension*5
	alpha = (0.36 if loop else 1.0)*(1.0-vanish)*b.returning
	_at(p,dir)
	if not flight:
		_poly(Color("16223760"),[-120,1,-40,-6,112,0,22,5])
	if rush:
		for j in range(3):
			_line(-155+19*j,-34-j*11,-89+j*5,-34-j*11,CREAM,2)
	_leg(-36,phase+PI,step,0,air,false)
	_leg(57,phase,step,0,air,false)
	_at(p+Vector2(0,bob),dir)
	var tail: float = -70+10*sin(t*4+phase)-tension*18+air*25
	_poly(LIGHT,[-60,-40,-113,tail+5,-135,tail,-104,tail+23,-72,-23],6)
	_poly(BODY,[-96,-40,-69,-69,-28,-80,33,-75,80,-56,72,-25,24,-12,-36,-14,-75,-22],6)
	_poly(INK,[-94,-36,-55,-29,28,-39,52,-53,67,-22,12,-12,-68,-20])
	_at(p,dir)
	_leg(-61,phase,step,0,air,true)
	_leg(40,phase+PI,step,lift,air,true)
	_at(p+Vector2(0,bob),dir)
	# Folded packs and leather straps
	_poly(BRONZE,[-86,-56,-65,-82,-19,-87,33,-77,56,-59,-22,-49],5)
	_poly(SEED,[-73,-63,-60,-79,-3,-83,27,-75,-18,-59])
	for i in range(3):
		_line(-54+i*27,-82,-44+i*25,-57,BODY,6)
	var open: float = b.open
	var neck: float = -10*open + (6 if rush else 0) + 3*idle
	_poly(INK,[41,-40,53,-71,78,neck-78,75,neck-63,100,neck-57,113,neck-40,103,neck-14,77,neck-11,49,-20])
	_poly(LIGHT,[66,neck-56,60,neck-80,76,neck-67])
	_poly(LIGHT,[85,neck-25,108,neck-33,104,neck-17,86,neck-15])
	if open < 0.88:
		var r: float = 1-open
		var x: float = 91+21*r
		var y: float = neck-40
		var hot: Color = RED.lightened(0.22*absf(sin(b.age*14))) if alert or rush else RED
		_poly(hot,[91,y,x-3,y-9,x+15*r,y-38*r,x+14*r,y-12*r,x+30*r,y-20*r,x+18*r,y+3*r,x+26*r,y+29*r,x+1,y+15],4,DARK)
		_line(x+8,y-5,x+12,y-18*r,SEED)
		if alert or rush:
			_line(x+23,y-27,x+34,y-38,CREAM,4)
			_line(x+30,y-8,x+48,y-12,CREAM,4)
	else:
		_poly(FEATHER,[104,neck-42,90,neck-30,67,neck-25,78,neck-35])
	_dot(84,neck-45,7,CREAM)
	_dot(86-open*4,neck-45-open*2,3.8,INK)
	if alert or rush:
		_line(72,neck-56,92,neck-49,INK,6)
	# The breast bell swings outward on a chime and keeps swinging as it decays.
	var swing := sin(b.ring*29)*exp(-b.ring*5)*14 + idle*2
	var bx := 58+swing
	_line(35,-73,bx,-24,INK,18)
	_line(35,-73,bx,-24,BRONZE,11)
	_dot(bx,-10,5,SEED)
	_poly(GO if b.ring < 0.23 else SEED,[bx-9,-30,bx+8,-30,bx+14,-13,bx-15,-13],3)
	if b.ring < 0.36:
		alpha *= 1.0-b.ring/0.36
		for j in range(2):
			a.draw_arc(Vector2(bx,-21),20+b.ring*108+j*8,0.0,PI,24,_col(CREAM),3,true)
		alpha = 1.0
	var stretch := sin(t*6)*4 if flight else 0.0
	_at(p,dir)
	_poly(LIGHT.lerp(FEATHER,open),[-91-22*open,-47-45*open,25+37*open,-61-33*open,-22,-34-32*open,-58-31*open,-31+4*open+stretch],4)
	if open > 0.03:
		_at(p,dir*open,open)
		_poly(INK,[-126,-98,126,-98,92,-84,-82,-84])
		_line(-126,-96,126,-96,INK,14)
		_line(-124,-97,124,-97,GLOW,7)
		_line(-115,-101,-115,-91,CREAM,5)
		_line(115,-101,115,-91,CREAM,5)
		if b.on and b.land > 0:
			_line(-90*b.land/.28,-98,90*b.land/.28,-98,CREAM,5)
	if b.hay:
		_at(p,dir)
		_poly(SEED,[42,-102,42,-115,55,-130,93,-130,105,-118,105,-102],3,Color("765139"))
		_poly(BRONZE,[44,-110,84,-110,94,-127,103,-117,103,-103,44,-103])
		_line(63,-129,63,-101,Color("765139"))
		_line(85,-129,85,-101,Color("765139"))
		if a.cargo == "bale":
			var size := lerpf(.6,.75,a.ride_steps/30.0)
			SCENE.draw_crystal(a,a.cargo_p+p-b.p,size,alpha)
	alpha = 1


func _bird(r,b):
	var fold: bool = r.state == "perch" and b.state == "graze"
	var look: float = 0.57*r.d if r.state in ["watch","dive"] else 0.0
	if r.state == "flee":
		alpha = 1.0-smoothstep(0.32,0.83,r.age)
		look = -0.54*r.d
	if r.state == "perch" and b.state == "circle":
		alpha = 0.35
	if r.state == "perch":
		alpha *= b.returning
	_at(r.p,r.d,1,look)
	var flap := -9.0 if fold else -11.0+sin(t*23+r.i)*17
	_poly(RED,[-13,-5,6,-11,13,-7,21,1,10,6,3,12,-13,6,-30,10,-22,0,-29,-10],3,DARK)
	_poly(SEED,[16,-4,30,1,16,5],2,DARK)
	_poly(RED,[-15,5,-28,flap,2,-1],3,DARK)
	_dot(9,-3,3.5,CREAM)
	_dot(10,-3,1.9,INK)
	if r.state == "watch":
		_line(15,9,24,16,GO)
	alpha = 1.0


func _effect(f):
	var s: float = f.age/f.life
	alpha = 1.0-smoothstep(.55,1.0,s)
	match f.kind:
		"flock":
			var wing := sin(22*t+f.v.y)*8
			_at(f.p+f.v*f.age+Vector2(0,-48*sin(PI*s)))
			_poly(CREAM,[-19,0,-7,-3,-2,wing-7,2,-3,20,-6,9,1,0,4],1,BRONZE)
		"dust":
			_at(f.p+f.v*f.age)
			for i in range(5):
				_line(-20+i*9,-s*(20+i),-12+i*10,-s*(9+i),SEED,2)
		"flash","feather":
			_at(f.p)
			for i in range(9):
				var v := Vector2.from_angle(i*TAU/9)*(13+s*56)
				var c := RED if f.kind=="feather" else GO
				a.draw_line(v*0.61,v,_col(c),4,true)
		"grain":
			for i in range(10):
				var k := minf(1.0,s*2.15)
				var pos: Vector2 = f.p + Vector2(f.v.x*(0.25+i*.09)*k,f.v.y*k-58*sin(PI*k))
				_at(pos)
				_dot(0,-3,3,SEED)
	alpha = 1.0
