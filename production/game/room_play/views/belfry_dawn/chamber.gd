extends "res://rooms/plains/p06/visual/paint.gd"
## The old resonator sits high in the vault, almost swallowed by the
## ceiling. The rose window belongs to the street above. Cast the daylight
## through it onto cooler, much less distinct arcades below the bell.
const Strokes = preload("../causeway_dawn/strokes.gd")
const PALE := Color("ffe29b")
const BLUE := Color("17203c")
const CROWN := Vector2(494,0)
var strokes := Strokes.new()

func _draw() -> void:
	rng.seed = 21084
	_plaster()
	_arcade()
	_clerestory()
	_piers()
	_rays()
	place(CROWN.x,CROWN.y,-.058)
	_bell()
	reset()
	_mist()
	_jambs()

func _wash(rect: Rect2, top: Color, bottom: Color) -> void:
	draw_polygon([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,
		Vector2(rect.position.x,rect.end.y)],[top,top,bottom,bottom])

func _pool(at: Vector2, span: Vector2, color: Color) -> void:
	draw_texture_rect(halo,Rect2(at-span,span*2),false,color)

func _brush(a: Vector2, b: Vector2, width: float, color: Color, curl:=0.) -> void:
	var side := (b-a).normalized().orthogonal()
	var mid := a.lerp(b,.39)+side*curl
	strokes.mark([a,mid+side*width,b,mid-side*width],color)

func _plaster() -> void:
	_wash(Rect2(-20,-20,840,500),BLUE,Color("7fa39a"))
	_pool(Vector2(221,87),Vector2(500,435),Color("e49169be"))
	_pool(Vector2(676,299),Vector2(280,360),Color("4e998ab3"))
	for j in 16:
		var x: float = r(-112,-20)
		var y := j*31.-21
		while x < 820:
			var w: float = r(43,92)
			box(x,y,w-1,30,fade(pick(["b68268","110d30","5c9c9c"]),r(.025,.102)))
			l(Vector2(x+1,y+1),Vector2(x+w-.7,y+1),Color("cda6971b"))
			for i in 7:
				var a := Vector2(x+r(0,w),y+r(0,30))
				_brush(a,a+Vector2(r(-21,0),r(8,28)),r(.4,5),fade(pick(["fab577","302443"]),r(.01,.06)))
			x += w
	strokes.finish(self)

# The outer voussoirs fan out as they reach the side of the nave.
func _arch(center: Vector2, radius: Vector2, width: float, light: Color, dark: Color) -> void:
	var n := 19
	for i in n:
		var a := Vector2.from_angle(PI+i*PI/n)
		var b := Vector2.from_angle(PI+(i+1)*PI/n)
		var left := center+a*radius
		var right := center+b*radius
		var height := width*(1.32 if i==9 else 1.)
		var shade := dark.lerp(light,(1.-a.x)*.38+r(0,.18))
		strokes.face([left,right,right+b*height,left+a*height],
			[shade,shade,shade.darkened(.13),shade.darkened(.17)])
		strokes.mark([left,right,right+b*width*.15,left+a*width*.15],Color(light,.44))
		strokes.mark([left,left+Vector2(-a.y,a.x)*1.8,left+a*height],Color(dark,.72))
	strokes.finish(self)

