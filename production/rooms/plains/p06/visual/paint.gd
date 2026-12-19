extends Node2D

var g: Dictionary
var rng := RandomNumberGenerator.new()
var halo: Texture2D
const ART = {
	"basalt": preload("res://rooms/plains/dawn/basalt.png"),
	"props/meadow": preload("res://rooms/plains/dawn/props/meadow.png"),
	"crest": preload("res://rooms/plains/dawn/crest.png"),
}

func sprite(key,source,target,tint=Color.WHITE):
	draw_texture_rect_region(ART[key],target,source,tint)


func r(a,b): return rng.randf_range(a,b)
func chance(n): return rng.randf()<n
func pick(options): return options[rng.randi_range(0,options.size()-1)]
func pt(a): return Vector2(a[0],a[1])
func co(c): return c if c is Color else Color(c)
func mix(c,d,f): return co(c).lerp(co(d),clampf(f,0,1))
func fade(c,a): return Color(co(c),a)
func place(x,y,angle=0.0,size=1.0): draw_set_transform(Vector2(x,y),angle,Vector2.ONE*size)
func reset(): draw_set_transform(Vector2.ZERO)
func l(a,b,c,w=1.0): draw_line(a,b,co(c),w,true)
func line(points,c,w=1.0): draw_polyline(PackedVector2Array(points),co(c),w,true)
func p(points,c): draw_colored_polygon(PackedVector2Array(points),co(c))
func box(x,y,w,h,c): draw_rect(Rect2(x,y,w,h),co(c))
func dot(a,d,c): draw_circle(a,d,co(c),true,-1,true)
func ring(a,d,c,w=1.0): draw_arc(a,d,0,TAU,48,co(c),w,true)
func glow(a,d,c,o):
	draw_texture_rect(halo,Rect2(a-Vector2.ONE*d,Vector2.ONE*d*2),false,fade(c,min(1.,o)))

func oval(a,w,h,c):
	var pts=PackedVector2Array()
	for i in range(22): pts.append(a+Vector2.from_angle(i*TAU/22.0)*Vector2(w,h))
	p(pts,c)

func beam(a,b,w,c):
	var n=(a-b).normalized().orthogonal()*w
	p([a-n,a+n,b],c)

func slash(a,b,w,c,bend=0.0):
	var n=(a-b).normalized().orthogonal()
	var m=a.lerp(b,.4)+n*bend
	p([a,m+n*w,b,m-n*w],c)

const DEEP="14172c"
const ROCK="282642"
const TIDE="134050"
const WET="176369"
const GOLD="e58e54"
const EDGE="ffefab"
const ROSE="e76176"
const LIGHT="fff7d6"

func wheel(a,d):
	dot(a,d*.95,DEEP)
	sprite("props/meadow",Rect2(534,126,328,332),Rect2(a-Vector2.ONE*d,Vector2.ONE*d*2))

func plank(a,w):
	var n=ceili(w/245.)
	for i in n:
		var width=w/n
		var start=a+Vector2(width*i,0)
		sprite("crest",Rect2(39,880,1458,58),Rect2(start-Vector2(0,1),Vector2(width,15)))
		l(start+Vector2(5,1),start+Vector2(width-5,1),LIGHT,1.4)
	for x in [7,w-7]:
		dot(a+Vector2(x,7),3,DEEP)
		dot(a+Vector2(x,7),1.8,LIGHT)

func trestle(a,w):
	var n=ceili(w/282.)
	for i in n:
		var width=w/n
		var start=a+Vector2(width*i,0)
		sprite("props/meadow",Rect2(32,1044,1190,128),Rect2(start-Vector2(0,1),Vector2(width,33)))
		l(start+Vector2(6,1),start+Vector2(width-6,1),EDGE,1.75)
