extends Node2D

var rng:=RandomNumberGenerator.new()
var mills:Array[Vector3]=[Vector3(688,100,.95),Vector3(462,165,.35),Vector3(296,216,.18)]

func u(a:float,b:float) -> float:
	return rng.randf_range(a,b)

func blend(pts:Array,cols:Array):
	draw_polygon(PackedVector2Array(pts),PackedColorArray(cols))

func light(p:Vector2, radius:float, tint:Color, squish:float=1.0):
	var a:=p+Vector2(radius,0)
	for j in 64:
		var b:=p+Vector2.from_angle((j+1)*TAU/64.0)*Vector2(radius,radius*squish)
		blend([p,a,b],[tint,Color(tint,0),Color(tint,0)])
		a=b

func wash(y1:float,y2:float,top:String,bottom:String):
	var a:=Color(top)
	var b:=Color(bottom)
	blend([Vector2(0,y1),Vector2(800,y1),Vector2(800,y2),Vector2(0,y2)],[a,a,b,b])

# The rising side of a long, tapered cloud; edge and body tint differ.
func cloud(x:float,y:float,w:float,h:float,slope:float,c:Color):
	var a:=Vector2(x,y)
	var b:=a+Vector2(0,.2)
	var size:=int(w*.087)+6
	var ragged:=0.0
	for i in range(1,size+1):
		var f:=float(i)/size
		ragged=ragged*.6+u(-.22,.22)
		var dy:=h*sin(PI*f)
		var d:=Vector2(x+w*f, y+slope*f*w + dy*ragged*.34 + h*.24*sin(f*5.4))
		var e:=d+Vector2(0,dy*(1+ragged)+.2)
		var upper:=Color(c,c.a*(.5+ragged))
		blend([a,d,e,b],[upper,upper,c,c])
		a=d
		b=e

func sky():
	wash(0,140,"898ea8","f6b89f")
	wash(140,250,"f6b89f","ffe8af")
	wash(250,450,"ffe8af","edada2")
	light(Vector2(140,80),530,Color("ffde96fc"))
	for i in 29:
		var a:=Vector2(u(-255,750),u(6,224))
		var c:=Color("ffbd9e") if i%3==1 else Color("b88298")
		var slope:=u(-.26,-.16)
		var width:=u(120,480)
		cloud(a.x,a.y,width,u(12,46),slope,Color(c,u(.16,.35)))
		for j in 9:
			var dx:=u(-70,180)
			cloud(a.x+dx,a.y+slope*dx+u(-18,15),width*u(.3,.7),u(1,7),slope,Color(Color("fff0b5") if j%3 else c,u(.09,.32)))
	var sun:=Vector2(127,51)
	light(sun,415,Color("ffe592ea"))
	light(sun,181,Color("fffaacbd"))
	draw_circle(sun,68,Color("fffcb1b2"))
	light(sun,74,Color("ffffccc1"))
	light(Vector2(120,222),345,Color("fff4b5cb"),.44)
	for i in 200:
		var q:=Vector2(u(0,780),u(0,205))
		cloud(q.x,q.y,u(10,135),u(.5,2),u(-.24,-.17),Color("fff6c723"))

func wave(x:float,l:int) -> float:
	match l:
		0: return 207+22*sin(x*.007)-16*cos(x*.016)+5*sin(x*.044)
		1: return 237+18*cos(x*.015-3.5)+6*sin(x*.023)
		2: return 265-43*cos(x*.009-5)+7*sin(x*.015)
		3: return 295-47*cos(x*.009-.2)+10*sin(x*.014)-.041*x
		_: return 364+49*cos(x*.008-.65)-.071*x

func ridge(l:int, crest:String, side:String, depth:float, rough:float):
	var x:=-25.0
	var y:=wave(x,l)
	var a:=Vector2(x,y)
	var body:=Color(side)
	var cap:=Color(crest)
	var prev:=cap
	while x<812:
		x+=u(1.5,5.2)
		y=wave(x,l)+u(-rough,rough)
		var b:=Vector2(x,y)
		var col:=cap.lerp(body,.07+.04*sin(x*.11)+.032*sin(x*.24))
		var drop:=Vector2(0,depth)
		blend([a,b,b+drop,a+drop],[prev,col,body,body])
		blend([a+drop,b+drop,Vector2(x,550),Vector2(a.x,550)],[body,body,body,body])
		a=b
		prev=col