func _arcade() -> void:
	for i in 8:
		var x := (i-3.75)*118.
		var at := Vector2(416+x,303-x*x*.00027)
		var w := 44.+absf(x)*.011
		var h := 72.+absf(x)*.05
		var far := Color("18273e").lerp(Color("8d655c"),clampf((351.-x)*.001,0,.72))
		var near := far.lerp(Color("74aeae"),.26)
		oval(at,w,h,far)
		_wash(Rect2(at.x-w,at.y,2*w,233),far,near)
		_arch(at,Vector2(w,h),15,near.lightened(.16),far)
		for side: float in [-1.,1.]:
			var edge := at+Vector2(side*w,0)
			box(edge.x,edge.y,side*13,218,far)
			box(edge.x+side*2,edge.y,side*3,153,near)
			box(edge.x-side*3,edge.y,side*21,7,near)
			box(edge.x-side*2,edge.y+6,side*20,3,far)
			box(edge.x-side*3,edge.y,side*20,1.4,Color("c4aaa157"))
		for j in 4:
			var gap := (j-1.5)*20.
			var length := h*sqrt(1.-pow(gap/w,2))
			var start := Vector2(at.x+gap,at.y-length+13)
			l(start,start+Vector2(0,172),Color("112d4273"),9.)
			l(start+Vector2(-2,0),start+Vector2(-2,147),Color("e3a57933"),1.8)
			draw_arc(start+Vector2(4,0),5,PI,TAU,10,Color("17243d77"),2.5,true)
		var lamp := at-Vector2(0,h*.56)
		l(at-Vector2(0,h),lamp,Color("24223f88"),1.2)
		glow(lamp,51,"ffae61",.47)
		p([lamp+Vector2(-7,-5),lamp+Vector2(0,-10),lamp+Vector2(7,-5),lamp+Vector2(4,7),
			lamp+Vector2(0,11),lamp+Vector2(-4,7)],Color("3b3243ac"))
		box(lamp.x-3,lamp.y-3,6,8,Color("ffb879bc"))
		glow(lamp,24,"ffce75",.36)
	_pool(Vector2(210,340),Vector2(290,200),Color("bd89847a"))
	_wash(Rect2(-20,129,840,339),Color("75a59c00"),Color("6f989c"))

func _clerestory() -> void:
	var at := Vector2(211,12)
	var opening := 130.
	for band in [[30,"211f37"],[28,"9d6660"],[21,"48344c"],[16,"855654"],[8,"2c3144"],[4,"bd765c"]]:
		dot(at,opening+band[0],band[1])
	for i in 30:
		var a := Vector2.from_angle(TAU*i/30.)
		var b := Vector2.from_angle(TAU*(i+.96)/30.)
		var tint := Color("673d4c").lerp(Color("a37162"),r(.12,.94))
		strokes.face([at+a*141,at+b*141,at+b*157,at+a*157],[tint,tint,tint.darkened(.14),tint.darkened(.23)])
		strokes.mark([at+a*141,at+b*141,at+a*144],Color("ffbe8040"))
	strokes.finish(self)
	dot(at,opening,"deb783")
	glow(at,148,"fff9af",.98)
	var spokes := 12
	for i in spokes:
		var a := Vector2.from_angle(TAU*i/spokes+.13)
		var b := Vector2.from_angle(TAU*(i+1)/spokes+.13)
		var mid := (a+b).normalized()
		var point := at+mid*96
		var rim := at+mid*127
		var stem := at+a*43
		var end := at+b*43
		p([stem,point,end],fade(pick(["efa474","fffbb3","ffcc86","ffe698"]),.72))
		p([stem,at+a*121,point],fade(pick(["935c53","d87970","f29e7a"]),.54))
		p([end,at+b*121,point],fade(pick(["fc8663","ffe994","dd8572"]),.5))
		for color in ["72414a","b66e55"]:
			var w := 5. if color=="72414a" else 1.35
			l(at+a*27,at+a*132,color,w)
			line([at+a*55,point,at+b*55],color,w*.72)
			line([at+a*106,rim,at+b*106],color,w*.7)
		dot(at+a*112,6,"70404a")
		dot(at+a*112,3.2,"e79a60")
	for radius in [38.,45.,102.,124.,129.]:
		draw_arc(at,radius,0,TAU,96,Color("77464a"),3.2,true)
		draw_arc(at,radius-1.2,0,TAU,96,Color("ffb361"),1.25,true)
	glow(at-Vector2(20,16),173,"fff1ad",.93)
	glow(at,105,"fffec3",.96)
	glow(at+Vector2(17,28),295,"ffa76c",.43)
	_pool(Vector2(230,116),Vector2(273,230),Color("ffbf6d68"))

