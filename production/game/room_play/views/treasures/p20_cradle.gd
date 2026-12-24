extends "res://rooms/plains/p06/visual/paint.gd"
## Hang the deck on equal parallel lines, with the cleats directly over
## the corresponding hinge pins. No independent phase or motion easing.
const Wind := preload("res://rooms/plains/p06/visual/wind.gd")
const PIVOT = Vector2(565,160)
var basket: WorldMovingPlatform
var gear: Node2D
var shelves: Array[Rect2]
var shadows: Texture2D

func _draw() -> void:
	var c := basket.position
	var angle := (c-PIVOT).angle()
	var sun := smoothstep(412,226,c.x)
	for side in [-1,1]:
		var offset := Vector2(side*15,0)
		var a := PIVOT+offset
		var b := c+offset
		_hawser(a,b,angle,sun)
		_bearing(a,angle)
	for shelf in shelves: _shelf(shelf)
	_wake()
	_basket(c,basket.platform_size,angle,sun)
	if gear.visible: _glints(gear.position-Vector2(0,15),sun)

func _bearing(a: Vector2,angle: float) -> void:
	dot(a,13.3,DEEP)
	ring(a,12.4,"abe0bc54",1.3)
	place(a.x,a.y,angle)
	wheel(Vector2.ZERO,11)
	reset()
	draw_arc(a,10.5,-3.,-1.26,15,Color("ffec8d"),1.2,true)
	dot(a-Vector2(.7,.8),1.2,LIGHT)

func _hawser(a: Vector2,b: Vector2,angle: float,sun: float) -> void:
	var span := a.distance_to(b)
	var warm := .5+.5*cos(angle-2.38)
	place(a.x,a.y,angle)
	var hi := mix("bd815f","ffe0a4",warm) as Color
	var end := Vector2(span,0)
	l(Vector2.ZERO,end,"302335",5.4)
	l(Vector2.ZERO,end,"97594d",3.6)
	l(Vector2(0,.86),end+Vector2(0,.86),hi,1.13)
	# Twisted hemp, worn brightest in the sunward half of the swing.
	for i in range(33,396,6):
		var q := Vector2(i,0)
		slash(q-Vector2(1.6,-1.78),q+Vector2(1.6,-1.78),.74,"603b44be",.33)
		slash(q+Vector2(.23,1.63),q+Vector2(2.75,-.42),.58,fade(LIGHT,.24+warm*.53))
	for foot in [false,true]:
		var root := end if foot else Vector2.ZERO
		var sign_x := -1. if foot else 1.
		var eye := root+Vector2(18*sign_x,0)
		l(root,eye,DEEP,8)
		l(root,eye,"2b5a60",5.5)
		l(root+Vector2(0,2),eye+Vector2(0,2),"e99b64",1.4)
		dot(eye,5.4,DEEP)
		ring(eye,3.9,"d69264",1.65)
		slash(eye+Vector2(0,4),eye+Vector2(3,2),.86,EDGE)
		for i in 4:
			var x := eye.x+sign_x*(6+2*i)
			l(Vector2(x-1,3.5),Vector2(x+1,-3.5),"492d3e",2.8)
			l(Vector2(x-1,2.7),Vector2(x+.64,-2.5),"cd7e56",1.7)
			l(Vector2(x-1,2.7),Vector2(x,1),hi,1.1)
	reset()
	glow(b.lerp(a,.13),46,"ffe28d",.24*sun)

func _shelf(rect: Rect2) -> void:
	var w := rect.size.x
	var h := rect.size.y
	place(rect.position.x,rect.position.y)
	box(0,0,w,h,DEEP)
	var panels := roundi(w/20.)
	var width := (w-6)/panels
	for i in panels:
		var x := 3+width*i
		var a := Vector2(x,4)
		var b := Vector2(x+width*.5,h-4)
		var c := Vector2(x+width,4)
		l(a,b,"16505a",3.6)
		l(b,c,"16505a",3.6)
		l(a+Vector2(2,0),b+Vector2(1,-2),"41827b",1.25)
		dot(a,2.6,ROCK)
		dot(a-Vector2.DOWN,1.55,"bd7552")
	box(0,h-4,w,2.1,"24656b")
	sprite("crest",Rect2(39,880,1458,58),Rect2(0,0,w,6))
	l(Vector2(2,.8),Vector2(w-2,.8),EDGE,1.5)
	for x in [3,w-3]:
		box(x-2.5,4,5,h-5,"1c394d")
		box(x-1.25,5,1.4,h-8,"366564")
		dot(Vector2(x,3),3.1,DEEP)
		dot(Vector2(x,3),2.1,GOLD)
		dot(Vector2(x,2.3),1.1,LIGHT)
	reset()