func meadow(l:int,amount:int,base:Color,lit:Color,scale_px:float):
	for i in amount:
		var x:=u(-12,824)
		var depth:=pow(u(.0,1),1.65)
		var delta:=(wave(x+6,l)-wave(x-6,l))/12.0
		var y:=wave(x,l)+depth*85*scale_px+u(-4,2)*scale_px
		var c:=lit if rng.randf()>.51 else base
		var p:=Vector2(x,y)
		var span:=u(4.2,12)*scale_px
		var d:=Vector2(-span,span*(u(-.52,-.11)-delta))
		var h:=u(1.2,4.0)*scale_px
		var opacity:=(1-depth)*u(.16,.63)
		blend([p,p+d*.61-Vector2(0,h*.4),p+d,p+d*.58+Vector2(0,h*.6)],[Color(c,0),Color(c,opacity),Color(c,opacity*.41),Color(c,opacity*.5)])

func poplars(x:float,l:int,count:int,sz:float):
	for i in count:
		var h:=u(.45,1.3)*sz
		var p:=Vector2(x,wave(x,l)+6)
		var tint:=Color("8a7593").lerp(Color("bb8394"),rng.randf())
		draw_colored_polygon(PackedVector2Array([p+Vector2(-h*.14,0),p+Vector2(-h*.11,-h*.57),p+Vector2(-h*.08,-h),p+Vector2(h*.08,-h*.73),p+Vector2(.14*h,0)]),tint)
		x+=u(4,9)

func _draw():
	rng.seed=34014
	sky()
	ridge(0,"c18ea4","ffdfae",76,1.2)
	light(Vector2(114,219),414,Color("fff4baac"),.62)
	for x in [302,567,714]:
		poplars(x,1,14,18)
	tower(mills[2])
	ridge(1,"c88796","ffd2af",75,1.5)
	wash(175,270,"ffe6c100","ffd7ac99")
	wash(270,450,"ffd7ac99","ffd7ac99")
	tower(mills[1])
	poplars(412,2,6,22)
	poplars(519,2,7,17)
	ridge(2,"d19199","c296a0",95,1.1)
	meadow(2,2400,Color("b65f7b"),Color("ffe7af"),.61)
	wash(154,287,"ffdfc300","ffd5bbce")
	wash(287,450,"ffd5bbce","ffd5bbce")
	tower(mills[0])
	ridge(3,"e68a8a","957592",96,1.8)
	meadow(3,6100,Color("b55773"),Color("ffeaa1"),.95)
	light(Vector2(70,227),383,Color("ffdbac98"),.43)
	wash(215,390,"ffc7af00","ffc1a6bd")
	wash(390,450,"ffc1a6bd","ffc1a6bd")
	ridge(4,"f28484","725c81",112,2.5)
	meadow(4,5900,Color("c4466d"),Color("ffe9a5"),1.36)
	wash(335,450,"ffdbb300","ffbda45f")

func bar(a:Vector2,b:Vector2,c:String,w:float):
	draw_line(a,b,Color(c),w,true)

func box(x:float,y:float,w:float,h:float,c:String):
	draw_rect(Rect2(x,y,w,h),Color(c))