func _piers() -> void:
	# Deep jambs and chamfered blocks framing the old sill.
	for edge in [35.,378.,701.]:
		var left: bool = edge<200
		var scale_x := 1. if left else -1.
		draw_set_transform(Vector2(edge,0),0,Vector2(scale_x,1))
		for row in 10:
			var y := row*42.-34
			var tint := Color("222238").lerp(Color("594052"),r(.05,.64))
			var end: float = 40.+r(-2,1)
			box(-20,y,60,42,tint.darkened(.23))
			box(4,y,end-10,40,tint)
			box(end-9,y,8,40,tint.lightened(.11))
			l(Vector2(end-.2,y),Vector2(end-.2,y+38),Color("dc946040"),1.6)
			p([Vector2(4,y),Vector2(end,y),Vector2(end-3,y+3),Vector2(9,y+3)],Color("dda17535"))
			for k in 13:
				var a := Vector2(r(0,end),y+r(0,34))
				_brush(a,a+Vector2(r(-11,2),r(5,26)),r(.3,2.6),fade(pick(["162036","f4af7b"]),r(.04,.14)))
		strokes.finish(self)
		for y in [96.,108.,197.,202.]:
			box(-23,y,69,8,"252238")
			box(-22,y,70,3,"614352")
			box(34,y,14,4,"936451")
			box(39,y,6,1.2,"df9a67")
		p([Vector2(41,110),Vector2(73,110),Vector2(42,164)],Color("452f40"))
		p([Vector2(41,110),Vector2(50,121),Vector2(42,164)],Color("271e34"))
		reset()
	# A tracery of tackle and ropes disappearing into the east transept.
	var machine := Vector2(685,47)
	for ring_part in [[112,11],[105,2],[92,7],[35,9],[24,2]]:
		draw_arc(machine,ring_part[0],0,TAU,86,Color("222238"),ring_part[1],true)
		draw_arc(machine+Vector2(-1,-2),ring_part[0]-3,0,TAU,86,Color("99665266"),2,true)
	for i in 40:
		var a := Vector2.from_angle(TAU*i/40.)
		var b := a.orthogonal()
		strokes.mark([machine+a*114-b*6,machine+a*125-b*4,machine+a*125+b*4,machine+a*114+b*6],Color("21223a"))
		if i%5: continue
		strokes.mark([machine+a*28-b*9,machine+a*107-b*5,machine+a*107+b*5,machine+a*28+b*9],Color("21223a"))
		_brush(machine+a*28+b*8,machine+a*100+b*4,1.5,Color("af795573"))
	strokes.finish(self)
	for chain_x in [318.,355.,615.,675.,740.]:
		var rope := Vector2(chain_x,0)
		l(rope-Vector2(0,20),rope+Vector2(0,317),Color("1d1c37bb"),1.7)
		var turn := 12.+fposmod(chain_x,9)
		var weight := rope+Vector2(0,turn*10.5)
		oval(weight,7,14,"2f293d")
		box(weight.x-7,weight.y-2,14,4,"694548")
		p([weight+Vector2(-7,3),weight+Vector2(7,3),weight+Vector2(2,31),weight+Vector2(-3,31)],"2d293b")
	_wash(Rect2(-20,149,840,264),Color("68848900"),Color("668c98ea"))
	_pool(Vector2(200,67),Vector2(253,263),Color("ffc6795e"))

func _rays() -> void:
	for i in 43:
		var x: float = r(65,344)
		var strength := clampf(1.-absf(x-207.)/140.,0.,1.)
		var a := Vector2(x,-20)
		var b := Vector2(x+193.+r(-22,22),r(322,482))
		var d := Vector2(r(3,53),0)
		var sun := Color("ffe39c",r(.021,.146)*strength)
		var air := Color("ffe69e",0.)
		strokes.face([a,a+d,b+d*1.6,b],[sun,sun,air,air])
		_brush(a,b,1.3,Color("ffe99f",.038*strength))
	strokes.finish(self)
	_pool(Vector2(234,95),Vector2(275,292),Color("ffce7f56"))

func _mist() -> void:
	_wash(Rect2(-20,94,840,171),Color("6c8e9700"),Color("6894995e"))
	_wash(Rect2(-20,265,840,209),Color("6894995e"),Color("203950e5"))
	_pool(Vector2(350,281),Vector2(415,219),Color("90af9e7e"))
	_pool(Vector2(310,201),Vector2(267,209),Color("efb87d5b"))
	_pool(Vector2(643,258),Vector2(356,204),Color("69949562"))
	for i in 720:
		var a := Vector2(r(-100,820),r(25,474))
		var b := a+Vector2(r(8,92),r(4,21))
		var tint: Color = fade(pick(["aeb99d","acdfd2","ffc68d","384563"]),r(.009,.043))
		_brush(a,b,r(.6,8),tint,r(-2,2))
	strokes.finish(self)