func _basket(c: Vector2,size: Vector2,angle: float,sun: float) -> void:
	var half := size.x*.5
	var top := -size.y*.5
	var w := Vector2(half,0)
	var d := Vector2((c.x-230)*.06,64)
	draw_polygon([c-w,c+w,c+w+d,c-w+d],[Color("2815388c")],
		[Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN],shadows)
	place(c.x,c.y)
	for side in [-1,1]:
		var tip := Vector2((half-4)*side,0)
		var heel := Vector2(30*side,17)
		var keel := Vector2(0,18)
		p([Vector2.ZERO,tip,heel,keel],DEEP)
		line([tip,heel,keel],DEEP,4.6)
		line([tip,heel,keel],"b77255",1.83)
		l(tip,heel,"ffc481",.88)
		for i in 3:
			var a := Vector2((9+i*4)*side,6+i*4)
			var b := Vector2((52-i*9)*side,4+i*4)
			slash(a,b,2.1,"2f7470")
			slash(a,b,.66,"fff1a4" if i==0 else "a2bc92")
		for i in 3:
			dot(Vector2((14+i*6)*side,17),1.15,EDGE)
		var pin := Vector2(15*side,0)
		dot(pin,6,DEEP)
		ring(pin,4.2,"c27652",1.76)
	sprite("crest",Rect2(39,880,1458,58),Rect2(-half,top,size.x,9))
	l(Vector2(1-half,top+.8),Vector2(half-1,top+.8),LIGHT,1.65)
	for side in [-1,1]:
		for x in [half-4,15.]:
			var pin := Vector2(x*side,-.5)
			dot(pin,4.4,DEEP)
			dot(pin,3.2,"af624e")
			dot(pin,2.25,"ffd07a")
			dot(pin-Vector2(.48,.95),1.2,LIGHT)
	reset()
	var hub := c+Vector2(0,9)
	dot(hub,12.4,DEEP)
	place(hub.x,hub.y,angle)
	wheel(Vector2.ZERO,10.7)
	reset()
	var width := Vector2(half,11)
	draw_texture_rect(halo,Rect2(c-width+Vector2(0,top),width*2),false,fade(EDGE,.39+sun*.25))

func _glints(a: Vector2,sun: float) -> void:
	var t := basket.motion_clock
	glow(a,68,"ffe78c",.48+.13*sin(t*3)+.27*sun)
	for side in [-1,1]:
		var q := a+Vector2(side*25,-18+side*7+sin(t*3)*3)
		var force := .5+.5*cos(3.8*t+side*1.7)
		var w := Vector2(3+3*force,0)
		var h := w.orthogonal()*1.32
		glow(q,16,"ffae52",.7)
		slash(q-w,q+w,1.3,"c17635")
		slash(q-h,q+h,1.3,"c17635")
		dot(q,1.6,LIGHT)

# Dislodged seeds drift left with the ambient wind. Sample the same
# route clock a fraction earlier so the wake follows the actual pass.
func _wake() -> void:
	if basket.position.y<415: return
	var clock := basket.motion_clock
	for i in 34:
		var life := fposmod(i*.618+clock*1.74,1.)
		var lift := basket.sample_position(maxf(0,clock-.56*life))
		var force := smoothstep(529,589,lift.y)
		if force<.05: continue
		var wind := Wind.field(lift.x,636,clock)
		var rise := (11+17*sin(i*1.9)+14)*force
		var a := Vector2(lift.x+61*cos(i*2.3)-life*(21+42*wind),635-rise*sin(1.8*life))
		var delta := Vector2(4+6*life,2.3*cos(i+life*2))
		slash(a,a+delta,1.14,fade(ROSE if i%3==0 else LIGHT,force*sin(PI*life)*.75),.76)
