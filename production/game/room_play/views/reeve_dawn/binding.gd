extends "paint.gd"
## The deck, wheel and stays never move. Only loose ends and splinters
## can quiver after the boots settle on the lip.
const Basket := preload("basket.gd")
const INDIGO := Color("353356")
const HEM := Color("ffcf89")
const CLOUT := Color("c75451")
const TIES := [Vector3(508,920,36),Vector3(798,920,20),Vector3(908,920,27)]
var at := Vector2.ZERO
var age := 1.
var weight := 0.

func _draw() -> void:
	for knot: Vector3 in TIES:
		var pin := Vector2(knot.x,knot.y)
		if not view.grow(58.).has_point(pin): continue
		_tail(pin,knot.z,_ringing(pin))
	for cluster: Vector2 in [Vector2(540,899),Vector2(599,903),Vector2(727,900),
			Vector2(766,904),Vector2(865,899)]:
		if not view.grow(28).has_point(cluster): continue
		var breeze := gust(cluster,.16)
		var spring := _ringing(cluster)
		for j in 5:
			var root := cluster+Vector2(2.6*j,3.+cos(j*.31))
			var reach := 10.+5.*sin(j*3.91+root.x*.248)
			var tip := root+Vector2(.54+.35*breeze,-.95+.08*j)*reach
			tip.y += (1.+.22*j)*spring
			slash(root,tip,1.16,Basket.BARK,1.06)
			slash(root-Vector2(.63,0),tip,.68,Basket.STRAW,1.1)

func _ringing(pin: Vector2) -> float:
	var d := absf(at.x-pin.x)
	var t := age-d*.00086
	if t<=0. or t>.47: return 0.
	return 4.7*weight*exp(-8.4*t-.004*d)*sin(31.*t)

func _tail(pin: Vector2,length: float,kick: float) -> void:
	var head := pin
	var last := Vector2(4.5,-1.)
	var shade := INDIGO if length<25. else CLOUT
	for j in range(1,9):
		var u := j*.125
		var wind := gust(pin,.38*u)
		var tangent := Vector2(.06+.4*wind+.098*sin(time*4.2+pin.x-5.2*u),1.).normalized()
		var point := head+tangent*(length*.125)+Vector2(kick*.37*u,-absf(kick)*u*.31)
		var width := 4.48-.84*u
		var n := tangent.orthogonal()*width
		var tint := shade.lerp(HEM,.18+.13*cos(5.22*u-.41*time+pin.x))
		wash([head-last,head+last,point+n,point-n],[shade,tint,tint,shade])
		l(head-last,point-n,Color(HEM,.69),.94)
		if j in [6,7]:
			l(head-last,head+last,HEM,1.3)
		last = n
		head = point
	beam(head-last,head-last+Vector2(4.,6.),1.97,shade)
	beam(head+last,head+last+Vector2(2.,4.),1.86,shade)