func _jambs() -> void:
	for side in [1.,-1.]:
		draw_set_transform(Vector2(0 if side>0 else 800,0),0,Vector2(side,1))
		p([Vector2(-20,-20),Vector2(69,-20),Vector2(41,101),Vector2(21,235),Vector2(-20,263)],"18213a")
		for i in 8:
			var x := 66.-i*6.2
			var y := i*33.-20
			var base := Vector2(x,y)
			var shade := Color("1d2138").lightened(r(.02,.12))
			strokes.face([Vector2(-18,y),base,base+Vector2(-5,31),Vector2(-18,y+31)],
				[Color("191a30"),shade,shade.darkened(.26),Color("151c2d")])
			strokes.mark([base-Vector2(8,0),base,base-Vector2(5,-31),base-Vector2(13,-26)],Color("69615e"))
			strokes.mark([base,base-Vector2(4,-25),base-Vector2(3,-9)],Color("e69e66"))
			for k in 9:
				var a := Vector2(x-r(1,39),y+r(0,25))
				_brush(a,a+Vector2(-r(3,15),r(11,33)),r(.3,3),fade(pick(["16112c","916d6e"]),r(.07,.19)))
		strokes.finish(self)
		reset()

# The front and back halves of the casting meet at the same elliptical
# rim. Profile samples are (height, horizontal radius, apparent depth).
const SECTION := [
	Vector3(-80,85,26),Vector3(7,91,29),Vector3(47,96,31),
	Vector3(78,105,33),Vector3(102,119,36),Vector3(121,137,39),
	Vector3(134,149,41),Vector3(141,155,42),Vector3(154,156,43)
]

func _profile(y: float) -> Vector3:
	for i in range(1,SECTION.size()):
		var stop: Vector3 = SECTION[i]
		if stop.x>=y:
			var start: Vector3 = SECTION[i-1]
			return start.lerp(stop,(y-start.x)/(stop.x-start.x))
	return SECTION[-1]

func _cast(y: float, u: float, over:=0.) -> Vector2:
	var size := _profile(y)
	return Vector2(sin(u)*(size.y+over),size.x-cos(u)*(size.z+over*.33))

func _patina(u: float, y: float, aged: bool) -> Color:
	var blue := Color("122039").lerp(Color("2b535c"),sin(1.7*u)*.5+.4)
	var face := blue.lerp(Color("386d6b"),.65*exp(-pow((u+.58)*1.9,2)))
	var tone := Color("403441").lerp(Color("8f5750"),.64*absf(sin(u*2.)))
	var base := face if aged else tone
	base = base.lerp(Color("ab674b"),smoothstep(-.31,-1.36,u)*.69)
	base = base.lerp(Color("ffbc6f"),exp(-pow((u+1.32)*5.,2))*.73)
	base = base.lerp(Color("ffdf8d"),smoothstep(-1.48,-1.59,u)*.79)
	base = base.lerp(Color("73b7a4"),exp(-pow((u-.66)*6.4,2))*.28)
	return base.lerp(Color("1c2640"),smoothstep(30.,157.,y)*.25)

func _fillet(y: float, thickness: float, out: float, gold: bool) -> void:
	for i in 84:
		var a := PI*(i/84.-.5)
		var b := PI*((i+1)/84.-.5)
		var c := _patina(a,y,not gold)
		var d := _patina(b,y,not gold)
		var m := lerpf(.68,.03,smoothstep(-1.18,1.37,a))
		var front := y+thickness
		strokes.face([_cast(y,a,out),_cast(y,b,out),_cast(front,b,out),_cast(front,a,out)],
			[c.lerp(PALE,m),d.lerp(PALE,m),d.darkened(.21),c.darkened(.21)])
		strokes.face([_cast(front,a,out),_cast(front,b,out),_cast(front+2,b),_cast(front+2,a)],
			[Color(BLUE,.9),Color(BLUE,.9),Color(BLUE,.34),Color(BLUE,.34)])
	strokes.finish(self)

func _relief(y: float, angle: float, height: float, spread: float) -> void:
	# Three ears of barley cast into the bronze before the bell was hung.
	var base := _cast(y,angle)
	var light := _patina(angle,y,false).lerp(PALE,.33-.19*angle)
	var glint := light.lerp(PALE,.42)
	for side: float in [-1.,1.,0.]:
		var scale_y := 1. if side==0 else .75
		var tip := _cast(y-height*scale_y,angle+side*spread)
		var axis := (tip-base).normalized()
		var n := axis.orthogonal()
		var d := height*scale_y*.043
		_brush(base+Vector2(1,2),tip+Vector2(1,2),d*.73,BLUE)
		_brush(base,tip,d*.64,light)
		for j in 4:
			var start := base.lerp(tip,.34+j*.122)
			for sign_x: float in [-1.,1.]:
				var v := start+n*sign_x*d*2.8+axis*d*3.8
				_brush(start+Vector2(1,2),v+Vector2(1,2),d,BLUE)
				_brush(start,v,d,light,d*.5*sign_x)
				_brush(start,v,d*.32,glint)
		_brush(base.lerp(tip,.82),tip+axis*d*3.,d,light)