func tower(m:Vector3):
	draw_set_transform(Vector2(m.x,m.y),0,Vector2.ONE*m.z)
	var shade:=Color("74607a")
	var sun:=Color("ffe3ac")
	var bricks:=Color("b5888a")
	for i in 18:
		var a:=float(i)/18
		var b:=float(i+1)/18
		var lit1:=sun.lerp(shade,smoothstep(.07,.8,a))
		var lit2:=sun.lerp(shade,smoothstep(.07,.8,b))
		var p:=Vector2((2*a-1)*23,0)
		var q:=Vector2((2*b-1)*23,0)
		var end:=Vector2(0,226)
		blend([p,q,end+1.8*q,end+1.8*p],[lit1,lit2,lit2.lerp(bricks,.57),lit1.lerp(bricks,.57)])
	for i in 116:
		var y:=u(12,170)
		var w:=19+.08*y
		box(u(-w,w-6),y,u(3,9),u(2,5),"89597140" if i%3 else "ffefc531")
	for y in [18,78,137]:
		for x in [-11,13]:
			var at:=Vector2(x,y)
			draw_circle(at,5,shade)
			box(x-5,y,10,15,"74607a")
			draw_circle(at,3,bricks)
			box(x-3,y,6,12,"f4bc88")
			box(x-.5,y-3,1,16,"835572")
			box(x-4,y+4,8,1,"966078")
	for y in [52,113]:
		var w:float=42+.1*y
		box(-w,y,w*2,4,"614f6a")
		box(-w,y,w*2,1,"f3c08e")
		box(-w,y-13,w*2,1.5,"765367")
		for j in 8:
			var x:=-w+j*w*.25
			bar(Vector2(x,y-12),Vector2(x,y),"74536b",1.2)
			bar(Vector2(x,y-12),Vector2(x+w*.25,y),"74536b",.86)
			bar(Vector2(x,y),Vector2(x+w*.25,y-12),"74536b",.86)
		for k in [-1,1]:
			bar(Vector2(k*w,y-12),Vector2(k*w,y),"74536b",1.4)
			bar(Vector2(k*(w-4),y+3),Vector2(k*(19+y*.08),y+22),"70566b",3)
	var tip:=Vector2(0,-50)
	draw_colored_polygon(PackedVector2Array([Vector2(-32,8),tip,Vector2(32,8)]),Color("615570"))
	draw_colored_polygon(PackedVector2Array([Vector2(-32,8),Vector2(-12,-20),tip,Vector2(-5,5)]),Color("a97a84"))
	bar(Vector2(-33,8),Vector2(33,8),"695068",4)
	bar(Vector2(-32,6),Vector2(32,6),"e3a47e",1.5)
	bar(tip,tip+Vector2(0,-20),"725570",2)
	draw_circle(tip+Vector2(0,-21),2.6,Color("fac289"))
	draw_colored_polygon(PackedVector2Array([tip+Vector2(0,-19),tip+Vector2(-10,-20),tip+Vector2(-32,-14),tip+Vector2(-44,-17),tip+Vector2(-32,-10),tip+Vector2(-10,-12),tip+Vector2(0,-9)]),Color("d0606c"))
	draw_set_transform(Vector2.ZERO)
	light(Vector2(m.x,m.y+42*m.z),154*m.z,Color("f9c0b590" if m.z>.9 else "ffc4abc0"))

func sail(layer:Node2D,m:Vector3):
	var center:=Vector2(107,107)
	var tint:=Color("f8c5ab")
	var mist:=.25 if m.z>.8 else .53
	for i in 4:
		layer.draw_set_transform(center,PI*.5*i)
		var edge:=Color("7c596b").lerp(tint,mist)
		layer.draw_line(Vector2(2,1),Vector2(102,1),edge,3,true)
		layer.draw_line(Vector2(6,0),Vector2(102,0),Color("e4ad83"),1,true)
		var a:=Vector2(17,-2)
		var b:=Vector2(17,-6)
		for j in range(1,9):
			var f:=float(j)/8
			var d:=Vector2(17+84*f,-2)
			var e:=Vector2(17+81*f,-6-23*f)
			var c:=Color("b55563") if j>6 else Color("fee0ae").lerp(Color("c69189"),.38+.1*(j%2))
			c=c.lerp(tint,mist)
			layer.draw_polygon(PackedVector2Array([a,d,e,b]),PackedColorArray([c,c,c.lightened(.15),c.lightened(.1)]))
			layer.draw_line(b,e,edge,1,true)
			layer.draw_line(d+Vector2(0,5),e,Color(edge,.55),.8,true)
			layer.draw_line(a,d,edge,1.2,true)
			a=d
			b=e
	layer.draw_set_transform(center)
	for pair in [[12,"76546d"],[9,"ab6f6a"],[8,"725772"],[5,"db915f"],[3,"ffd397"]]:
		layer.draw_circle(Vector2.ZERO,pair[0],Color(pair[1]).lerp(tint,mist),true,-1,true)
