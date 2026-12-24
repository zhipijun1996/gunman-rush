extends Node2D
## P08 exterior. Colours progress from shaded edges to the upper right lip.
const INK := Color("241d32")
const INDIGO := Color("162739")
const SHADE := Color("453449")
const MAUVE := Color("705060")
const LOG := Color("743c42")
const OAK := Color("b86449")
const COPPER := Color("e29059")
const GOLD := Color("ffc77f")
const MILK := Color("fff0bc")
const GREEN := Color("194451")
const LEAF := Color("398181")
const MINT := Color("86ebce")
const BERRY := Color("782d49")
const RED := Color("ce494a")
const ROSE := Color("ffac83")
const SOOT := Color("22193150")
const HAY := Color("ffde9440")

var session: OrdinaryRoomSession
var rng := RandomNumberGenerator.new()
static var light: GradientTexture2D

func box(x: float,y: float,w: float,h: float,c: Color) -> void:
	draw_rect(Rect2(x,y,w,h),c)

func stroke(x: float,y: float,u: float,v: float,w: float,c: Color) -> void:
	draw_line(Vector2(x,y),Vector2(u,v),c,w,true)

func dot(x: float,y: float,r: float,c: Color) -> void:
	draw_circle(Vector2(x,y),r,c,true,-1,true)

func rim(x: float,y: float,r: float,w: float,c: Color,a := 0.0,b := TAU) -> void:
	draw_arc(Vector2(x,y),r,a,b,clampi(int(r*2),14,64),c,w,true)

func points(path: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in range(0,path.size(),2):
		p.append(Vector2(path[i],path[i+1]))
	return p

func line(path: Array,w: float,c: Color) -> void:
	draw_polyline(points(path),c,w,true)

func patch(path: Array,c: Color,d := Color.TRANSPARENT,side := false) -> void:
	var p := points(path)
	if d==Color.TRANSPARENT:
		draw_colored_polygon(p,c)
		return
	var a := INF
	var b := -INF
	for v in p:
		var u := v.x if side else v.y
		a = minf(a,u)
		b = maxf(b,u)
	var colors := PackedColorArray()
	for v in p:
		colors.append(c.lerp(d,inverse_lerp(a,b,v.x if side else v.y)))
	draw_polygon(p,colors)

func wash(x: float,y: float,w: float,h: float,c: Color,d: Color,side := false) -> void:
	patch([x,y,x+w,y,x+w,y+h,x,y+h],c,d,side)

func oval(x: float,y: float,w: float,h: float,c: Color) -> void:
	var p := PackedVector2Array()
	for i in 20:
		p.append(Vector2(x,y)+Vector2(w,h)*Vector2.from_angle(i*TAU/20))
	draw_colored_polygon(p,c)

func halo(x: float,y: float,r: float,c: Color,aspect := 1.0) -> void:
	if light==null:
		light = GradientTexture2D.new()
		light.width = 128
		light.height = 128
		light.fill = GradientTexture2D.FILL_RADIAL
		light.fill_from = Vector2(.5,.5)
		light.fill_to = Vector2(.5,1)
		light.gradient = Gradient.new()
		light.gradient.offsets = PackedFloat32Array([0,.23,.55,1])
		light.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.68),Color(1,1,1,.23),Color(1,1,1,0)])
	draw_texture_rect(light,Rect2(x-r,y-r*aspect,r*2,r*2*aspect),false,c)

func rivet(x: float,y: float,r := 2.3) -> void:
	dot(x,y+.5,r+.9,INK)
	dot(x,y,r,COPPER)
	dot(x+r*.24,y-r*.3,r*.57,MILK)

func spoke(x: float,y: float,r: float,phase := 0.0) -> void:
	dot(x,y,r+1,INK)
	dot(x,y,r-2,GREEN)
	for i in 8:
		var dir := Vector2.from_angle(phase+PI*i/4)
		var p := Vector2(x,y)
		draw_line(p,p+dir*r*.9,OAK,r*.16,true)
		draw_line(p,p+dir*r*.88,GOLD,1,true)
	rim(x,y,r*.84,2,INK)
	rim(x,y,r*.925,r*.13,COPPER)
	rim(x,y,r*.97,1.2,MILK,3.6,6.3)
	rivet(x,y,r*.26)

func post(x: float,y: float,end: float,w := 9.0) -> void:
	box(x-w*.5,y,w,end-y,INK)
	wash(x-w*.5+1,y,w-2,end-y,LOG,OAK,true)
	box(x+w*.5-2,y,1,end-y,Color("ffbe7388"))
	patch([x-2,y,x+1,y,x,end*.6+y*.4],SOOT)
	for j in 2:
		var a := lerpf(y,end,.12+j*.66)
		box(x-w*.5-1,a,w+2,6,INDIGO)
		box(x-w*.5,a,w,2,COPPER)
		stroke(x,a,x+w*.5,a,1,MILK)

func board(x: float,y: float,w: float,h := 9.0) -> void:
	box(x-1,y-1,w+2,h+3,INK)
	wash(x,y,w,h,OAK,LOG)
	box(x,y,w,2,COPPER)
	stroke(x+w*.41,y,x+w-1,y,1.2,GOLD)
	patch([x+1,y+h*.56,x+w*.53,y+h*.35,x+w*.2,y+h*.65],SOOT)

func bell(x: float,y: float,r: float) -> void:
	draw_set_transform(Vector2(x,y),0,Vector2.ONE*r*.05)
	rim(0,-15,5,4,INK)
	rim(0,-15,5,1.6,GOLD)
	patch([-21,12,-16,4,-13,-9,-8,-15,1,-17,9,-14,14,-8,16,4,21,12,20,15,-20,15],INK)
	patch([-19,12,-14,4,-12,-7,-7,-13,2,-15,8,-13,12,-8,14,4,19,12],LOG,GOLD,true)
	patch([2,-14,8,-12,12,-6,15,6,8,4],MILK,COPPER)
	patch([-14,3,-12,-6,12,-6,15,3],INDIGO,LEAF,true)
	for i in [-8,0,8]:
		patch([i-2,-2,i,-5,i+2,-2,i,1],GOLD)
	line([-13,-6,0,-7,13,-6],1.5,GOLD)
	line([-15,4,0,3,15,4],1.5,COPPER)
	oval(0,13,20,3,INK)
	line([-19,12,-10,10,8,10,19,12],2,MILK)
	rivet(0,16,4)
	draw_set_transform(Vector2.ZERO)

## A dark stem with cool leaves and flashes of reflected morning light.
func spray(x: float,y: float,h: float,flowers := true) -> void:
	var bend := rng.randf_range(-.64,.5)
	var at := Vector2(x,y)
	for j in 6:
		var next := at+Vector2(h*.22*(bend+.17*sin(j+2)),h*.16)
		draw_line(at,next,GREEN,1.5,true)
		var side := 1 if j%2 else -1
		var d := rng.randf_range(5,10)*side
		var tip := next+Vector2(d,signf(h)*rng.randf_range(3,10))
		var mid := at.lerp(tip,.54)+(tip-at).normalized().orthogonal()*(3.5*side)
		draw_colored_polygon(PackedVector2Array([at,mid,tip]),GREEN.lerp(LEAF,j*.11))
		draw_line(mid,tip,Color("a5baa377"),1.0,true)
		draw_line(at,tip,Color("73a58760"),1.1,true)
		if flowers and j==4:
			var u := tip.x
			var v := tip.y
			patch([u-1,v,u+2,v,u+4,v+5,u,v+4,u-4,v+6],BERRY,GOLD if bend>0 else ROSE)
			dot(u+1,v+3,1,MILK)
		at = next