func _bell() -> void:
	# Reflected vault light in the underside of the mouth.
	for i in 32:
		var s := i/32.
		var c := Color("42605c").lerp(Color("151934"),sqrt(s))
		oval(Vector2(0,151.-12*s),156.-66*s,45.-22*s,c)
	for dist in [148.,137.,128.,109.]:
		var path := PackedVector2Array()
		for j in 61:
			var a := PI*j/60.
			path.append(Vector2(dist*cos(a),150-(150.-dist)*.34+sin(a)*dist*.265))
		line(path,"202239",3.)
		line(path,Color("739c8c59"),1.1)
	# Long curved vertical strokes follow the surface instead of an image
	# plane. Gradients extend across each facet and into the rolled lip.
	for i in 94:
		var a := PI*(i/94.-.5)
		var b := PI*((i+1)/94.-.5)
		for j in range(1,SECTION.size()):
			var h: float = SECTION[j-1].x
			var k: float = SECTION[j].x
			var worn := j<7
			strokes.face([_cast(h,a),_cast(h,b),_cast(k,b),_cast(k,a)],
				[_patina(a,h,worn),_patina(b,h,worn),_patina(b,k,worn),_patina(a,k,worn)])
	for i in 1850:
		var a: float = r(-1.57,1.57)
		var y: float = r(-25,148)
		var h := minf(152.,y+r(4,49))
		var width: float = r(.22,2.3)
		var c: Color = fade(pick(["f9c683","326b6b","1a1d38","8d9981","271938"]),r(.023,.17))
		_brush(_cast(y,a),_cast(h,a+r(-.036,.014)),width,c,.56*width)
	strokes.finish(self)
	for band in [[15,2,3],[21,5,4],[28,1.5,1],[91,2,3],[98,6,4],[109,2,2],[130,2,1],[136,5,2],[149,4,2]]:
		_fillet(band[0],band[1],band[2],true)
	for i in range(-4,5):
		_relief(87,i*.36-.07,46 if not i else 37,.128)
		var u := i*.36+.108
		var d := 4.2+cos(u)*2
		var z := _cast(59,u)
		_brush(z+Vector2(0,15),z-Vector2(0,15),d,Color("112836ad"))
		_brush(z+Vector2(0,11),z-Vector2(0,11),d*.6,_patina(u,52,false))
		_brush(z+Vector2(-2,4),z-Vector2(1,11),d*.27,Color("ffe5a660"))
	for i in range(-22,22):
		var u := i*.07
		var albedo := _patina(u,120,false).lerp(PALE,clampf(.18-u*.2,.05,.63))
		var a := _cast(115,u-.03)
		var b := _cast(127,u)
		var c := _cast(115,u+.03)
		strokes.mark([a,b,c],albedo.darkened(.35))
		strokes.mark([a,b,(a+c)*.5],albedo)
	strokes.finish(self)
	for u: float in [-1.22,-.71,-.19,.33,.85,1.37]:
		var rivet := _cast(144,u)
		dot(rivet,4,BLUE)
		dot(rivet-Vector2(.6,1),3.4,_patina(u,122,false))
		dot(rivet-Vector2(1,2),1.3,_patina(u,122,false).lerp(PALE,.54))
	# Fine casting fracture, widening towards the open rim.
	var cut := PackedVector2Array()
	for uv in [Vector2(.93,18),Vector2(.75,42),Vector2(.79,51),Vector2(.6,68),Vector2(.64,83),
			Vector2(.45,104),Vector2(.55,111),Vector2(.38,127),Vector2(.4,135),Vector2(.31,154)]:
		cut.append(_cast(uv.y,uv.x))
	line(cut,Color("996d5080"),4.5)
	line(cut,"161b31",2)
	p([cut[6],cut[8],cut[9],_cast(154,.22)],"161b31")
	glow(Vector2(-139,72),137,"ffa358",.22)
